extends SceneTree
## WHAT STANDS ON THE TRACK: every drawn triangle inside the room the train needs, in the valley and in the town.
##   through scratchpad/gpu_run.sh (headless keeps no places for repeated props): -s res://scenes/test/track_sweep.gd        ON lines, TRACK_DONE <count>
const Boot := preload("res://scenes/test/ps_boot.gd")
const WIDE := 2.0
const LOW := 0.6
const HIGH := 5.0
var bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node3D = await Boot.boot(self)
	Cinematic.shared(self).skip()
	ranch.call("get_story").call("set_flag", "apple_ticket")
	var a: Node3D = ranch.call("appleloosa")
	if a == null:
		print("TRACK no appleloosa")
		quit(1)
		return
	if a.get("_halt") == null:
		a.call("_stand_halt")
	ranch.call("_place_player", Vector3(-80, 4, -36), 0.0)
	await create_timer(1.5).timeout
	a.call("build_all")
	await create_timer(0.5).timeout
	var k: Dictionary = (a.get_script() as GDScript).get_script_constant_map()
	var tr: Node3D = a.get("train")
	print("PARKED %s PORTAL %s RAIL_Y %s train %s" % [k["PARKED"], k["PORTAL_X"], k["RAIL_Y"], tr.global_position])
	var tb := AABB()
	for m: MeshInstance3D in tr.find_children("*", "MeshInstance3D", true, false):
		var b := tr.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
		tb = b if tb.size == Vector3.ZERO else tb.merge(b)
	print("TRAIN %s to %s" % [tb.position, tb.end])
	_sweep(ranch, tr, minf(k["PARKED"], k["PORTAL_X"]) - 1.0, maxf(k["PARKED"], k["PORTAL_X"]) + 24.0, float(k["RAIL_Y"]), float(k["RAIL_Z"]), "valley", float(k["PORTAL_X"]))
	a.call("be_inside", true)
	a.call("on_line", false)
	await create_timer(0.5).timeout
	var o: Vector3 = k["O"]
	_sweep(ranch, tr, o.x - 74.0, o.x + 60.0, o.y, o.z + float(k["SIDE_Z"]), "town", -INF)
	# The desert that goes by, over a whole ring of it: the train's rails, then the handcar's.
	a.call("on_line", true)
	var ln: Node3D = a.get("line")
	ln.call("in_open")
	await create_timer(0.3).timeout
	var lo: Vector3 = ln.global_position
	_sweep(ln, tr, lo.x - 300.0, lo.x + 400.0, lo.y, lo.z, "line", -INF)
	_sweep(ln, tr, lo.x - 300.0, lo.x + 400.0, lo.y, lo.z + 5.0, "second", -INF)
	print("TRACK_DONE %d" % bad)
	quit()


func _sweep(world: Node, train: Node3D, x0: float, x1: float, y: float, z: float, what: String, _portal: float) -> void:
	var room := AABB(Vector3(x0, y + LOW, z - WIDE), Vector3(x1 - x0, HIGH - LOW, WIDE * 2.0))
	for n: Node in world.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if train.is_ancestor_of(g) or not g.is_visible_in_tree() or g is GPUParticles3D or g is Label3D:
			continue
		if g is MultiMeshInstance3D:
			var mm := (g as MultiMeshInstance3D).multimesh
			if mm == null or mm.mesh == null or mm.transform_format != MultiMesh.TRANSFORM_3D:
				continue
			var box := mm.mesh.get_aabb()
			for i in (mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count):
				var xf := g.global_transform * mm.get_instance_transform(i)
				if (xf * box).intersects(room):
					_look(mm.mesh, xf, room, "%s #%d" % [world.get_path_to(g), i], what)
		elif g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
			var m := (g as MeshInstance3D).mesh
			if (g.global_transform * m.get_aabb()).intersects(room):
				_look(m, g.global_transform, room, String(world.get_path_to(g)), what)


func _look(m: Mesh, xf: Transform3D, room: AABB, name_: String, what: String) -> void:
	var f := m.get_faces()
	var hit := AABB()
	var n := 0
	for i in range(0, f.size(), 3):
		var t := AABB(xf * f[i], Vector3.ZERO).expand(xf * f[i + 1]).expand(xf * f[i + 2])
		if t.intersects(room):
			var poly := PackedVector3Array([xf * f[i], xf * f[i + 1], xf * f[i + 2]])
			for pl: Plane in [Plane(Vector3.RIGHT, room.end.x), Plane(Vector3.LEFT, -room.position.x), Plane(Vector3.UP, room.end.y), Plane(Vector3.DOWN, -room.position.y), Plane(Vector3.BACK, room.end.z), Plane(Vector3.FORWARD, -room.position.z)]:
				if poly.size() >= 3:
					poly = Geometry3D.clip_polygon(poly, pl)
			if poly.size() < 3:
				continue
			var c := AABB(poly[0], Vector3.ZERO)
			for q in poly:
				c = c.expand(q)
			hit = c if n == 0 else hit.merge(c)
			n += 1
	if n > 0:
		bad += 1
		if m.get_surface_count() > 0:
			print("   made of ", m.resource_path, " ", m.surface_get_material(0).resource_path if m.surface_get_material(0) != null else "", " box ", (xf * m.get_aabb()))
		print("ON %s %s  %d tris, x %.1f to %.1f, y +%.1f to +%.1f, z %.1f to %.1f" % [what, name_, n, hit.position.x, hit.end.x, hit.position.y - room.position.y + LOW, hit.end.y - room.position.y + LOW, hit.position.z - room.get_center().z, hit.end.z - room.get_center().z])
