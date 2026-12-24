extends SceneTree
## ANGEL BUNNY, all round: front, three quarters, side, his face.   -- --out=<abs>   ANGEL_DONE
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var w := Node3D.new()
	root.add_child(w)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.7, 0.42)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.75, 0.75, 0.85)
	we.environment.ambient_light_energy = 0.4
	w.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, PI + 0.6, 0)
	sun.light_energy = 0.8
	w.add_child(sun)
	var angel: Node3D = (load("res://encounters/visits/fluttershy_bunnies.gd") as GDScript).call("_angel")
	w.add_child(angel)
	var cam := Camera3D.new()
	cam.fov = 28.0
	w.add_child(cam)
	cam.make_current()
	for s: Array in [["front", 180.0, 1.5, 0.3], ["three", 145.0, 1.5, 0.3], ["side", 90.0, 1.5, 0.3], ["face", 165.0, 0.75, 0.42]]:
		var a := deg_to_rad(float(s[1]))
		cam.position = Vector3(sin(a) * s[2], s[3] + 0.1, cos(a) * s[2])
		cam.look_at(Vector3(0, s[3], 0))
		for i in 6:
			await process_frame
		root.get_texture().get_image().save_png(out.path_join("%s.png" % s[0]))
	print("ANGEL_DONE")
	quit(0)
