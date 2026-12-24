extends SceneTree
## The low clips on a floor, side on: --out=/abs/dir [--ids=a,b]. low.png, LOWSHOT_DONE
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var out := ""
	var ids := ["fluttershy", "applejack", "pinkiepie", "octavia"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--ids="): ids = Array(a.substr(6).split(","))
	DirAccess.make_dir_recursive_absolute(out)
	root.get_window().size = Vector2i(1600, 1200)
	var world := Node3D.new()
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	world.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.6, 0.75, 0.9)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	world.add_child(env)
	var clips := ["idle", "cower", "sit", "lie", "sleep"]
	for r in ids.size():
		var floor_ := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(16, 0.02, 2.4)
		floor_.mesh = pm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.45, 0.65, 0.35)
		floor_.material_override = m
		floor_.position = Vector3(0, -2.6 * r - 0.01, 0)
		world.add_child(floor_)
		for i in clips.size():
			var a: Node3D = load("res://encounters/stage_actor.gd").call("spawn", world, StringName(ids[r]), Vector3(-5.2 + 2.6 * i, -2.6 * r, 0.3), 70.0)
			if a != null and a.get("anim") != null:
				a.call("clip", StringName(clips[i]), 0.0)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.6 * ids.size()
	world.add_child(cam)
	cam.position = Vector3(0, -1.3 * ids.size() + 2.2, 12)
	cam.rotation.x = -0.06
	cam.make_current()
	for i in 50:
		await process_frame
	root.get_texture().get_image().save_png(out + "/low.png")
	print("LOWSHOT_DONE")
	quit()
