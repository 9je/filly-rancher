extends SceneTree
## Pictures of the two Ursas by night, to lay beside the show's: -- --frames=<dir>. URSA_LOOK_DONE.
const Bear := preload("res://world/ursa_bear.gd")


func _initialize() -> void:
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			dir = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(dir)
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("3b2f63")
	w.add_child(env)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.current = true
	var minor := Bear.make(80.0)
	w.add_child(minor)
	var major := Bear.make(110.0, true)
	w.add_child(major)
	major.visible = false
	var i := 0
	# who, pose, jaw, lids, from, look, fov
	for s: Array in [[minor, &"stand", 0.0, 0.0, Vector3(4, 7.5, 21), Vector3(0, 6.2, 2), 42.0], [minor, &"stand", 0.0, 0.0, Vector3(24, 8, 1), Vector3(0, 5.6, 0), 42.0],
			[minor, &"stand", 1.0, 0.0, Vector3(3.5, 8.4, 16), Vector3(0, 7.8, 6), 34.0], [minor, &"rear", 1.0, 0.0, Vector3(5, 6, 26), Vector3(0, 9.5, 0), 46.0],
			[minor, &"sit", 0.0, 0.6, Vector3(9, 8, 18), Vector3(0, 6.5, 0), 46.0], [major, &"stand", 0.0, 0.15, Vector3(11, 8.5, 19), Vector3(0, 6.2, 1), 44.0]]:
		minor.visible = s[0] == minor
		major.visible = s[0] == major
		var b: Node3D = s[0]
		b.set("jaw", s[2])
		b.set("lids", s[3])
		b.call("stand_at", Vector3.ZERO, 0.0, s[1])
		cam.fov = s[6]
		cam.look_at_from_position(s[4], s[5])
		for f in 30:
			b.call("act", 1.0 / 30.0)
			await process_frame
		root.get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % i), 0.92)
		i += 1
	print("URSA_LOOK_DONE")
	quit()
