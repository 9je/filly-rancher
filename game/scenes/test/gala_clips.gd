extends SceneTree
## Every clip a gala guest has, five moments of each.   -- --out=<abs>   GAC_DONE
const Folk := preload("res://world/gala_folk.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	root.get_window().size = Vector2i(1280, 720)
	var w := Node3D.new()
	root.add_child(w)
	current_scene = w
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 38, 0)
	sun.light_energy = 0.6
	w.add_child(sun)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.position = Vector3(-7.5, 1.4, 0)
	cam.look_at(Vector3(0, 1.0, 0))
	cam.fov = 60
	cam.current = true
	var who: Array[Node3D] = []
	for i in 5:
		var n := Node3D.new()
		w.add_child(n)
		n.position = Vector3(0, 0, (i - 2) * 2.4)
		Folk.make("guest0", n)
		who.append(n)
	var k := 0
	for clip in ["cower", "graze", "hop", "laugh", "look", "nod", "rear", "sad", "shake", "sit", "startle", "talk", "trot", "walk"]:
		for i in 5:
			var a := who[i].get_child(0).get_node(^"AnimationPlayer") as AnimationPlayer
			a.play(clip)
			a.seek(a.current_animation_length * (i + 0.5) / 5.0, true)
			a.speed_scale = 0.0
			if i == 0:
				print("GAC ", k, " ", clip, " ", a.current_animation_length)
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(640, 360)
		img.save_jpg(out.path_join("m_%03d.jpg" % k), 0.92)
		k += 1
	print("GAC_DONE")
	quit()
