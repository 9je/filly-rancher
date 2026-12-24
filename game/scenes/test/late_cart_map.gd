extends SceneTree
## Ways out for the late cart: walkable routes from its rut, how clear each is for a cart, and the ground from
## above.   -- --out=<abs dir>   LATEMAP_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const FROM := Vector2(-61.5, -50)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	var player: Node3D = ranch.get("player")
	player.global_position = Vector3(-55, 4, -60)
	var Nav: GDScript = load("res://world/pony_nav.gd")
	await Boot.frames(self, 200)
	var w: Object = ranch.get("rnl_world")
	var space := ranch.get_world_3d().direct_space_state
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 1.0, 2.6)
	for to: Vector2 in [Vector2(-38, -69), Vector2(-20, -66), Vector2(-10, -75), Vector2(-34, -58), Vector2(-25, -48), Vector2(-45, -85), Vector2(-30, -95), Vector2(-85, -75)]:
		var r: PackedVector3Array = Nav.call("route", Vector3(FROM.x, w.call("height_at", FROM.x, FROM.y), FROM.y), Vector3(to.x, w.call("height_at", to.x, to.y), to.y))
		var s := ""
		var bad := 0
		for i in r.size():
			s += "(%.1f,%.1f,y%.1f) " % [r[i].x, r[i].z, r[i].y]
			if i == 0:
				continue
			var d := r[i].distance_to(r[i - 1])
			for k in int(d) + 1:
				var p := r[i - 1].move_toward(r[i], float(k))
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = box
				var way := (r[i] - r[i - 1]) * Vector3(1, 0, 1)
				if way.length() < 0.1:
					continue
				q.transform = Transform3D(Basis.looking_at(way.normalized(), Vector3.UP), p + Vector3(0, 1.1, 0))
				q.collision_mask = load("res://world/collision_layers.gd").PROPS
				if not space.intersect_shape(q, 1).is_empty():
					bad += 1
		print("LATEMAP to %s blocked %d: %s" % [to, bad, s])
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 54.0
	cam.far = 300.0
	cam.global_position = Vector3(-36, 110, -66)
	cam.look_at(Vector3(-36, 0, -66), Vector3.FORWARD)
	cam.make_current()
	await Boot.frames(self, 20)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join("map.jpg"), 0.92)
	print("LATEMAP_DONE")
	quit()
