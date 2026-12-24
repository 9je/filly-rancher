extends SceneTree
## DOES IT FLICKER TO THE EYE: goes to each spot tools/world_scan_run.py found (SPOTS=<json> ... flicker), holds
## the world and the lens still and changes only the lens's near distance by a hair. No edge moves; only which
## of two surfaces in one plane wins. So every pixel that changes is flicker. (The sun casts no shadow
## meanwhile: its shadow map is laid out from the near distance, and every shadow's edge moved with it.)
## Each spot twice: with every material at one place in line (shaders/ahead.gdshaderinc), and as the game has it.
## One line a spot: SEEN <n> <place> <kind> without=<pixels of 640x360> px=<the same, as it is> <who>. Needs the GPU.
##   -- --spots=<abs json> --out=<abs dir> [--place=valley] [--from=0] [--most=60]     FLICKER_LOOK_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const FRAMES := 5
const SIZE := Vector2i(640, 360)
var ranch: Node
var cam: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var file := ""
	var only := ""
	var from := 0
	var most := 999
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--spots="):
			file = a.substr(8)
		elif a.begins_with("--place="):
			only = a.substr(8)
		elif a.begins_with("--from="):
			from = int(a.substr(7))
		elif a.begins_with("--most="):
			most = int(a.substr(7))
	DirAccess.make_dir_recursive_absolute(out)
	var spots: Array = JSON.parse_string(FileAccess.get_file_as_string(file))
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(ranch.get("_world") as Object).call("pin", 1, 0)
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	(ranch.get("player") as Node3D).visible = false
	await Boot.frames(self, 20)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 4000.0
	cam.fov = 60.0
	ranch.add_child(cam)
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	var at := ""
	var done := 0
	for i in range(from, spots.size()):
		var s: Dictionary = spots[i]
		if only != "" and not String(s.place) in only.split(","):
			continue
		if done >= most:
			break
		done += 1
		if s.place != at:
			at = s.place
			paused = false
			Engine.time_scale = 1.0
			go(ranch, at)
			await Boot.frames(self, 30)
			(ranch.get("player") as Node3D).visible = false
			paused = true
			Engine.time_scale = 0.0
			_line_up()
		await _look(i, s, out)
	print("FLICKER_LOOK_DONE %d" % done)
	quit()


## Every material that has a place in line, and it; and the lights that cast no more shadows.
var _line: Array = []


func _line_up() -> void:
	_line = []
	var seen := {}
	for n: Node in root.find_children("*", "", true, false):
		if n is Light3D:
			(n as Light3D).shadow_enabled = false
		elif n is GeometryInstance3D:
			var of: Array = [(n as GeometryInstance3D).material_override]
			var mesh: Mesh = (n as MeshInstance3D).mesh if n is MeshInstance3D else (n as MultiMeshInstance3D).multimesh.mesh if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null else null
			if mesh != null:
				for k in mesh.get_surface_count():
					of.append(mesh.surface_get_material(k))
					if n is MeshInstance3D:
						of.append((n as MeshInstance3D).get_surface_override_material(k))
			for m: Variant in of:
				if m is ShaderMaterial and not seen.has(m):
					seen[m] = true
					var a: Variant = (m as ShaderMaterial).get_shader_parameter(&"ahead")
					if a != null:
						_line.append([m, a, (m as ShaderMaterial).get_shader_parameter(&"ahead_swatches")])
	print("LINE %d materials" % _line.size())


func _in_line(on: bool) -> void:
	for q: Array in _line:
		(q[0] as ShaderMaterial).set_shader_parameter(&"ahead", q[1] if on else 0.0)
		(q[0] as ShaderMaterial).set_shader_parameter(&"ahead_swatches", q[2] if on else Vector2.ZERO)


static func go(ranch: Node, id: String) -> void:
	if id == "palace":
		(ranch.call("ensure_palace_interior") as Node3D).visible = true
	elif id == "factory":
		ranch.call("rainbow_factory").call("enter")
	elif id != "valley":
		var p := ranch.call(id) as Node3D
		if p.has_method("show_for_probe"):
			p.call("show_for_probe")
		else:
			p.call("_build")
			p.set("inside", true)
			(ranch.get("rnl_world") as Node3D).visible = false


func _look(i: int, s: Dictionary, out: String) -> void:
	var p := Vector3(s.at[0], s.at[1], s.at[2])
	var n := Vector3(s.n[0], s.n[1], s.n[2])
	var side := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var back := clampf(sqrt(float(s.m2)) * 1.2, 1.4, 5.0)
	var v := (n * 0.8 + side * 0.5 + (Vector3.UP * 0.25 if absf(n.y) < 0.9 else Vector3.ZERO)).normalized()
	cam.global_position = p + v * back
	cam.look_at(p, Vector3.UP if absf(v.y) < 0.95 else Vector3.RIGHT)
	cam.current = true
	_in_line(false)
	var was := await _measure()
	_in_line(true)
	var got := await _measure()
	var px: int = got[0]
	var pics: Array[Image] = got[2]
	print("SEEN %d %s %s without=%d px=%d m2=%s at=%.0f,%.0f,%.0f %s" % [i, s.place, s.kind, was[0], px, s.m2, p.x, p.y, p.z, s.who])
	if int(was[0]) > 12:
		_mark(was, out.path_join("s_%03d_0.jpg" % i))
	pics[0].save_jpg(out.path_join("s_%03d_a.jpg" % i), 0.9)
	if px > 12:
		_mark(got, out.path_join("s_%03d_b.jpg" % i))


func _mark(got: Array, file: String) -> void:
	var m := (got[2][0] as Image).duplicate() as Image
	for q in SIZE.x * SIZE.y:
		if got[1][q] == 2:
			m.set_pixel(q % SIZE.x, q / SIZE.x, Color.MAGENTA)
	m.save_jpg(file, 0.9)


## [pixels that flicker, which, the pictures]
func _measure() -> Array:
	for k in 3:
		await process_frame
	var pics: Array[Image] = []
	for k in FRAMES + 1:
		# The first two are the same: what differs there moves by itself (a sparkle), and does not count.
		cam.near = 0.05 + 0.00037 * maxi(k - 1, 0)
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_NEAREST)
		img.convert(Image.FORMAT_RGB8)
		pics.append(img)
	cam.near = 0.05
	var hot := PackedByteArray()
	hot.resize(SIZE.x * SIZE.y)
	_differ(pics[0].get_data(), pics[1].get_data(), hot, 1)
	var px := 0
	for k in range(1, FRAMES):
		px += _differ(pics[1].get_data(), pics[k + 1].get_data(), hot, 2)
	return [px, hot, pics]


func _differ(a: PackedByteArray, b: PackedByteArray, hot: PackedByteArray, mark: int) -> int:
	if a == b:
		return 0
	var n := 0
	for q in a.size() / 3:
		var o := q * 3
		if a[o] != b[o] or a[o + 1] != b[o + 1] or a[o + 2] != b[o + 2]:
			if absi(a[o] - b[o]) + absi(a[o + 1] - b[o + 1]) + absi(a[o + 2] - b[o + 2]) > 24 and hot[q] == 0:
				hot[q] = mark
				n += 1
	return n
