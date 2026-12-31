extends SceneTree
## WHAT IS THAT DARK SLAB: rays from a point over the ground, through every mesh of the valley that is drawn; the first hit of each, its
## mesh, its place and how it faces.   -- --at=x,z --yaw=<deg, 0 north, 90 west> [--up=2.2]     SLAB_DONE
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var at := Vector2.ZERO
	var yaw := 90.0
	var up := 2.2
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			at = Vector2(float(a.substr(5).split(",")[0]), float(a.substr(5).split(",")[1]))
		elif a.begins_with("--yaw="):
			yaw = float(a.substr(6))
		elif a.begins_with("--up="):
			up = float(a.substr(5))
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var from: Vector3 = ranch.call("_ground_point", Vector3(at.x, 0, at.y)) + Vector3.UP * up
	print("SLAB from %s" % from)
	var tris: Array = []
	for m: MeshInstance3D in ranch.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree() or m.find_parent("Player") != null:
			continue
		var box := m.global_transform * m.get_aabb()
		if box.size.length() < 6.0 or box.grow(70.0).has_point(from) == false:
			continue
		var tm := m.mesh.generate_triangle_mesh()
		if tm != null:
			tris.append([m, tm, m.global_transform.affine_inverse()])
	print("SLAB %d meshes" % tris.size())
	for row in 7:
		for col in 25:
			var y := deg_to_rad(yaw + 48.0 - col * 4.0)
			var p := deg_to_rad(16.0 - row * 3.5)
			var d := Vector3(-sin(y) * cos(p), sin(p), -cos(y) * cos(p))
			var best := INF
			var hit := {}
			var who: MeshInstance3D
			for t: Array in tris:
				var inv: Transform3D = t[2]
				var r: Dictionary = (t[1] as TriangleMesh).intersect_ray(inv * from, (inv.basis * d).normalized())
				if r.is_empty():
					continue
				var w := (t[0] as Node3D).global_transform * (r.position as Vector3)
				if w.distance_to(from) < best:
					best = w.distance_to(from)
					hit = {"w": w, "n": ((t[0] as Node3D).global_basis.inverse().transposed() * (r.normal as Vector3)).normalized()}
					who = t[0]
			if who != null and best < 70.0:
				print("SLAB row %d col %d  %.0f m  at (%.1f, %.1f, %.1f)  up %.2f n (%.2f %.2f %.2f)  %s" % [row, col, best, hit.w.x, hit.w.y, hit.w.z, hit.n.y, hit.n.x, hit.n.y, hit.n.z, String(who.name)])
	print("SLAB_DONE")
	quit()
