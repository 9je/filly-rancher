extends SceneTree
## EVERY TREE STANDS ON WHAT IS DRAWN UNDER IT (playtest 2026-12-24 P133, "weird cliffs"). The ridges' trees are planted in
## clumps up to 3 m across at one height, so on a slope the outer ones hung in the open sky, up to 9 m (2026-12-31).
## Each trunk asks the hill below it, the drawn one:
##   -s res://scenes/test/ledge_probe.gd -- [--fix]     LEDGE ...  LEDGE_DONE
## --fix writes the heights into world/data/valley_seats.json: ridge trees set down (or left out where there is nothing under
## them), and a map tree on a bank steeper than STEEP, which reads as hanging on a wall of green, left out.
const STEEP := 38.0
const DRAWN := 1 << 19
const L := preload("res://world/collision_layers.gd")
var space: PhysicsDirectSpaceState3D


func _initialize() -> void:
	_run.call_deferred()


## The ground under (x, z) from `top` down, or NAN.
func _ground(at: Vector3, top: float, deep: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * top, at - Vector3.UP * deep, DRAWN | L.TERRAIN)
	q.hit_back_faces = false
	var hit := space.intersect_ray(q)
	return (hit.position as Vector3).y if not hit.is_empty() else NAN


func _slope(f: Vector3, y: float) -> float:
	var fall := 0.0
	for d: Vector3 in [Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0), Vector3(0, 0, 1.2), Vector3(0, 0, -1.2)]:
		var g := _ground(Vector3(f.x, y, f.z) + d, 5.0, 9.0)
		if not is_nan(g):
			fall = maxf(fall, absf(g - y) / 1.2)
	return rad_to_deg(atan(fall))


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	var fix := "--fix" in OS.get_cmdline_user_args()
	var frame := root.find_children("*", "ValleyFrame", true, false)[0] as Node3D
	var rim := frame.get_node(^"Rim") as Node3D
	var body := StaticBody3D.new()
	body.collision_layer = DRAWN
	root.add_child(body)
	for mi: MeshInstance3D in rim.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var cs := CollisionShape3D.new()
		var solid := ConcavePolygonShape3D.new()
		solid.backface_collision = true
		var faces := mi.mesh.get_faces()
		for i in faces.size():
			faces[i] = mi.global_transform * faces[i]
		solid.set_faces(faces)
		cs.shape = solid
		body.add_child(cs)
	for i in 6:
		await physics_frame
	space = root.get_world_3d().direct_space_state
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RnlWorld.SEATS))
	# The ridges.
	var tally := {"stand": 0, "hang": 0, "sunk": 0, "nothing under": 0, "left out": 0}
	var worst := 0.0
	var trees: Dictionary = frame.get("ridge_trees")
	for key: String in trees:
		var buf: PackedFloat32Array = trees[key]
		var seats: Dictionary = file.ridge.get(key, {})
		for i in buf.size() / 16:
			var add: Variant = seats.get(str(i), 0.0)
			if add == null:
				tally["left out"] += 1
				continue
			var f := frame.global_transform * Vector3(buf[i * 16 + 3], buf[i * 16 + 7], buf[i * 16 + 11])
			var y := _ground(f, 1.5, 60.0)
			if is_nan(y):
				# (In the hill, or past its edge.)
				y = _ground(f, 30.0, 0.0)
				tally["nothing under" if is_nan(y) else "sunk"] += 1
				if is_nan(y):
					seats[str(i)] = null
				continue
			var gap := f.y - y
			if gap < 0.15:
				tally.stand += 1
				continue
			tally.hang += 1
			worst = maxf(worst, gap)
			seats[str(i)] = snappedf(float(add) - gap - 0.3, 0.01)
		if not seats.is_empty():
			file.ridge[key] = seats
	print("LEDGE ridge %s, the worst hung %.1f m" % [tally, worst])
	# The map's own.
	var world := root.find_children("*", "RnlWorld", true, false)[0] as RnlWorld
	var steep := 0
	for f: Vector3 in world.tree_spots:
		var y := _ground(f, 5.0, 9.0)
		if is_nan(y) or f.y < 5.6 or f.x > -95.0 and f.x < -50.0 and f.z > 90.0 or absf(f.y - y) > 3.0 or _slope(f, y) < STEEP:  # (the orchard's hill is a hill: rows of apple trees look right on it)
			continue
		steep += 1
		file["walls"] = (file.get("walls", []) as Array) + [[snappedf(f.x, 0.01), snappedf(f.z, 0.01)]]
		print("LEDGE on a wall of %.0f degrees at %s" % [_slope(f, y), f])
	print("LEDGE map trees on a wall: %d of %d" % [steep, world.tree_spots.size()])
	if fix:
		FileAccess.open(RnlWorld.SEATS, FileAccess.WRITE).store_string(JSON.stringify(file))
	print("LEDGE_DONE")
	quit()
