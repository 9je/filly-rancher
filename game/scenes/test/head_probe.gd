extends SceneTree
## WHAT IS HER HEAD INSIDE? The solid shapes at head height at each place.  -- --at=x,z;x,z   HEAD_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	for i in 20:
		await physics_frame
	var rnl: Node = ranch.get("rnl_world")
	var space: PhysicsDirectSpaceState3D = (ranch as Node3D).get_world_3d().direct_space_state
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--at="):
			continue
		for t in a.substr(5).split(";"):
			var v := t.split_floats(",")
			var y := float(rnl.call("height_at", v[0], v[1]))
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = SphereShape3D.new()
			(q.shape as SphereShape3D).radius = 0.45
			q.transform = Transform3D(Basis(), Vector3(v[0], y + 1.5, v[1]))
			q.collision_mask = 0xffff
			for h: Dictionary in space.intersect_shape(q, 12):
				var c := h.collider as CollisionObject3D
				var who := c.shape_owner_get_owner(c.shape_find_owner(int(h.shape))) as Node3D
				var s: Shape3D = who.shape if who is CollisionShape3D else null
				var size := s.get_debug_mesh().get_aabb().size if s != null else Vector3.ZERO
				print("HEAD %s : %s / %s %s at %s size %s groups %s" % [t, ranch.get_path_to(c), who.name, s.get_class() if s != null else "", who.global_position.snapped(Vector3.ONE * 0.1), size.snapped(Vector3.ONE * 0.1), c.get_groups()])
			for mi: MeshInstance3D in rnl.find_children("*", "MeshInstance3D", true, false):
				var bb := mi.global_transform * mi.get_aabb()
				if bb.size.length() < 30.0 and bb.grow(0.2).has_point(Vector3(v[0], y + 1.5, v[1])):
					print("  MESH %s %s %s" % [ranch.get_path_to(mi), mi.mesh.resource_path.get_file(), bb.size.snapped(Vector3.ONE * 0.1)])
	print("HEAD_DONE")
	quit()
