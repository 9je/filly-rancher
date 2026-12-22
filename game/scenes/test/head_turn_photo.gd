extends SceneTree
## Four of one pony side by side: as she is, with her head turned down, up, and round
## (encounters/head_turn.gd), to see that her eyes and mane go with it.
##   gpu_run.sh photo "<out>" -s res://scenes/test/head_turn_photo.gd -- --out=<abs png dir> --pony=applejack

var out := ""
var id := &"applejack"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--pony="):
			id = StringName(a.substr(7))
	_run.call_deferred()


func _run() -> void:
	root.get_window().size = Vector2i(1280, 720)
	var w := Node3D.new()
	root.add_child(w)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 200, 0)
	w.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.5, 0.7, 0.5)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	w.add_child(env)
	for i in 4:
		var a := StageActor.spawn(w, id, Vector3((i - 1.5) * 1.3, 0, 0))
		a.acting.blinks = false
		if i > 0:
			var h: SkeletonModifier3D = (load("res://encounters/head_turn.gd") as GDScript).call("attach", a.body)
			h.set("pitch", [0.0, 0.3, -0.3, 0.0][i])
			h.set("yaw", [0.0, 0.0, 0.0, 0.7][i])
	if OS.get_cmdline_user_args().has("--looks"):
		# The same, but for a face, a size, and a body with its far-off meshes (pony_lod.gd).
		var k := 0
		for a: StageActor in w.get_children().filter(func(n: Node) -> bool: return n is StageActor):
			(a.body.find_children("HeadTurn", "", true, false) as Array).map(func(n: Node) -> void: n.set("pitch", 0.0); n.set("yaw", 0.0))
			if k == 1:
				a.express(&"happy", 0.0)
			elif k == 2:
				a.scale = Vector3.ONE * 0.9
			elif k == 3:
				(load("res://actors/pony/pony_lod.gd") as GDScript).call("apply", a.body)
			k += 1
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.fov = 40.0
	cam.look_at_from_position(Vector3(0, 1.45, -4.6), Vector3(0, 1.2, 0))
	cam.make_current()
	for i in 40:
		await process_frame
	DirAccess.make_dir_recursive_absolute(out)
	root.get_viewport().get_texture().get_image().save_png(out.path_join("%s.png" % id))
	print("PHOTO_DONE")
	quit()
