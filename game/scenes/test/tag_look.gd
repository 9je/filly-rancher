extends SceneTree
## THE TAG ON EVERY KIND OF PONY, CLOSE UP (world/worn_tag.gd): four at a time, from the front above and from the side
## below, standing, trotting, stopping, rearing, looking down, galloping, sitting, lying; then it is put on them.
##   -- --frames=<abs dir> [--old] (as it was hung until 2026-12-25) [--only=0,1,2] [--cost]     TAGLOOK_DONE
const Worn := preload("res://world/worn_tag.gd")
const GameProps := preload("res://world/game_props.gd")
const WIDE := 1.9
const KINDS := [["lyra", "caramel", "applebloom", "tumble"], ["rainbowdash", "gray", "octavia", "scarf"], ["trixie", "fluttershy", "shiningarmor", "braeburn"], ["applejack", "twilight", "pinkiepie", "foal"]]
const CLIPS := [[&"idle", 0.8, 0.4, ""], [&"trot", 1.2, 0.2, "go"], [&"idle", 0.6, 0.15, "stop"], [&"rear", 1.4, 0.2, ""], [&"graze", 1.6, 0.4, ""], [&"gallop", 0.6, 0.2, "go"], [&"idle", 0.4, 0.2, "stop"], [&"sit", 1.0, 0.9, ""], [&"lie", 1.0, 0.9, ""]]

var out := ""
var old := false
var shot := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	ToonStyler.shading_enabled = true
	var only := "0,1,2,3"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
		elif a.begins_with("--only="):
			only = a.substr(7)
		elif a == "--old":
			old = true
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.75, 0.62)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.9)
	env.environment.ambient_light_energy = 0.35
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0)
	sun.light_energy = 0.75
	sun.shadow_enabled = true
	root.add_child(sun)
	var cam := Camera3D.new()
	# (A long lens and not a flat one: shaders/ahead.gdshaderinc reckons with a lens.)
	cam.fov = rad_to_deg(2.0 * atan(WIDE * 1.125 / 14.0))
	root.add_child(cam)
	cam.position = Vector3(WIDE * 1.5, 1.05 - WIDE * 0.5625, 14)
	cam.current = true
	# The props by themselves.
	var show := Node3D.new()
	root.add_child(show)
	var x := 0.0
	for id: StringName in [&"home_tag", &"sun_tag", &"sun_card", &"paper_card", &"paper_tag"]:
		var p := GameProps.make(id)
		show.add_child(p)
		p.scale = Vector3.ONE * 2.4
		p.position = Vector3(x, 0.9 if id in [&"home_tag", &"sun_tag", &"paper_tag"] else 1.4, 0)
		p.rotation.y = 0.35
		x += 1.4
	await _wait(0.3)
	await _snap()
	show.free()
	for g in only.split(","):
		var cast: Array = []
		for i in 4:
			for row in 2:
				var n := Node3D.new()
				root.add_child(n)
				var who: String = KINDS[int(g)][i]
				var body := _body(who, n)
				n.position = Vector3(i * WIDE, -WIDE * 1.125 * row, 0)
				n.rotation.y = PI + 0.25 if row == 0 else -PI * 0.5
				if row == 1:
					n.position.x -= 0.3
				var tag: Node3D = null
				if old:
					tag = GameProps.make(&"home_tag")
					n.add_child(tag)
					tag.position = Vector3(0, 0.78, -0.62) if who != "tumble" else Vector3(0, 0.72, -0.56)
					tag.scale = Vector3.ONE * (1.3 if who != "tumble" else 1.0)
					tag.rotation.y = PI
				else:
					tag = Worn.put_on(n, who == "tumble" and row == 0)
				cast.append([n, body, body.find_child("AnimationPlayer", true, false), tag])
		await _wait(0.3)
		if "--cost" in OS.get_cmdline_user_args() and not old:
			_cost(cast[0][3])
		for c: Array in CLIPS:
			var at := 0.0
			var next: float = c[2] * 0.5
			for p: Array in cast:
				if (p[2] as AnimationPlayer).has_animation(c[0]):
					(p[2] as AnimationPlayer).play(c[0], 0.12)
				if c[3] != "":
					# She sets off, or stands still all at once.
					var way: Vector3 = -(p[0] as Node3D).basis.z * (0.35 if c[3] == "go" else -0.35)
					(p[0] as Node3D).create_tween().tween_property(p[0], "position", way, 0.22).as_relative().set_ease(Tween.EASE_OUT if c[3] == "go" else Tween.EASE_IN_OUT)
			while at < c[1]:
				await process_frame
				at += 1.0 / 60.0
				if at >= next:
					next += c[2]
					await _snap()
		if not old and g in ["0", "2"]:
			for p: Array in cast:
				(p[2] as AnimationPlayer).play(&"idle", 0.1)
			await _wait(0.5)
			for p: Array in cast:
				p[3].call("fly_on", (p[0] as Node3D).global_position + Vector3(0.5, 2.6, 0), 1.4)
			for i in 14:
				await _wait(0.12)
				await _snap()
		for p: Array in cast:
			p[0].queue_free()
		await process_frame
	print("TAGLOOK_DONE")
	quit()


func _body(who: String, n: Node3D) -> Node3D:
	var body: Node3D
	if who in ["tumble", "gray", "scarf", "foal"]:
		var look: PonyLook
		if who == "tumble":
			look = (load("res://data/characters/tumble.tres") as Resource).call("build_look")
		elif who == "gray":
			look = PonyLook.from_stock((load("res://world/gray_pony.gd") as Script).get_script_constant_map()["LOOK"])
		else:
			look = PonyGenerator.generate(11, {"foal": who == "foal", "race": &"earth"})
			if who == "scarf":
				look.accessory = 3
		body = PonyVisuals.plain(DonorTable.model_path(look.donor))
		n.add_child(body)
		PonyPaint.apply(body, look)
		n.scale = PonyPaint.body_shape(look)
		if who == "gray":
			(load("res://world/gray_pony.gd") as Script).call("_gray", n, -100.0)
	else:
		body = PonyVisuals.build(load("res://data/ponies/%s.tres" % who))
		n.add_child(body)
		ToonStyler.style(body, &"pony", {})
	return body


func _cost(t: Node3D) -> void:
	t.set("_asleep", false)
	var t0 := Time.get_ticks_usec()
	for i in 5000:
		t.set("_tick", -1)
		t.call("_follow")
	print("COST a tag swinging: %.1f us a frame" % ((Time.get_ticks_usec() - t0) / 5000.0))
	t.set("_asleep", true)
	t0 = Time.get_ticks_usec()
	for i in 5000:
		t.call("_follow")
	print("COST a tag far off: %.2f us a frame" % ((Time.get_ticks_usec() - t0) / 5000.0))
	t.set("_asleep", false)
	t0 = Time.get_ticks_usec()
	for i in 500:
		t.call("_look")
	print("COST its look round, five times a second: %.1f us" % ((Time.get_ticks_usec() - t0) / 500.0))


func _wait(secs: float) -> void:
	for i in int(secs * 60.0):
		await process_frame


func _snap() -> void:
	if out == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(out)
	root.get_texture().get_image().save_jpg(out.path_join("f_%04d.jpg" % shot), 0.88)
	shot += 1
