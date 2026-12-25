extends "res://scenes/test/draw_book.gd"
## WHAT BLINKS WHILE THE LENS MOVES (owner 2026-12-25: "we're having repeated bugs over and over again, especially with
## assets flickering"). Along each path twice, at a fixed step (--fixed-fps 60):
##   walk  at walking pace; what is brighter or darker than anything near it a frame before and a frame after (BLINK), and
##         what is suddenly there or gone (POP)
##   hold  a stop every 0.7 m, five frames in which the lens moves half a pixel and the world stands: whatever goes
##         one way and back again (BLINK) is two surfaces taking turns, a shadow's grain or a cut edge
## tools/flicker_find.py does the finding. Each finding is asked who is there: the line through it against every drawn
## triangle (the first four, with their distance: the same distance twice is two surfaces in one plane), and its three frames
## are kept side by side, 3 times as large. Particles are not drawn (they twinkle on purpose).
## LIGHT says when the sun's shadow, its reach or a film changed, and at which frame. (A film that begins is skipped and
## waited for before the walk; --films leaves it on.)
##   -- --out=/abs/dir [--views=a,b] [--time=dawn,day,dusk,night] [--frames=n] (no more than n steps a path) [--films] [--how=walk,hold] [--quality=2] [--step=1.0] [--sparkles] [--film] [--most=14]
## MOTION / HIT lines.  MOTION_BOOK_DONE.
const B := 4
const WALK := 1.7
var cam: Camera3D
var _tris := {}
var _pens := Vector2.ZERO
var _origin := Vector3.INF
var _down := 0.25


## Each path: how, then its places on the map. walk: along the points, looking where it goes. look: along the points, looking
## at the last one. turn: on the spot, a whole turn. ring: round the second point, looking at it. (Metres; y over the ground.)
func _paths() -> Dictionary:
	var p := _pens
	return {
		"ranch_walk": ["walk", Vector2(-59, 20), Vector2(-68, 12), Vector2(-75, 4)],
		"ranch_turn": ["turn", Vector2(-66, 10)],
		"ranch_east": ["walk", Vector2(-60, -2), Vector2(-42, 1)],
		"pens_in": ["look", p + Vector2(3, 34), p + Vector2(1, 12), p],
		"pens_ring": ["ring", p + Vector2(0, 16), p],
		"pens_turn": ["turn", p + Vector2(0, 2)],
		"pens_lens": ["walk", p + Vector2(-9, 9), p + Vector2(9, 9)],
		"town_in": ["walk", Vector2(-40, 2), Vector2(-20, 6), Vector2(-14, 7)],
		"town_turn": ["turn", Vector2(-4, 8)],
		"town_north": ["walk", Vector2(-1, -2), Vector2(-4, -20)],
		"town_side": ["look", Vector2(10, 10), Vector2(-12, 12), Vector2(2, -14)],
		"west_walk": ["walk", Vector2(-112, -30), Vector2(-94, -20)],
		"west_turn": ["turn", Vector2(-100, -24)],
		"orchard_walk": ["walk", Vector2(30, 50), Vector2(18, 36)],
		"orchard_turn": ["turn", Vector2(22, 40)],
		"lake_walk": ["walk", Vector2(60, 60), Vector2(74, 46)],
		"lake_turn": ["turn", Vector2(64, 56)],
		"north_walk": ["walk", Vector2(10, -60), Vector2(2, -42)],
		"sheds": ["look", Vector2(-98, -4), Vector2(-108, -10), Vector2(-117, -14)],
	}


## The places that are not on the map: the call that stands them up, then paths from where it sets her down, (right, ahead).
## Where she stands on coming in, in the place's own numbers (its `at`).
const DOORS := {"cloudsdale": [Vector3(0, 0.5, 67.5)], "canterlot": [0.0, 98.0, 0.1]}
const PLACES := {
	"beach": ["tide_beach", [["walk", Vector2(0, 0), Vector2(2, 14)], ["turn", Vector2(1, 8)]]],
	"cloud": ["cloudsdale", [["walk", Vector2(0, 0), Vector2(0, 20)], ["turn", Vector2(0, 20)], ["ring", Vector2(0, 26), Vector2(0, 48)]]],
	"canterlot": ["canterlot", [["walk", Vector2(0, 0), Vector2(0, 12)], ["turn", Vector2(0, 6)]]],
	"casino": ["palace", [["walk", Vector2(0, 0), Vector2(0, 12)], ["turn", Vector2(0, 8)]]],
	"factory": ["factory", [["walk", Vector2(0, 0), Vector2(0, 8)], ["turn", Vector2(0, 3)]]],
	"apple": ["appleloosa", [["walk", Vector2(0, 0), Vector2(0, 16)], ["turn", Vector2(0, 10)]]],
	"caves": ["crystal_caves", [["walk", Vector2(0, 0), Vector2(0, 8)], ["turn", Vector2(0, 4)]]],
	"deep": ["deep_everfree", [["walk", Vector2(0, 0), Vector2(0, 14)], ["turn", Vector2(0, 8)]]],
}


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	_pens = await _open()
	(ranch.get("player") as Node3D).visible = false
	(ranch.get("player") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	if arg("sparkles") == "":
		for n in root.find_children("*", "GPUParticles3D", true, false) + root.find_children("*", "CPUParticles3D", true, false):
			(n as Node3D).visible = false
		node_added.connect(func(n: Node) -> void:
			if n is GPUParticles3D or n is CPUParticles3D:
				(n as Node3D).set_deferred("visible", false))
	cam = Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	ranch.add_child(cam)
	var own := rig.find_children("*", "Camera3D", true, false)
	if not own.is_empty():
		cam.near = (own[0] as Camera3D).near
		cam.far = (own[0] as Camera3D).far
		cam.fov = (own[0] as Camera3D).fov
	print("LENS near=%.3f far=%.0f fov=%.0f" % [cam.near, cam.far, cam.fov])
	var vp := root.get_viewport()
	print("LENS msaa=%d aa=%d scale=%.2f shadows=%d" % [vp.msaa_3d, vp.screen_space_aa, vp.scaling_3d_scale, vp.positional_shadow_atlas_size])
	# (A pony's blink runs by the clock on the wall, and here a second of the game takes ten.)
	node_added.connect(func(n: Node) -> void: _no_blink.call_deferred(n.get_instance_id()))
	for n in root.find_children("*", "", true, false):
		_no_blink(n.get_instance_id())
	var only := arg("views").split(",", false)
	var legs := arg("legs").split("+", false)
	if legs.is_empty():
		if arg("gray") != "":
			await _state("gray" + arg("gray"))
		await _leg(only, arg("time", "day"))
	for leg in legs:
		_tag = leg.get_slice("@", 2)
		await _state(_tag)
		await _leg(leg.get_slice("@", 0).split(",", false), leg.get_slice("@", 1))
	for v: String in PLACES:
		if only.has(v):
			await _place(v)
	FileAccess.open(out.path_join("done.l8"), FileAccess.WRITE).store_8(1)
	print("MOTION_BOOK_DONE broken=%d" % _broken)
	quit(0)


var _tag := ""


## "low" (the preset), "high", "gray60" (so many sent away), "gold" (every piece gilt; there is no way back from it).
func _state(tag: String) -> void:
	if tag in ["low", "high"]:
		var st: Object = ranch.get("_settings")
		st.set("quality", 0 if tag == "low" else 2)
		st.call("apply_graphics", root.get_viewport(), false)
	if not tag.begins_with("g"):
		return
	var story: Object = ranch.call("get_story")
	story.call("set_var", "reveal_route", "steward")
	story.call("set_flag", "first_sight")
	story.call("set_var", "gray_sent", int(tag.trim_prefix("gray")) if tag != "gold" else 9)
	var gray: Node = ranch.call("gray_valley")
	gray.call("_find_plain")
	gray.call("_show", gray.call("want"))
	if tag == "gold":
		for id: String in ["mailbox", "farmhouse", "market", "barn", "depot", "fences", "statue", "sun"]:
			(ranch.call("gold_ranch") as Node).call("_gild", id, false)
	await _settle(1.0)
	print("STATE %s gray=%s" % [tag, gray.get("shown")])


func _leg(only: PackedStringArray, times: String) -> void:
	var world: Object = ranch.get("_world")
	for time: String in times.split(","):
		world.call("order", [24, 0, false])
		world.call("set_elapsed", 1200.0 * 24 + {"dawn": 60.0, "day": 420.0, "dusk": 700.0, "night": 1000.0}[time])
		await _settle(2.0)
		var paths := _paths()
		for v: String in paths:
			if only.is_empty() or only.has(v) or only.has(v.get_slice("_", 0)):
				await _go(v, time + _tag, paths[v])


func _no_blink(id: int) -> void:
	var n := instance_from_id(id) if is_instance_id_valid(id) else null
	if n != null and n.get("blink_interval") != null:
		n.set("blink_interval", Vector2(1e6, 1e6))
		n.set("_blink_next", 1e6)
		n.set("_blink_left", 1e6)


func _leave() -> void:
	for id: String in ["tide_beach", "cloudsdale", "canterlot"]:
		var n := ranch.get_node_or_null(NodePath({"tide_beach": "TideBeach", "cloudsdale": "Cloudsdale", "canterlot": "Canterlot"}[id]))
		if n != null and n.get("inside") == true:
			n.call("step_in" if n.has_method("step_in") else "be_inside", false)


func _place(v: String) -> void:
	var id: String = PLACES[v][0]
	_leave()
	var player := ranch.get("player") as Node3D
	player.process_mode = Node.PROCESS_MODE_INHERIT
	if id == "palace":
		ranch.get("_game_state").story.set_flag("palace_open")
		ranch.call("_move_into_palace")
	else:
		preload("res://scenes/test/flicker_look.gd").go(ranch, id)
		# (Only the beach moves her itself. The run of 2026-12-25 called "cloud" was the beach a second time.)
		if DOORS.has(id):
			var at: Vector3 = (ranch.call(id) as Node).callv("at", DOORS[id])
			ranch.call("_place_player", at, 0.0)
	await _settle(3.0)
	print("PLACE %s she stands at %s, turned %.2f" % [v, player.global_position, player.global_rotation.y])
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.visible = false
	for c in ranch.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	_origin = player.global_position
	var yaw: float = rig.call("yaw") if rig.has_method("yaw") else player.global_rotation.y
	var i := 0
	for q: Array in PLACES[v][1]:
		var row: Array = [q[0]]
		for k in range(1, q.size()):
			row.append(Vector2(_origin.x, _origin.z) + Vector2(q[k].x, -q[k].y).rotated(-yaw))
		await _go("%s_%s%d" % [v, q[0], i], "in", row)
		i += 1
	_origin = Vector3.INF


func _high(p: Vector2) -> float:
	if _origin != Vector3.INF:
		var space := cam.get_world_3d().direct_space_state
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, _origin.y + 2.2, p.y), Vector3(p.x, _origin.y - 12.0, p.y)))
		return (hit.position.y if not hit.is_empty() else _origin.y) + 1.7
	return float((ranch.get("rnl_world") as Object).call("surface_at", p.x, p.y)) + 1.7


## Where the lens is after `m` metres (or, for a turn, as many frames' share), or nothing when the path is over.
func _pose(path: Array, k: int) -> Array:
	var step := WALK / 60.0 * float(arg("step", "1.0"))
	match String(path[0]):
		"turn":
			var a := k * 0.8 * float(arg("step", "1.0"))
			return [] if a > 360.0 else [path[1], (path[1] as Vector2) + Vector2(0, -5).rotated(deg_to_rad(a))]
		"ring":
			var arm: Vector2 = path[1] - path[2]
			var a := k * step / arm.length()
			return [] if a > TAU * 0.5 else [(path[2] as Vector2) + arm.rotated(a), path[2]]
	var left := k * step
	var last := path.size() - (1 if path[0] == "walk" else 2)
	for i in range(1, last):
		var d: Vector2 = path[i + 1] - path[i]
		if left <= d.length():
			var at: Vector2 = path[i] + d.normalized() * left
			return [at, path[-1] if path[0] == "look" else at + d.normalized() * 5.0]
		left -= d.length()
	return []


var _light_was := ""
func _light(run: String, frame: int) -> void:
	var said := "film=%s" % Cinematic.is_playing()
	for l: DirectionalLight3D in root.find_children("*", "DirectionalLight3D", true, false):
		if l.is_visible_in_tree() and l.name == &"Sun":
			said += " | %s shadow=%s reach=%.0f mode=%d dark=%.1f high=%.0f turned=%.0f energy=%.1f" % [l.name, l.shadow_enabled, l.directional_shadow_max_distance, l.directional_shadow_mode, l.shadow_opacity, snappedf(-l.rotation_degrees.x, 5.0), snappedf(l.rotation_degrees.y, 10.0), l.light_energy]
	if said != _light_was:
		print("LIGHT %s frame=%d %s" % [run, frame, said])
		_light_was = said


func _go(v: String, time: String, path: Array) -> void:
	for how: String in arg("how", "walk,hold").split(","):
		await _film_it(v, time, path, how)


var _broken := 0
func _film_it(v: String, time: String, path: Array, how: String) -> void:
	var y := INF
	var name_ := "%s_%s_%s" % [v, time, how]
	var eyes: Array[Transform3D] = []
	var size := Vector2i.ZERO
	var file := out.path_join(name_ + ".l8")
	var book := FileAccess.open(file, FileAccess.WRITE)
	var player := ranch.get("player") as Node3D
	var dir := Vector3.INF
	var t0 := Time.get_ticks_msec()
	var n := 0
	while true:
		# hold: a stop every 24 frames of the walk, five frames there, the world and the lens at next to no speed.
		var at := _pose(path, n if how == "walk" else n * 24)
		if at.is_empty() or n >= int(arg("frames", "100000")):
			break
		var want := _high(at[0])
		y = want if y == INF else lerpf(y, want, 0.06 if how == "walk" else 0.6)
		var eye := Vector3(at[0].x, y, at[0].y)
		var to := Vector3(at[1].x, y - _down, at[1].y) - eye
		dir = to.normalized() if dir == Vector3.INF else dir.slerp(to.normalized(), 0.05 if path[0] == "walk" and how == "walk" else 1.0)
		cam.global_transform = Transform3D(Basis.looking_at(dir), eye)
		if not cam.current:
			cam.make_current()
		if _origin == Vector3.INF:
			player.global_position = Vector3(eye.x, y - 1.6, eye.z)
		if n == 0:
			if arg("films") == "":
				await _settle(0.5)
				while Cinematic.is_playing():
					Cinematic.shared(self).skip()
					await process_frame
			# (A film shows her again when it is over.)
			player.visible = false
			for i in 30:
				await process_frame
				if not cam.current:
					cam.make_current()
		if how == "hold":
			for i in 10:
				await process_frame
			Engine.time_scale = 0.01
			await process_frame
		for i in (1 if how == "walk" else 5):
			if how == "hold":
				cam.global_transform = Transform3D(Basis.looking_at(dir).rotated(Vector3.UP, deg_to_rad(0.005) * i), eye + dir * 0.002 * i + Vector3.UP * 0.0005 * i)
			await RenderingServer.frame_post_draw
			_light(name_, eyes.size())
			var img := root.get_texture().get_image()
			var s := img.duplicate() as Image
			s.convert(Image.FORMAT_RGB8)
			for k in 2:
				s.shrink_x2()
			s.convert(Image.FORMAT_L8)
			size = s.get_size()
			book.store_buffer(s.get_data())
			img.save_jpg(out.path_join("%s_%05d.jpg" % [name_, eyes.size()]), 0.92)
			eyes.append(cam.global_transform)
		Engine.time_scale = 1.0
		n += 1
	book.close()
	# A run that could not write its pictures (a full disk, 2026-12-25) said nothing blinked: it says so now.
	var whole := eyes.size() * size.x * size.y
	var on_disk := FileAccess.open(file, FileAccess.READ)
	if eyes.is_empty() or on_disk == null or on_disk.get_length() != whole:
		_broken += 1
		print("MOTION %s BROKEN: %d of %d bytes written, nothing measured" % [name_, on_disk.get_length() if on_disk != null else -1, whole])
		return
	on_disk.close()
	var got: Array = []
	OS.execute("nice", ["-n", "5", "python3", ProjectSettings.globalize_path("res://").path_join("../tools/flicker_find.py"), file, str(size.x), str(size.y), how, arg("most", "14")], got, true)
	var lines := String(got[0]).split("\n", false)
	print("MOTION %s frames=%d in %d s %s" % [name_, eyes.size(), (Time.get_ticks_msec() - t0) / 1000, lines[0] if not lines.is_empty() else "nothing"])
	for k in range(1, lines.size()):
		var q := lines[k].split(" ")
		if q.size() < 7:
			print("FIND_BAD ", lines[k])
			continue
		var i := int(q[1])
		var px := Vector2(int(q[2]) * B + B / 2, int(q[3]) * B + B / 2)
		var pics: Array = []
		for j in range(i - 1, i + 2):
			pics.append(Image.load_from_file(out.path_join("%s_%05d.jpg" % [name_, clampi(j, 0, eyes.size() - 1)])))
		_keep(pics, px, out.path_join("%s_%02d.png" % [name_, k]))
		print("HIT %s_%02d %s by=%s cells=%s times=%s frame=%d px=%d,%d eye=%s %s" % [name_, k, q[0], q[4], q[5], q[6], i, px.x, px.y, eyes[i].origin.snappedf(0.1), " | ".join(_who_at(eyes[i], px))])
	if arg("film") == "":
		for i in eyes.size():
			DirAccess.remove_absolute(out.path_join("%s_%05d.jpg" % [name_, i]))
		DirAccess.remove_absolute(file)
		FileAccess.open(out.path_join("done.l8"), FileAccess.WRITE).store_8(1)


## Three frames of the place side by side, enlarged.
func _keep(pics: Array, px: Vector2, file: String) -> void:
	var r := 48
	var sheet := Image.create_empty(r * 2 * 3 + 8, r * 2, false, Image.FORMAT_RGB8)
	for i in pics.size():
		var img := (pics[i] as Image).duplicate() as Image
		img.convert(Image.FORMAT_RGB8)
		var from := (Vector2i(px) - Vector2i(r, r)).clamp(Vector2i.ZERO, img.get_size() - Vector2i(r * 2, r * 2))
		sheet.blit_rect(img, Rect2i(from, Vector2i(r * 2, r * 2)), Vector2i(i * (r * 2 + 4), 0))
	sheet.resize(sheet.get_width() * 3, sheet.get_height() * 3, Image.INTERPOLATE_NEAREST)
	sheet.save_png(file)


## The first three surfaces on the line through that pixel.
func _who_at(eye: Transform3D, px: Vector2) -> Array[String]:
	cam.global_transform = eye
	var from := cam.project_ray_origin(px)
	var dir := cam.project_ray_normal(px)
	var got := []
	for id in RenderingServer.instances_cull_ray(from, from + dir * 1500.0, cam.get_world_3d().scenario):
		var g := instance_from_id(id) as GeometryInstance3D
		if g == null or not g.is_visible_in_tree():
			continue
		var mid := (g.global_transform * g.get_aabb()).get_center().distance_to(from)
		var mesh: Mesh = (g as MeshInstance3D).mesh if g is MeshInstance3D else null
		var many: Array[Transform3D] = [g.global_transform]
		if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
			var mm := (g as MultiMeshInstance3D).multimesh
			mesh = mm.mesh
			many.clear()
			for i in (mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count):
				many.append(g.global_transform * mm.get_instance_transform(i))
		if mesh == null:
			continue
		var skin := g is MeshInstance3D and (g as MeshInstance3D).skin != null
		if skin:
			got.append([mid, g, "skin", mid])
			continue
		if not _tris.has(mesh):
			_tris[mesh] = mesh.generate_triangle_mesh()
		var tm: TriangleMesh = _tris[mesh]
		if tm == null:
			continue
		var box := mesh.get_aabb().grow(0.01)
		for x in many:
			var inv := x.affine_inverse()
			var lf := inv * from
			var ld := (inv.basis * dir).normalized()
			if not box.has_point(lf) and box.intersects_ray(lf, ld) == null:
				continue
			var hit := tm.intersect_ray(lf, ld)
			if not hit.is_empty():
				got.append([(x * (hit.position as Vector3)).distance_to(from), g, _mat_name(g, mesh, int(hit.face_index)), mid])
	got.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var said: Array[String] = []
	for r: Array in got.slice(0, 4):
		var g: GeometryInstance3D = r[1]
		said.append("%.3f %s [%s] mid=%.1f end=%.0f" % [r[0], String(g.get_path()).trim_prefix("/root/").right(90), r[2], r[3], g.visibility_range_end])
	return said


func _mat_name(g: GeometryInstance3D, mesh: Mesh, face: int) -> String:
	var k := 0
	for i in mesh.get_surface_count():
		var f := 0
		if mesh is ArrayMesh:
			var x := (mesh as ArrayMesh).surface_get_array_index_len(i)
			f = (x if x > 0 else (mesh as ArrayMesh).surface_get_array_len(i)) / 3
		if face < k + f or i == mesh.get_surface_count() - 1:
			var m: Material = g.material_override
			if m == null and g is MeshInstance3D:
				m = (g as MeshInstance3D).get_surface_override_material(i)
			if m == null:
				m = mesh.surface_get_material(i)
			return "%d:%s" % [i, m.resource_name if m != null and m.resource_name != "" else str(m)]
		k += f
	return "?"
