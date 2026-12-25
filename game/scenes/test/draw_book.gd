extends SceneTree
## WHAT ONE FRAME DRAWS (lag 1A, 2026-12-25: the ordinary frame). The same views each run, by day and by night, with a
## full herd in the pens: the engine's own counts for the picture and for the shadows, and who they come from.
##   -- --out=/abs/dir [--quality=2] [--views=a,b] [--time=day,night] [--pics] [--names] [--ab] [--free]
##   --names  every drawn thing of a view, with its passes, into <out>/<view>_<time>.json (tools/draw_table.py adds it up)
##   --ab     each view twice in the same stopped moment: as it was before (LEGACY below) and as it is
## DRAWS lines; DRAW_BOOK_DONE.
const Boot := preload("res://scenes/test/ps_boot.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")
const CAST := [&"twilight", &"fluttershy", &"rarity", &"applejack", &"rainbowdash", &"pinkiepie",
	&"derpyhooves", &"applebloom", &"lyra", &"bonbon", &"carrottop", &"octavia", &"trixie",
	&"cheerilee", &"redheart", &"berrypunch", &"caramel", &"lotusblossom", &"minuette", &"soarin"]
var ranch: Node
var rig: Node3D
var out := ""


func arg(key: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a == "--" + key:
			return "1"
		if a.begins_with("--%s=" % key):
			return a.substr(key.length() + 3)
	return d


func _initialize() -> void:
	out = arg("out")
	create_timer(float(arg("deadline", "840"))).timeout.connect(func() -> void:
		print("DRAW_BOOK_TIMEOUT")
		quit(3))
	_run.call_deferred()


## The whole valley open, the pens full, the preset fixed and nothing written over the picture. The pens' middle.
func _open() -> Vector2:
	seed(7)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	rig = ranch.get("_rig")
	var story: Object = ranch.call("get_story")
	for f: String in ["has_scoop", "met_fennel", "tumble_joined", "met_bramble", "met_pip", "depot_explained", "palace_open", "permit_lake"]:
		story.call("set_flag", f)
	for d: Dictionary in load("res://systems/story_calendar.gd").ORDER:
		for f: String in d.begun:
			story.call("set_flag", f)
		story.call("set_flag", d.done)
	for f in ranch.call("get_region_fences"):
		f.call("set_open", true)
	root.get_window().size = Vector2i(1920, 1080)
	var st: Object = ranch.get("_settings")
	st.set("quality_auto", false)
	st.set("quality", int(arg("quality", "2")))
	st.call("apply_graphics", root.get_viewport(), false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		hud.visible = false
	for c in ranch.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	var pens := _fill_pens()
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	return pens


func _run() -> void:
	var pens := await _open()
	var views := {
		"ranch_gate": [Vector2(-59, 20), Vector2(-75, 6)],
		"ranch_house": [Vector2(-75, 6), Vector2(-59, 20)],
		"ranch_east": [Vector2(-60, -2), Vector2(-20, 4)],
		"pens_south": [pens + Vector2(0, 14), pens],
		"pens_east": [pens + Vector2(15, 0), pens],
		"pens_near": [pens + Vector2(0, 2), pens + Vector2(6, -6)],
		"town_in": [Vector2(-40, 2), Vector2(-4, 8)],
		"town_square": [Vector2(-4, 8), Vector2(2, -14)],
		"town_west": [Vector2(8, 0), Vector2(-40, 4)],
		"town_north": [Vector2(2, -14), Vector2(-14, -30)],
		"west_field": [Vector2(-112, -30), Vector2(-60, 0)],
		"west_out": [Vector2(-90, -20), Vector2(-130, -40)],
		"orchard": [Vector2(30, 50), Vector2(6, 20)],
		"lake": [Vector2(60, 60), Vector2(98, 4)],
		"north": [Vector2(10, -60), Vector2(-14, 0)],
	}
	var only := arg("views")
	var world: Object = ranch.get("_world")
	for time: String in arg("time", "day,night").split(","):
		world.call("order", [24, 0, false])
		world.call("set_elapsed", 1200.0 * 24 + {"day": 420.0, "dusk": 700.0, "night": 1000.0}[time])
		await _settle(2.5)
		for v: String in views:
			if only != "" and not only.split(",").has(v):
				continue
			await _view(v, time, views[v][0], views[v][1])
	if arg("extras") != "":
		await _extras(pens)
	print("DRAW_BOOK_DONE")
	quit(0)


func _fill_pens() -> Vector2:
	var slots: Array = ranch.call("plot_slots")
	var plot: PlotData = null
	for p: PlotData in ranch.call("plots_catalogue").all():
		if String(p.id) == "pen_large":
			plot = p
	var mid := Vector2.ZERO
	var n := 0
	for s: PlotSlot in slots:
		mid += Vector2(s.global_position.x, s.global_position.z) / slots.size()
		var old := s.get_built() as Pen
		if old != null and old.capacity < plot.capacity:
			s.demolish()
		if s.is_overgrown():
			s.set_overgrown(false)
		if s.is_empty():
			s.build(plot)
		var pen := s.get_built() as Pen
		while pen != null and not pen.is_full():
			pen.add_pony(PonyInstanceScript.create(CAST[n % CAST.size()]))
			n += 1
	print("DRAW_BOOK pens at %s, %d ponies in %d" % [mid, n, slots.size()])
	return mid


func _settle(secs: float) -> void:
	var until := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < until:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await process_frame


## The sheds that are one mesh each, a pen's post right against the lens, and the beach under its own sky.
func _extras(pens: Vector2) -> void:
	world_day()
	await _settle(2.0)
	await _view("sheds", "day", Vector2(-104, -8), Vector2(-117, -14))
	var cam := Camera3D.new()
	root.add_child(cam)
	for n: Node in root.find_children("Fence", "MeshInstance3D", true, false):
		var pen := n.get_parent() as Node3D
		if not pen.has_method("build_shell"):
			continue
		var post := pen.find_child("Side0Post*", true, false) as Node3D
		var side := (post.global_position - pen.global_position).normalized()
		for out_by: float in [0.5, 3.0]:
			cam.global_position = post.global_position + Vector3(side.x, 0.2, side.z) * out_by
			cam.look_at(pen.global_position + Vector3.UP * 0.8)
			cam.make_current()
			await _settle(0.5)
			print("LENS %.1f whole=%s post=%s" % [out_by, (n as Node3D).visible, post.visible])
			await Boot.shot(self, out, "lens_%d" % int(out_by * 10.0))
		break
	cam.queue_free()
	(ranch.call("tide_beach") as Node).call("show_for_probe")
	await _settle(4.0)
	paused = true
	_codes.clear()
	_legacy(true)
	await _settle(0.6)
	await _tell("beach", "day_was", Vector2.ZERO)
	_legacy(false)
	await _settle(0.6)
	await _tell("beach", "day", Vector2.ZERO)
	paused = false


func world_day() -> void:
	(ranch.get("_world") as Object).call("order", [24, 0, false])
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 * 24 + 420.0)


func _view(v: String, time: String, from: Vector2, to: Vector2) -> void:
	var d := to - from
	var y := float((ranch.get("rnl_world") as Object).call("surface_at", from.x, from.y)) + 0.1
	paused = false
	ranch.call("_place_player", Vector3(from.x, y, from.y), atan2(-d.x, -d.y))
	await _settle(2.0)
	# Moving: what the ponies' skins cost too.
	var live := await _times(40)
	paused = true
	for i in 4:
		await process_frame
	# (The depth pass cannot be tried here: the engine makes its pipelines for it at the start, and turned off later the
	# picture is wrong. game/override.cfg, [rendering] driver/depth_prepass/enable=false, for one run.)
	if arg("ab") != "":
		_legacy(true)
		await _settle(0.6)
		await _tell(v, time + "_was", Vector2.ZERO)
		_legacy(false)
		await _settle(0.6)
	await _tell(v, time, live)
	paused = false


## As it was, in place: filled in as things are changed, so a run compares both in one stopped moment.
var _codes := {}


func _legacy(on: bool) -> void:
	if _codes.is_empty():
		for g in root.find_children("*", "GeometryInstance3D", true, false):
			var r := _mats(g as GeometryInstance3D)
			for m: Material in r:
				while m != null:
					if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
						_codes[(m as ShaderMaterial).shader] = ""
					m = m.next_pass
		for s: Shader in _codes.keys():
			var c := s.code
			if c.contains("#ifdef CUT_OUT") and not c.contains("#define CUT_OUT"):
				_codes[s] = [c, c.replace("shader_type spatial;", "shader_type spatial;\n#define CUT_OUT")]
			elif s == ToonStyler.OUTLINE:
				_codes[s] = [c, c.replace("\tALPHA = 1.0;", "").replace("depth_draw_always", "depth_draw_opaque")]
			else:
				_codes.erase(s)
	for s: Shader in _codes:
		s.code = _codes[s][1 if on else 0]
	# The pens in their sixty sticks, the far scene ponies whole, the faces' little parts in the shadow map.
	var budget: Node = null
	for n in ranch.get_children():
		if n.get_script() == preload("res://systems/render_budget.gd"):
			budget = n
	if budget != null:
		if on:
			_far_folk.clear()
			for id: int in (budget.get("_plain_folk") as Dictionary).keys():
				if is_instance_id_valid(id):
					_far_folk.append(instance_from_id(id))
		for a: Object in _far_folk:
			budget.call("_plain", a, not on)
	for g: GeometryInstance3D in root.find_children("Fence", "MeshInstance3D", true, false):
		if g.get_parent().has_method("_show_whole"):
			g.get_parent().call("_show_whole", not on)
	if on:
		_bits.clear()
		for body: GeometryInstance3D in root.find_children("Base_Body*", "MeshInstance3D", true, false):
			if body.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				continue
			for g: GeometryInstance3D in body.get_parent().find_children("Base_*", "MeshInstance3D", true, false):
				if (g.name.begins_with("Base_Eye") or g.name.begins_with("Base_Iris")) \
						and g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					_bits.append(g)
	for g in _bits:
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	print("LEGACY %s budget=%s far_folk=%d bits=%d" % [on, budget != null, _far_folk.size(), _bits.size()])


var _far_folk: Array[Object] = []
var _bits: Array[GeometryInstance3D] = []


func _mats(g: GeometryInstance3D) -> Array:
	var got := []
	var mesh: Mesh = (g as MeshInstance3D).mesh if g is MeshInstance3D else null
	if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
		mesh = (g as MultiMeshInstance3D).multimesh.mesh
	if g.material_override != null:
		got.append(g.material_override)
	if mesh != null:
		for i in mesh.get_surface_count():
			var m: Material = (g as MeshInstance3D).get_surface_override_material(i) if g is MeshInstance3D else null
			got.append(m if m != null else mesh.surface_get_material(i))
	return got


func _times(frames: int) -> Vector2:
	var cpu: Array[float] = []
	var gpu: Array[float] = []
	for i in frames:
		await process_frame
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu())
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	cpu.sort()
	gpu.sort()
	return Vector2(cpu[frames / 2], gpu[frames / 2])


func _tell(v: String, time: String, live: Vector2) -> void:
	var t := await _times(60)
	var vp := root.get_viewport_rid()
	var n := []
	for type in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
		for info in [RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME]:
			n.append(RenderingServer.viewport_get_render_info(vp, type, info))
	var lf := FileAccess.open("/proc/loadavg", FileAccess.READ)
	var load_now := lf.get_line().get_slice(" ", 0) if lf != null else "?"
	var who := _who(v, time)
	print("DRAWS %s %s seen=%d objs=%d prims=%dk shadow=%d shobjs=%d shprims=%dk mats=%d skins=%d skinsurf=%d lamps=%d tex=%dMB buf=%dMB cpu=%.2f gpu=%.2f livecpu=%.2f livegpu=%.2f load=%s" % [
		v, time, n[0], n[1], n[2] / 1000, n[3], n[4], n[5] / 1000, who.mats, who.skins, who.skinsurf, who.lamps,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576, t.x, t.y, live.x, live.y, load_now])
	if arg("pics") != "":
		await Boot.shot(self, out, "%s_%s" % [v, time])


## Everything in the picture and in each square of the sun's shadow, asked of the engine's own culling.
func _who(v: String, time: String) -> Dictionary:
	var cam := root.get_camera_3d()
	var scenario := cam.get_world_3d().scenario
	var eye := cam.global_position
	var passes: Array = [cam.get_frustum()]
	var sun: DirectionalLight3D = null
	for l in root.find_children("*", "DirectionalLight3D", true, false):
		if (l as DirectionalLight3D).is_visible_in_tree() and (l as DirectionalLight3D).shadow_enabled:
			sun = l
	if sun != null:
		passes.append_array(_splits(cam, sun))
	var rows := {}
	var mats := {}
	var skins := 0
	var skinsurf := 0
	for k in passes.size():
		for id in RenderingServer.instances_cull_convex(passes[k], scenario):
			var g := instance_from_id(id) as GeometryInstance3D
			if g == null or not g.is_visible_in_tree():
				continue
			var far := (g.global_transform * g.get_aabb()).get_center().distance_to(eye)
			if (g.visibility_range_end > 0.0 and far > g.visibility_range_end) or far < g.visibility_range_begin:
				continue
			if k > 0 and g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				continue
			if not rows.has(id):
				rows[id] = _row(g, far)
			rows[id].p.append(k)
	var list := []
	for id: int in rows:
		var r: Dictionary = rows[id]
		if r.p.has(0):
			for m: int in r.m:
				mats[m] = true
			if r.skin:
				skins += 1
				skinsurf += r.s
		list.append(r)
	if arg("names") != "":
		var f := FileAccess.open(out.path_join("%s_%s.json" % [v, time]), FileAccess.WRITE)
		f.store_string(JSON.stringify(list))
	var lamps := 0
	for type: String in ["OmniLight3D", "SpotLight3D"]:
		for l in root.find_children("*", type, true, false):
			if (l as Light3D).is_visible_in_tree() and (l as Light3D).shadow_enabled:
				lamps += 1
	return {"mats": mats.size(), "skins": skins, "skinsurf": skinsurf, "lamps": lamps}


func _row(g: GeometryInstance3D, far: float) -> Dictionary:
	var mesh: Mesh = null
	var copies := 1
	var mi := g as MeshInstance3D
	if mi != null:
		mesh = mi.mesh
	elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
		var mm := (g as MultiMeshInstance3D).multimesh
		mesh = mm.mesh
		copies = mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
	var row := {"n": String(g.get_path()).trim_prefix("/root/"), "c": g.get_class(), "s": 1, "o": 0, "a": 0, "d": snappedf(far, 0.1), "k": copies,
		"z": snappedf(g.get_aabb().size.length() * g.global_basis.get_scale().x, 0.01), "cast": g.cast_shadow, "m": [], "g": [], "p": [], "t": 0,
		"mesh": 0, "skin": mi != null and mi.skin != null, "end": g.visibility_range_end}
	if mesh == null:
		return row
	row.s = mesh.get_surface_count()
	row.mesh = mesh.get_instance_id()
	for i in row.s:
		var m: Material = mesh.surface_get_material(i)
		if mi != null and mi.get_surface_override_material(i) != null:
			m = mi.get_surface_override_material(i)
		if g.material_override != null:
			m = g.material_override
		if m != null:
			row.m.append(m.get_instance_id())
			if m.next_pass != null:
				row.o += 1
			row.g.append(_like(m))
			var sm := m as ShaderMaterial
			if sm != null and sm.shader != null and _writes_alpha(sm.shader):
				row.a += 1
		if mesh is ArrayMesh:
			var idx := (mesh as ArrayMesh).surface_get_array_index_len(i)
			row.t += (idx if idx > 0 else (mesh as ArrayMesh).surface_get_array_len(i)) / 3
	return row


## The same for two materials that differ only in their one plain color: those could be one surface with painted corners.
func _like(m: Material) -> String:
	var sm := m as ShaderMaterial
	if sm == null or sm.shader == null:
		return str(m.get_instance_id())
	if not _likes.has(sm):
		var own := [sm.shader.get_instance_id(), sm.next_pass != null]
		for u: Dictionary in sm.shader.get_shader_uniform_list():
			if u.name != "albedo":
				own.append(sm.get_shader_parameter(u.name))
		_likes[sm] = str(hash(own))
	return _likes[sm]


var _likes := {}
var _alpha := {}


func _writes_alpha(s: Shader) -> bool:
	if arg("ab") != "" and _codes.has(s) and _codes[s][0] != s.code:
		return true
	if not _alpha.has(s):
		_alpha[s] = s.code.contains("\tALPHA =") and (s.code.contains("#define CUT_OUT") or not s.code.contains("#ifdef CUT_OUT"))
	return _alpha[s]


## The box over the ground each square of the sun's shadow map takes its casters from (renderer_scene_cull.cpp).
func _splits(cam: Camera3D, sun: DirectionalLight3D) -> Array:
	var ends: Array[float] = []
	var far := sun.directional_shadow_max_distance
	match sun.directional_shadow_mode:
		DirectionalLight3D.SHADOW_ORTHOGONAL:
			ends = [far]
		DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS:
			ends = [far * sun.directional_shadow_split_1, far]
		_:
			ends = [far * sun.directional_shadow_split_1, far * sun.directional_shadow_split_2, far * sun.directional_shadow_split_3, far]
	var size := Vector2(root.size)
	var b := sun.global_basis.orthonormalized()
	var res := []
	var near := cam.near
	for e: float in ends:
		var pts: Array[Vector3] = []
		for z: float in [near, e]:
			for c: Vector2 in [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]:
				pts.append(cam.project_position(c, z))
		var mid := Vector3.ZERO
		for p in pts:
			mid += p / 8.0
		var r := 0.0
		var low := INF
		for p in pts:
			r = maxf(r, p.distance_to(mid))
			low = minf(low, p.dot(b.z))
		var planes: Array[Plane] = [Plane(b.x, mid.dot(b.x) + r), Plane(-b.x, -mid.dot(b.x) + r),
			Plane(b.y, mid.dot(b.y) + r), Plane(-b.y, -mid.dot(b.y) + r), Plane(-b.z, -low), Plane(b.z, low + 10000.0)]
		res.append(planes)
		near = e
	return res
