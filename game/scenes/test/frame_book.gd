extends RefCounted
## EVERY FRAME, WRITTEN DOWN (lag 1A, 2026-12-25). Any probe that starts through ps_boot.gd takes  --hitches[=<ms>]:
## each frame whose own work is over that (25), or that came more than a frame and a third late, is printed with what
## it was made of, and at the end a table by scene and a summary. (The frame rate is held at 60: the rest is waiting.)
##   HITCH <ms> work=<main thread's own time, whatever else the PC does> phys= script= draw= rest= gpu= ticks= pipes= nodes= res= [where] did ..
##   BOOK  <where> frames, middle / 95 % / 99 % / worst of the work, gpu, and how many frames' work was over 17, 25 and 50 ms
## script= from the frame's start to the drawing (every _process, tween and timer), draw= the drawing on the main thread,
## rest= what is neither: the wait for the screen or the graphics card, and the engine's own work.
## A frame that built pipelines and stood still for them (draw over 30) also says, with --looks, what came into the picture
## since the last one that no earlier thing looked like: shader, vertex format (f), many at once (mm), casts a shadow (sh).
## And CAME: what was in the lens in that very frame and in none before it (--looks counts all there is, seen or not; this
## only what is in the picture), with the lights and the sky's switches that changed. Whatever built the pipeline is on it.
## Which function it was: GPU_WRAP="python3 <abs tools/frame_profile.py>" (tools/frame_profile.py).
static var part := ""
static var on := false
static var _me: RefCounted

var tree: SceneTree
var over := 25.0
var _end := 0
var _cpu := 0.0
var _phys := 0
var _proc := 0
var _pre := 0
var _post := 0
var _ticks := 0
var _pipes := 0
var _nodes := 0
var _res := 0
var _fresh: Array[String] = []
var _rows := {}
var _mine := 0
var _vram := 0
var _went := ""
var _was_at := Vector3.ZERO


static func begin(t: SceneTree) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hitches"):
			on = true
			_me = (load("res://scenes/test/frame_book.gd") as GDScript).new()
			_me.call("_start", t, float(a.get_slice("=", 1)) if a.contains("=") else 25.0)
			return


func _start(t: SceneTree, ms: float) -> void:
	tree = t
	over = ms
	BootClock.on = true
	(load("res://systems/frame_notes.gd") as GDScript).set("others_read", true)
	BootClock.take()
	Engine.max_fps = 60
	RenderingServer.viewport_set_measure_render_time(tree.root.get_viewport_rid(), true)
	tree.physics_frame.connect(_on_tick)
	tree.process_frame.connect(_on_frame)
	tree.node_added.connect(_on_node)
	RenderingServer.frame_pre_draw.connect(_on_pre)
	RenderingServer.frame_post_draw.connect(_on_post)
	tree.root.tree_exiting.connect(_finish)
	_vram = _video()
	_which()
	if OS.get_cmdline_user_args().has("--looks"):
		_new_looks()
		_watch = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--looks-noted="):
			_note_looks(a.get_slice("=", 1))
	print("BOOK opens, video memory %d MB" % _vram)


static func _video() -> int:
	return int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)


func _on_tick() -> void:
	if _ticks == 0:
		_phys = Time.get_ticks_usec()
	_ticks += 1


func _on_node(n: Node) -> void:
	if _fresh.size() < 3000:
		var p := n.get_parent()
		_fresh.append(String(p.name) if p != null else String(n.name))


func _on_pre() -> void:
	if _watch:
		_look_round()
	_pre = Time.get_ticks_usec()


## Frames that stood still over 100 ms for a pipeline nobody had made: must be 0 in a cold run (tools/hitch_run.sh).
var _stood := 0
var _watch := false
var _met := {}
var _came: Array[String] = []
var _state := {}


## Before a frame is drawn: what is in the lens that no frame before had in it.
func _look_round() -> void:
	_came.clear()
	var cam := tree.root.get_camera_3d()
	if cam == null or tree.root.disable_3d:
		return
	var o := cam.global_position
	for id in RenderingServer.instances_cull_convex(cam.get_frustum(), cam.get_world_3d().scenario):
		var g := instance_from_id(id) as GeometryInstance3D
		if g == null or not g.is_visible_in_tree():
			continue
		var d := o.distance_to(g.global_position)
		if g.visibility_range_end > 0.0 and d > g.visibility_range_end + 2.0 or d < g.visibility_range_begin - 2.0:
			continue
		for look in _looks_of(g):
			if not _met.has(look):
				_met[look] = true
				_came.append("%s <- %s" % [look, str(tree.root.get_path_to(g)).right(60)])
	_flat_round(tree.root, "")
	var now := {}
	for l: Light3D in tree.root.find_children("*", "Light3D", true, false):
		if l.is_visible_in_tree():
			var k := "%s shadow %s soft %s cookie %s" % [l.get_class(), l.shadow_enabled, l.light_size > 0.0 or l.light_angular_distance > 0.0, l.light_projector != null]
			if l is DirectionalLight3D:
				k += " mode %d blend %s sky %d" % [l.directional_shadow_mode, l.directional_shadow_blend_splits, l.sky_mode]
			now[k] = int(now.get(k, 0)) + 1
	var env := cam.environment if cam.environment != null else cam.get_world_3d().environment
	if env != null:
		for k: String in ["ssao_enabled", "ssil_enabled", "ssr_enabled", "sdfgi_enabled", "glow_enabled", "fog_enabled", "volumetric_fog_enabled", "adjustment_enabled", "background_mode", "tonemap_mode"]:
			now[k] = env.get(k)
	var lens := cam.attributes as CameraAttributesPractical
	now["dof"] = lens != null and (lens.dof_blur_far_enabled or lens.dof_blur_near_enabled)
	for k: String in now:
		if _state.get(k) != now[k]:
			_came.append("STATE %s: %s -> %s" % [k, _state.get(k), now[k]])
	for k: String in _state:
		if not now.has(k):
			_came.append("STATE %s: gone" % k)
	_state = now


func _on_post() -> void:
	_post = Time.get_ticks_usec()


static func _cpu_ms() -> float:
	var f := FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ)
	return f.get_line().get_slice(" ", 0).to_float() / 1e6 if f != null else 0.0


## Which kinds of plain material there are in the picture, added to the file (systems/std_looks.gd).
func _note_looks(path: String) -> void:
	const Std := preload("res://systems/std_looks.gd")
	var fresh: Array[int] = []
	tree.node_added.connect(func(n: Node) -> void:
		if n is GeometryInstance3D:
			fresh.append(n.get_instance_id()))
	for n in tree.root.find_children("*", "GeometryInstance3D", true, false):
		fresh.append(n.get_instance_id())
	var had: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	var all: Array = had if had is Array else []
	var keys := {}
	for l: Dictionary in all:
		if l.has("puff") or l.has("shader") or l.has("flat"):
			keys[JSON.stringify(l, "", true).replace(".0", "")] = true
			continue
		var m := StandardMaterial3D.new()
		for k: String in l:
			m.set(k, l[k] if l[k] is bool else int(l[k]))
		keys[str(Std.of(m))] = true
	while true:
		var now := fresh.duplicate()
		fresh.clear()
		for i in 20:
			await tree.process_frame
		var many := keys.size()
		for id: int in now:
			var g := instance_from_id(id) as GeometryInstance3D
			if g == null or not g.is_inside_tree():
				continue
			if not g.is_visible_in_tree():
				fresh.append(id)
				continue
			var mats: Array = [g.material_override, g.material_overlay]
			if g is MeshInstance3D and g.mesh != null:
				for i in g.mesh.get_surface_count():
					mats.append(g.get_active_material(i))
			elif g is MultiMeshInstance3D and g.multimesh != null and g.multimesh.mesh != null:
				for i in g.multimesh.mesh.get_surface_count():
					mats.append(g.multimesh.mesh.surface_get_material(i))
			elif g is CPUParticles3D and g.mesh != null:
				for i in g.mesh.get_surface_count():
					mats.append(g.mesh.surface_get_material(i))
			elif g is GPUParticles3D:
				for d in g.draw_passes:
					if g.get_draw_pass_mesh(d) != null:
						for i in g.get_draw_pass_mesh(d).get_surface_count():
							mats.append(g.get_draw_pass_mesh(d).surface_get_material(i))
			if g is GPUParticles3D and (g as GPUParticles3D).process_material is ParticleProcessMaterial:
				var puff := Std.of_puff((g as GPUParticles3D).process_material)
				var key := JSON.stringify(puff, "", true)
				if not keys.has(key):
					keys[key] = true
					all.append(puff)
					print("LOOK_NOTED %s <- %s" % [puff, str(tree.root.get_path_to(g)).right(60)])
			if g is Label3D or g is Sprite3D:
				var flat := Std.of_flat(g)
				var fk := JSON.stringify(flat, "", true)
				if not keys.has(fk):
					keys[fk] = true
					all.append(flat)
					print("LOOK_NOTED %s <- %s" % [flat, str(tree.root.get_path_to(g)).right(60)])
			var mesh: Mesh = null
			if g is MeshInstance3D and (g as MeshInstance3D).skin == null:
				mesh = (g as MeshInstance3D).mesh
			elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
				mesh = (g as MultiMeshInstance3D).multimesh.mesh
			for i in (mesh.get_surface_count() if mesh != null else 0):
				var worn: Material = g.material_override
				if worn == null:
					worn = (g as MeshInstance3D).get_active_material(i) if g is MeshInstance3D else mesh.surface_get_material(i)
				while worn != null:
					var pair: Dictionary = Std.of_pair(worn, mesh, i) if worn is ShaderMaterial else {}
					var pk := JSON.stringify(pair, "", true)
					if not pair.is_empty() and not keys.has(pk):
						keys[pk] = true
						all.append(pair)
						print("LOOK_NOTED %s <- %s" % [pair, str(tree.root.get_path_to(g)).right(60)])
					worn = worn.next_pass
			for m: Material in mats:
				if m is BaseMaterial3D and not keys.has(str(Std.of(m))):
					keys[str(Std.of(m))] = true
					all.append(Std.of(m))
					print("LOOK_NOTED %s <- %s" % [Std.of(m), str(tree.root.get_path_to(g)).right(60)])
		if keys.size() != many:
			var f := FileAccess.open(path, FileAccess.WRITE)
			f.store_string("[\n" + ",\n".join(all.map(func(l: Dictionary) -> String: return "\t" + JSON.stringify(l, "", true))) + "\n]\n")


const KINDS := {"mesh": Performance.PIPELINE_COMPILATIONS_MESH, "surface": Performance.PIPELINE_COMPILATIONS_SURFACE, "draw": Performance.PIPELINE_COMPILATIONS_DRAW,
	"canvas": Performance.PIPELINE_COMPILATIONS_CANVAS, "special": Performance.PIPELINE_COMPILATIONS_SPECIALIZATION}
var _kinds := {}
var _looks := {}


func _which() -> String:
	var out := ""
	for k: String in KINDS:
		var n := int(Performance.get_monitor(KINDS[k]))
		if n != int(_kinds.get(k, 0)):
			out += " %s+%d" % [k, n - int(_kinds.get(k, 0))]
		_kinds[k] = n
	return out


func _new_looks() -> Array[String]:
	var out: Array[String] = []
	for g: GeometryInstance3D in tree.root.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree():
			continue
		for look in _looks_of(g):
			if not _looks.has(look):
				_looks[look] = true
				out.append("%s <- %s" % [look, str(tree.root.get_path_to(g)).right(50)])
	return out


## What is flat, and what is in a picture of its own (a portrait, a tag): each has pipelines too, by the kind of picture it is drawn
## into, and the lens above sees neither.
func _flat_round(n: Node, where: String) -> void:
	for c in n.get_children(true):
		var at := where
		if c is SubViewport:
			var v := c as SubViewport
			if v.render_target_update_mode == SubViewport.UPDATE_DISABLED:
				continue
			at = "in a picture (clear %s, msaa %d %d, hdr %s, scale %.2f) " % [v.transparent_bg, v.msaa_2d, v.msaa_3d, v.use_hdr_2d, v.scaling_3d_scale]
		elif c is CanvasLayer and not (c as CanvasLayer).visible:
			continue
		elif c is CanvasItem:
			var i := c as CanvasItem
			if not i.visible:
				continue
			var m := i.material
			var how := "-" if m == null else (m as ShaderMaterial).shader.resource_path.get_file() + str((m as ShaderMaterial).shader.get_instance_id() % 1000) if m is ShaderMaterial and (m as ShaderMaterial).shader != null else m.get_class()
			var own: Script = i.get_script()
			_meet("FLAT %s%s %s clip %d %s" % [at, i.get_class(), how, i.clip_children, own.resource_path.get_file() if own != null else ""], c)
		elif c is GeometryInstance3D and at != "":
			if (c as GeometryInstance3D).is_visible_in_tree():
				for look in _looks_of(c):
					_meet(at + look, c)
		_flat_round(c, at)


func _meet(look: String, who: Node) -> void:
	if not _met.has(look):
		_met[look] = true
		_came.append("%s <- %s" % [look, str(tree.root.get_path_to(who)).right(60)])


## On the edge of where it fades out with distance: see-through for those metres, and drawn by the see-through pipeline (2027-01-01).
static func _half_gone(g: GeometryInstance3D) -> bool:
	if g.visibility_range_fade_mode != GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF or not g.is_inside_tree() or g.get_viewport().get_camera_3d() == null:
		return false
	var d := g.get_viewport().get_camera_3d().global_position.distance_to(g.global_transform * g.get_aabb().get_center())
	return g.visibility_range_end > 0.0 and absf(d - g.visibility_range_end) < g.visibility_range_end_margin + 1.0 \
			or g.visibility_range_begin > 0.0 and absf(d - g.visibility_range_begin) < g.visibility_range_begin_margin + 1.0


static func _strip(mesh: Mesh, surface: int) -> bool:
	return mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES or mesh is ImmediateMesh


static func _looks_of(g: GeometryInstance3D) -> Array[String]:
	var out: Array[String] = []
	if g is Label3D or g is Sprite3D:
		out.append(str(preload("res://systems/std_looks.gd").of_flat(g)))
		return out
	var mesh: Mesh = null
	if g is MeshInstance3D:
		mesh = (g as MeshInstance3D).mesh
	elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
		mesh = (g as MultiMeshInstance3D).multimesh.mesh
	# (What a cloud is made of: it said "particles" here, and a cloud that had never been drawn was nothing new, 2027-01-01.)
	elif g is GPUParticles3D and (g as GPUParticles3D).emitting:
		mesh = (g as GPUParticles3D).draw_pass_1
	elif g is CPUParticles3D and (g as CPUParticles3D).emitting:
		mesh = (g as CPUParticles3D).mesh
	for i in (mesh.get_surface_count() if mesh != null else 0):
		var m: Material = g.material_override
		if m == null and g is MeshInstance3D:
			m = (g as MeshInstance3D).get_active_material(i)
		elif m == null:
			m = mesh.surface_get_material(i)
		var over_it := false
		while m != null:
			var sh := "?"
			if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
				sh = (m as ShaderMaterial).shader.resource_path.get_file() + str((m as ShaderMaterial).shader.get_instance_id() % 1000)
			elif m is BaseMaterial3D:
				var b := m as BaseMaterial3D
				sh = "std x%s %s" % [b.albedo_texture != null, JSON.stringify(preload("res://systems/std_looks.gd").of(b))]
			var look := "%s f%d%s%s%s" % [sh, (int((mesh as ArrayMesh).surface_get_format(i)) & 0xfffffff if mesh is ArrayMesh else -1), " mm" if g is MultiMeshInstance3D else "",
				" sh" if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else "", " skin" if g is MeshInstance3D and (g as MeshInstance3D).skin != null else ""]
			# (Turned inside out, or fading: pipelines of their own that Godot does not make ahead.)
			look += (" mirrored" if g.global_basis.determinant() < 0.0 else "") + (" faded" if g.transparency > 0.0 else "") + (" HALF GONE" if _half_gone(g) else "")
			# (Strips and lines too, and the skin laid over the whole: neither was in this list, and both have pipelines of their own.)
			if _strip(mesh, i):
				look += " strip"
			out.append(look)
			if m == g.material_overlay:
				over_it = true
			m = m.next_pass
			if m == null and not over_it:
				m = g.material_overlay
	return out


static func _built() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)
		+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))


const Notes := preload("res://systems/frame_notes.gd")
var _notes: Notes
var _look_in := 0


## What a probe calls it; one that says nothing gets what the game itself says it is at ("game minuette", "story the hurricane",
## "scene <who asked for it>"): tools/lag_table.py puts those in its table.
func _where() -> String:
	if part == "":
		var ranch := tree.current_scene
		if _notes == null and ranch != null and "boot_done" in ranch and bool(ranch.get("boot_done")):
			_notes = Notes.new()
			_notes._tree = tree
			_notes.ranch = ranch
			Cinematic.name_callers = true
		if _notes == null:
			return ""
		_look_in -= 1
		if not is_instance_valid(_notes.ranch):
			_notes = null
			return ""
		if _look_in <= 0 or Cinematic.is_playing() != _notes.at.begins_with("scene"):
			_look_in = 15
			_notes.at = _notes.where()
		return _notes.at
	var w := part
	if Cinematic.is_playing():
		w += " (film)"
	return w


## Called as a frame begins: the one before it is over.
func _on_frame() -> void:
	var now := Time.get_ticks_usec()
	var cpu := _cpu_ms()
	var pipes := _built()
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var res := int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	var did := BootClock.take()
	if _end > 0:
		# This frame's ticks have been run by now, and belong to it: a frame here is from one process_frame to the next,
		# so: scripts, drawing, and then the ticks of the next.
		var ms := (now - _end) / 1000.0
		var work := cpu - _cpu
		var script := (_pre - _end) / 1000.0 if _pre > _end else 0.0
		var draw := (_post - _pre) / 1000.0 if _pre > _end else 0.0
		var phys := (now - _phys) / 1000.0 if _ticks > 0 else 0.0
		var rid := tree.root.get_viewport_rid()
		var gpu := RenderingServer.viewport_get_measured_render_time_gpu(rid)
		var w := _where()
		if not _rows.has(w):
			_rows[w] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), 0]
		var row: Array = _rows[w]
		row[0].append(work)
		row[1].append(gpu)
		row[2].append(ms)
		row[3].append(phys)
		row[4] += pipes - _pipes
		if ms > 33.4 or work > over:
			var who := {}
			for s in _fresh:
				who[s] = int(who.get(s, 0)) + 1
			var names := who.keys()
			names.sort_custom(func(a: String, b: String) -> bool: return who[a] > who[b])
			var most: Array[String] = []
			for n: String in names.slice(0, 5):
				most.append("%s*%d" % [n, who[n]])
			print("HITCH %5.1f work=%.1f phys=%.1f script=%.1f draw=%.1f rest=%.1f gpu=%.1f ticks=%d pipes=%d nodes=%+d res=%+d f=%d t=%.1f [%s] new: %s did: %s" % [ms, work, phys, script, draw,
				ms - phys - script - draw, gpu, _ticks, pipes - _pipes, nodes - _nodes, res - _res, Engine.get_process_frames() - 1, now / 1e6, w, " ".join(most), did])
			var kinds := _which() if pipes != _pipes else ""
			if draw > 100.0 and pipes != _pipes:
				_stood += 1
			if kinds != "":
				print("PIPES f=%d%s" % [Engine.get_process_frames() - 1, kinds])
				if draw > 30.0 and OS.get_cmdline_user_args().has("--looks"):
					for l in _new_looks():
						print("   LOOK ", l)
					for l in _came:
						print("   CAME ", l)
			if draw > 100.0 and OS.has_environment("FILLY_HITCH_SHOTS"):
				# (What it was that was seen for the first time.)
				tree.root.get_texture().get_image().save_jpg("%s/hitch_%d.jpg" % [OS.get_environment("FILLY_HITCH_SHOTS"), Engine.get_process_frames() - 1])
	# (The game's settings put it on. The headless screen the probes draw on then holds every slow frame another 9 ms.)
	if Engine.get_process_frames() % 60 == 0 and DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_ticks = 0
	_fresh.clear()
	_pipes = pipes
	_nodes = nodes
	_res = res
	_cpu = _cpu_ms()
	_end = Time.get_ticks_usec()


func _finish() -> void:
	tree.process_frame.disconnect(_on_frame)
	RenderingServer.frame_pre_draw.disconnect(_on_pre)
	RenderingServer.frame_post_draw.disconnect(_on_post)
	var all := [0, 0, 0, 0]
	for w: String in _rows:
		var r: Array = _rows[w]
		var ms: PackedFloat32Array = r[2]
		var n := [0, 0, 0]
		for x: float in r[0]:
			n[0] += int(x > 16.7)
			n[1] += int(x > 25.0)
			n[2] += int(x > 50.0)
		all[0] += ms.size()
		for i in 3:
			all[i + 1] += n[i]
		var line := "BOOK %-34s %5d frames" % [w, ms.size()]
		for k: Array in [["work", 0], ["gpu", 1], ["frame", 2], ["ticks", 3]]:
			var a: PackedFloat32Array = r[k[1]]
			a.sort()
			line += "  %s %.1f/%.1f/%.1f/%.1f" % [k[0], a[a.size() / 2], a[int(a.size() * 0.95)], a[int(a.size() * 0.99)], a[-1]]
		print(line, "  work over 17/25/50: %d %d %d  pipes %d" % [n[0], n[1], n[2], r[4]])
	var done := OS.get_environment("FILLY_BOOK_DONE")
	if done != "":
		FileAccess.open(done, FileAccess.WRITE).store_string("ok")
	print("BOOK closes: %d frames, work over 17: %d, over 25: %d, over 50: %d. Video memory %d MB, was %d. Stood still for a pipeline: %d" % [all[0], all[1], all[2], all[3], _video(), _vram, _stood])
