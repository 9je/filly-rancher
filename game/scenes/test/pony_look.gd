extends SceneTree
## ONE PONY, ALL ROUND, IN HER CLIPS: a row a clip, a column a view.
## --pony=a,b,c (or all): one row a pony instead. --face=grin wears a PonyActing face.
## gpu_run.sh look "<out>/done.png" -s res://scenes/test/pony_look.gd -- --pony=trixie --clips=idle,gallop --yaws=30,90,150,210,330 --out=<abs dir>

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var o := {"pony": "trixie", "clips": "idle,walk,gallop,rear,sit,laugh", "yaws": "30,90,150,210,330", "out": ""}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	root.size = Vector2i(480, 400)
	var stage := Node3D.new()
	root.add_child(stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.78, 0.6)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.9, 1.0)
	env.environment.ambient_light_energy = 0.45
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.tonemap_white = 4.5
	env.environment.tonemap_exposure = 0.75
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -30, 0)
	sun.shadow_enabled = true
	stage.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30.0
	stage.add_child(cam)
	cam.make_current()
	var n := 0
	var ids: PackedStringArray = o.pony.split(",")
	if o.pony == "all":
		ids = PackedStringArray()
		for f in ResourceLoader.list_directory("res://data/ponies"):
			ids.append(f.get_basename())
	for id in ids:
		var body := PonyVisuals.build(load("res://data/ponies/%s.tres" % id))
		stage.add_child(body)
		ToonStyler.style(body, &"pony", {})
		ToonStyler.cross_eyes(body, StringName(id))
		if o.has("face"):
			PonyActing.attach(body).express(StringName(o.face), 0.0)
		n = await _shoot(body, cam, o, n)
		print("LOOK %s" % id)
		body.queue_free()
	FileAccess.open("%s/done.png" % o.out, FileAccess.WRITE).store_string("x")
	print("LOOK_DONE %d" % n)
	quit()


func _shoot(body: Node3D, cam: Camera3D, o: Dictionary, n: int) -> int:
	var ap := body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for i in 8:
		await process_frame
	for clip: String in o.clips.split(","):
		ap.play(clip)
		ap.seek(ap.get_animation(clip).length * 0.4, true)
		ap.pause()
		for y: String in o.yaws.split(","):
			var a := deg_to_rad(float(y))
			cam.look_at_from_position(Vector3(sin(a) * 6.2, 1.9, -cos(a) * 6.2), Vector3(0, 1.3, 0))
			for i in 4:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%03d.png" % [o.out, n])
			n += 1
	return n
