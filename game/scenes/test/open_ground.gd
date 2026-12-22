extends SceneTree
## OPEN, LEVEL GROUND IN THE VALLEY, buildings, plots and all (the whole ranch is booted): every spot with `r` metres clear of props, water and slopes.
##   -- --r=9     OPEN x z clear drop ...   OPEN_DONE
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var r := 9
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--r="):
			r = int(a.substr(4))
	var ranch: Node3D = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	var w: Node3D = ranch.get("rnl_world")
	var ends: Array[Node3D] = []
	for path: String in ["Plots", "PenPlots", "Buildings"]:
		for c in ranch.get_node(path).get_children():
			ends.append(c)
			print("OPEN_AT %s %.0f %.0f" % [c.name, (c as Node3D).global_position.x, (c as Node3D).global_position.z])
	for z in ranch.get_node(^"Zones").get_children():
		print("OPEN_AT zone %s %.0f %.0f" % [z.name, (z as Node3D).global_position.x, (z as Node3D).global_position.z])
	var space := w.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.3
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 0xFFFFFFFE
	var free := {}
	var high := {}
	for z in range(-70, 75):
		for x in range(-100, 100):
			var y := float(w.call("height_at", x, z))
			high[Vector2i(x, z)] = y
			q.transform = Transform3D(Basis(), Vector3(x, y + 1.0, z))
			free[Vector2i(x, z)] = space.intersect_shape(q, 1).is_empty() and not Wade.wet_at(x, z)
	for z in range(-60, 65, 3):
		for x in range(-90, 90, 3):
			var ok := true
			var lo := INF
			var hi := -INF
			for dz in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if dx * dx + dz * dz > r * r:
						continue
					var c := Vector2i(x + dx, z + dz)
					if not free.get(c, false):
						ok = false
						break
					lo = minf(lo, high[c])
					hi = maxf(hi, high[c])
				if not ok:
					break
			if ok and hi - lo < 1.0:
				print("OPEN %d %d drop %.2f" % [x, z, hi - lo])
	print("OPEN_DONE")
	quit()
