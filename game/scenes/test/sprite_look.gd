extends SceneTree
## Pictures of the parasprite, near and in a crowd: -- --frames=<dir>. SPRITE_LOOK_DONE.
const P := preload("res://world/parasprites.gd")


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
	env.environment.background_color = Color("9fce6a")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("cfd6f5")
	env.environment.ambient_light_energy = 0.75
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	w.add_child(sun)
	for i in 6:
		var s := P.one(i)
		s.position = Vector3((i % 3 - 1) * 0.55, 0.28 - 0.5 * float(i / 3), 0)
		s.rotation.y = [0.0, 0.5, -0.5, 0.25, 1.2, 2.6][i]
		w.add_child(s)
	var cam := Camera3D.new()
	cam.fov = 40.0
	w.add_child(cam)
	cam.position = Vector3(0, 0.05, 1.75)
	cam.current = true
	for f in 40:
		await process_frame
	root.get_texture().get_image().save_jpg(dir.path_join("f_0000.jpg"), 0.95)
	cam.position = Vector3(0, 0.0, 9.0)
	cam.look_at(Vector3.ZERO)
	for f in 10:
		await process_frame
	root.get_texture().get_image().save_jpg(dir.path_join("f_0001.jpg"), 0.95)
	print("SPRITE_LOOK_DONE tris ", P.one_mesh().surface_get_array_len(0) / 3)
	quit()
