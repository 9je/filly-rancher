extends SceneTree
## THE MANE SIX WITH THEIR HEADS DOWN, FROM THE SIDE (test_mane_six_neck.gd measures 61 degrees
## at the head joint in the graze): stand, 0.4 s in, and half way, one row a pony.
##   -- --out=<abs png>     GRAZE_DONE
const RetargetScript := preload("res://systems/retarget.gd")
const IDS := ["twilight", "rarity", "rainbowdash", "applejack"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.78, 0.6)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.6
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 40, 0)
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 9.6
	root.add_child(cam)
	for i in IDS.size():
		for k in 3:
			var data: PonyData = load("res://data/ponies/%s.tres" % IDS[i])
			var body: Node3D = (load(data.model_path) as PackedScene).instantiate()
			root.add_child(body)
			RetargetScript.dress(body, data.model_path)
			ToonStyler.style(body, &"pony", {})
			body.rotation.y = PI / 2.0
			body.position = Vector3(k * 2.6 + (i % 2) * 8.2, -(i / 2) * 3.2, 0)
			var ap: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0]
			ap.play(&"idle" if k == 0 else &"graze")
			ap.seek([0.0, 0.4, ap.get_animation(&"graze").length * 0.5][k], true)
			ap.pause()
	cam.position = Vector3(6.7, -0.6, 12.0)
	for f in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("GRAZE_DONE")
	quit()
