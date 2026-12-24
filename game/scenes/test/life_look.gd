extends SceneTree
## A PONY IN A SCENE, BY HERSELF: what actors/pony/pony_life.gd does to a clip, on a bare stage.
##   --headless it measures; with a screen, a picture every `--every` frames.   -- [--out=<abs>] [--off] [--who=a,b] [--every=6]   LIFE_DONE
## Stand and talk (3 s), turn in one frame, walk 3 m in 2 s, stop, a bang, the other one speaks.
var out := ""
var every := 6
var n := 0


func _initialize() -> void:
	_run.call_deferred()


func _wait(secs: float) -> void:
	for i in int(secs * 60.0):
		await process_frame


func _run() -> void:
	var who := ["trixie", "octavia"]
	var off := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--who="):
			who = Array(a.substr(6).split(","))
		elif a.begins_with("--every="):
			every = int(a.substr(8))
		off = off or a == "--off"
	var w := Node3D.new()
	root.add_child(w)
	current_scene = w
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.80, 0.90)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.9, 1.0)
	env.environment.ambient_light_energy = 0.6
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.shadow_enabled = true
	w.add_child(sun)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	(floor_.mesh as PlaneMesh).size = Vector2(40, 40)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.50, 0.70, 0.42)
	floor_.material_override = m
	w.add_child(floor_)
	var a := StageActor.spawn(w, StringName(who[0]), Vector3(-1.1, 0, 0), -90.0)
	var b := StageActor.spawn(w, StringName(who[1]), Vector3(1.3, 0, 0), 90.0)
	if off:
		for x: StageActor in [a, b]:
			x.life.set(&"calm", 0.0)
			x.life.set(&"gaits", false)
	process_frame.connect(_grab)
	await _wait(0.3)
	var cin := Cinematic.shared(self)
	cin.play([
		{"from": Vector3(-0.8, 1.4, 6.8), "look": Vector3(-0.8, 0.8, 0), "fov": 46.0, "ease": "hold", "time": 11.0, "call": func() -> void:
			a.speak("none", "And now, the great and powerful Trixie will talk for a while.", cin)
			create_timer(3.4).timeout.connect(func() -> void:
				_mark("turn")
				a.face(Vector3(-9, 0, 0.6)))
			create_timer(4.4).timeout.connect(func() -> void:
				_mark("walk")
				a.clip(&"walk")
				a.glide([Vector3(-3.0, 0, 0.0)], 1.5).tween_callback(func() -> void: _mark("stop")))
			create_timer(7.0).timeout.connect(func() -> void:
				_mark("bang")
				cin.kick(0.15))
			create_timer(8.0).timeout.connect(func() -> void:
				_mark("other")
				b.speak("none", "I was in the middle of something, you know.", cin)),
		}], {})
	while not cin.playing:
		await process_frame
	while cin.playing:
		await process_frame
	print("LIFE_DONE")
	if out != "":
		FileAccess.open(out + "/done.txt", FileAccess.WRITE).store_string("done")
	quit()


func _mark(s: String) -> void:
	print("LIFE %s at frame %d pic %d" % [s, n, n / every])


func _grab() -> void:
	if not Cinematic.is_playing():
		return
	n += 1
	if out != "" and DisplayServer.get_name() != "headless" and n % every == 0:
		var img := root.get_texture().get_image()
		img.resize(640, 360, Image.INTERPOLATE_BILINEAR)
		img.save_jpg("%s/f_%04d.jpg" % [out, n / every], 0.9)
