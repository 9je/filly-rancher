extends SceneTree
## WHAT A WALKER BUMPS INTO, FROM ABOVE: '#' prop, '~' water, '^' steep ground, '.' free, 1 m cells.
##   -- x0,z0,x1,z1     BLOCK_DONE
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var w: Node3D = (load("res://world/rnl_world.gd") as Script).new()
	root.add_child(w)
	w.call("build")
	for i in 4:
		await physics_frame
	var space := w.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.3
	for a in OS.get_cmdline_user_args():
		var b := a.trim_suffix(",who").split_floats(",")
		print("BLOCK x %d..%d down z" % [int(b[0]), int(b[2])])
		for z in range(int(b[1]), int(b[3]) + 1):
			var line := ""
			for x in range(int(b[0]), int(b[2]) + 1):
				var y := float(w.call("height_at", x, z))
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = cap
				q.transform = Transform3D(Basis(), Vector3(x, y + 1.0, z))
				q.collision_mask = 0xFFFFFFFE
				var steep := maxf(absf(float(w.call("height_at", x + 1, z)) - y), absf(float(w.call("height_at", x, z + 1)) - y)) > 0.9
				if a.ends_with(",who"):
					for h: Dictionary in space.intersect_shape(q, 4):
						print("BLOCK who %d,%d %s shape %d" % [x, z, (h.collider as Node).name, h.shape])
				line += "#" if not space.intersect_shape(q, 1).is_empty() else ("~" if Wade.wet_at(x, z) else ("^" if steep else "."))
			print("BLOCK %4d %s" % [z, line])
	print("BLOCK_DONE")
	quit()
