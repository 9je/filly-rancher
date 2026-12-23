extends SceneTree
## Where in the valley there is room: OGR (x, z) free <metres to the nearest solid thing>, best first, no two near each other.
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node3D = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	(ranch.get("player") as Node3D).global_position = Vector3(0, 60, 0)
	await physics_frame
	await physics_frame
	var space := ranch.get_world_3d().direct_space_state
	var ball := CylinderShape3D.new()
	ball.height = 1.6
	var got: Array = []
	for x in range(-125, 60, 3):
		for z in range(-60, 75, 3):
			var at: Vector3 = ranch.call("_ground_point", Vector3(x, 3.0, z))
			var best := 0.0
			for r: float in [4.0, 6.0, 8.0, 10.0, 12.0, 15.0]:
				ball.radius = r
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = ball
				q.transform.origin = at + Vector3(0, 1.5, 0)
				if not space.intersect_shape(q, 1).is_empty():
					break
				best = r
			if best >= 6.0:
				got.append([best, x, z, at.y])
	got.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var kept: Array = []
	for g: Array in got:
		if kept.all(func(k: Array) -> bool: return Vector2(k[1] - g[1], k[2] - g[2]).length() > 9.0):
			kept.append(g)
			print("OGR (%d, %d) free %d y %.1f" % [g[1], g[2], g[0], g[3]])
	print("OGR_DONE")
	quit()
