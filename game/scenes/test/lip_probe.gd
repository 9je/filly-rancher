extends SceneTree
## LOW LIPS THAT STOP HER DEAD (playtest 2026-12-21 N45, "random circle behind a house fucking up
## momentum"): slides her own capsule 0.8 m along the ground from a grid of open spots, eight ways,
## and reports where something stops it at hoof height that is clear 0.4 m up. Clusters by 3 m.
##   LIP (<x>,<z>) n=<stops> h=<lip height> <collider>/<shape>     LIPS_DONE <clusters>
## Args: --rect=x0,z0,x1,z1 --grid=1.0
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var rect := [-120.0, -125.0, 130.0, 103.0]
	var grid := 1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rect="):
			rect = Array(a.substr(7).split(",")).map(func(v: String) -> float: return float(v))
		elif a.begins_with("--grid="):
			grid = float(a.substr(7))
	preload("res://world/boot_intent.gd").driven = true
	change_scene_to_file("res://world/ranch.tscn")
	var r: Node = null
	for i in 3000:
		await process_frame
		r = current_scene
		if r != null and bool(r.get("boot_done")):
			break
	for i in 20:
		await physics_frame
	var player := r.get("player") as CharacterBody3D
	var sp := player.get_world_3d().direct_space_state
	var mask := player.collision_mask & 3
	var cap := CapsuleShape3D.new()
	for cs: CollisionShape3D in player.find_children("*", "CollisionShape3D", false, false):
		if cs.shape is CapsuleShape3D:
			cap = (cs.shape as CapsuleShape3D).duplicate()
	var lift := cap.height * 0.5
	print("LIP capsule r %.2f h %.2f" % [cap.radius, cap.height])
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = mask
	q.margin = 0.0
	var found := {}
	var x := float(rect[0])
	while x < float(rect[2]):
		var z := float(rect[1])
		while z < float(rect[3]):
			var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 60, z), Vector3(x, -10, z), 3))
			if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.95:
				var y := (hit["position"] as Vector3).y
				q.motion = Vector3.ZERO
				q.transform = Transform3D(Basis(), Vector3(x, y + lift + 0.04, z))
				if sp.intersect_shape(q, 1).is_empty():
					for k in 8:
						var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 8.0)
						q.transform = Transform3D(Basis(), Vector3(x, y + lift + 0.04, z))
						q.motion = d * 0.8
						var low := sp.cast_motion(q)
						if low[0] > 0.97:
							continue
						q.transform = Transform3D(Basis(), Vector3(x, y + lift + 0.44, z))
						if sp.cast_motion(q)[0] < 0.97:
							continue
						# What it was, and whether it is a wall-like face or just the ground rising.
						q.motion = Vector3.ZERO
						q.transform = Transform3D(Basis(), Vector3(x, y + lift + 0.04, z) + d * 0.8 * minf(low[1] + 0.02, 1.0))
						var rest := sp.get_rest_info(q)
						if rest.is_empty() or (rest["normal"] as Vector3).y > 0.75:
							continue
						var p: Vector3 = rest["point"]
						var col := instance_from_id(int(rest["collider_id"])) as Node
						var key := Vector2i(roundi(p.x / 3.0), roundi(p.z / 3.0))
						if not found.has(key):
							found[key] = [0, 0.0, p, String(r.get_path_to(col)).right(60), int(rest["shape"])]
						found[key][0] += 1
						found[key][1] = maxf(found[key][1], p.y - y)
			z += grid
		x += grid
	var rows := found.values()
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for f: Array in rows.slice(0, 60):
		print("LIP (%.1f,%.1f) n=%d h=%.2f %s/%d" % [f[2].x, f[2].z, f[0], f[1], f[3], f[4]])
	print("LIPS_DONE %d" % rows.size())
	quit(0)
