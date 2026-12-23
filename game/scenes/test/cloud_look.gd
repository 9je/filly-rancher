extends SceneTree
## CLOUDSDALE LOOKED AT, and its bounce tried by a bot with keys (world/cloud_feel.gd).
##   -- --out=<abs> [--views] [--feel] [--hour=0.0] [--fps=8]     CLOUD_LOOK_DONE
var ev: Object = load("res://test_input/real_input.gd")
var out := ""
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var city: Node3D
var feel: Node3D
var _n := 0
var _film := false
var _fps := 8.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var hour := 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--hour="):
			hour = a.substr(7).to_float()
		elif a.begins_with("--fps="):
			_fps = a.substr(6).to_float()
	DirAccess.make_dir_recursive_absolute(out)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	rig = ranch.get("_rig")
	city = ranch.call("cloudsdale")
	city.set("hour", hour)
	city.call("show_for_probe")
	feel = city.get("feel")
	place(Vector3(0, 1, 66), 0.0)
	await create_timer(1.5).timeout
	var args := OS.get_cmdline_user_args()
	if "--views" in args:
		await _views()
	if "--feel" in args:
		_film = true
		_filming()
		await _feel()
	print("CLOUD_LOOK_DONE")
	quit()


func place(p: Vector3, yaw: float) -> void:
	ranch.call("_place_player", city.call("at", p), yaw)
	rig.call("reset_look", yaw)


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	img.save_jpg(out.path_join(name + ".jpg"), 0.92)
	print("VIEW %s draws %d" % [name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


func _views() -> void:
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.far = 2000.0
	for n: Node in ranch.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	for r: Array in [["arrive", Vector3(0, 3.6, 73), Vector3(0, 6.5, 30), 60.0], ["plaza", Vector3(-6, 11.5, 24), Vector3(4, 10.5, -10), 62.0], ["over", Vector3(-46, 34, 62), Vector3(4, 2, -8), 55.0],
			["down", Vector3(10, 14, 40), Vector3(26, -60, 0), 60.0], ["bay", Vector3(10, 12.5, -11), Vector3(-2, 11, -32), 62.0], ["floor", Vector3(5, 9.0, 12), Vector3(-10, 8.6, 5), 50.0], ["sky", Vector3(14, 12, -24), Vector3(50, 9, -34), 62.0]]:
		cam.global_position = city.call("at", r[1])
		cam.look_at(city.call("at", r[2]))
		cam.fov = r[3]
		cam.current = true
		for i in 6:
			await process_frame
		await shot("v_" + String(r[0]))
	cam.queue_free()
	(rig.call("get_camera") as Camera3D).current = true


func _filming() -> void:
	var next := 0
	while _film:
		await process_frame
		if Time.get_ticks_msec() >= next:
			next = Time.get_ticks_msec() + int(1000.0 / _fps)
			var img := root.get_texture().get_image()
			img.resize(640, 360)
			img.save_jpg(out.path_join("f_%04d.jpg" % _n), 0.88)
			_n += 1


func mark(s: String) -> void:
	print("FEEL #%d %s" % [_n, s])


func _feel() -> void:
	# Walk on it, then bounce: held, then on the beat.
	place(Vector3(3, 1, 64), 0.3)
	ev.press(&"move_forward")
	await create_timer(1.0).timeout
	ev.release(&"move_forward")
	await create_timer(0.7).timeout
	mark("bounce, timed")
	var top := [0.0]
	var y0: float = player.global_position.y
	feel.landed.connect(func(_g: Node3D, _l: float) -> void:
		mark("landed, from %.1f m" % top[0])
		top[0] = 0.0)
	var end := Time.get_ticks_msec() + 9000
	ev.press(&"jump")
	await physics_frame
	await physics_frame
	ev.release(&"jump")
	while Time.get_ticks_msec() < end:
		await physics_frame
		top[0] = maxf(top[0], player.global_position.y - y0)
		if player.velocity.y < -2.0 and player.global_position.y - y0 < -player.velocity.y * 0.09:
			ev.press(&"jump")
			await physics_frame
			await physics_frame
			ev.release(&"jump")
	await create_timer(1.5).timeout
	mark("push")
	var l: Node3D = feel.call("make_loose", &"white", city.call("at", Vector3(3, 0.9, 62)))
	var l2: Node3D = feel.call("make_loose", &"rain", city.call("at", Vector3(-3, 0.9, 61)))
	place(Vector3(3, 0.6, 67), 0.0)
	await create_timer(0.5).timeout
	ev.press(&"move_forward")
	await create_timer(1.1).timeout
	ev.release(&"move_forward")
	mark("pushed it %s" % (l.global_position - city.call("at", Vector3.ZERO)))
	await create_timer(0.6).timeout
	mark("buck rain")
	place(Vector3(-3, 0.6, 63.4), 0.0)
	await create_timer(0.4).timeout
	feel.call("buck", l2)
	await create_timer(2.4).timeout
	mark("ride")
	l.global_position = city.call("at", Vector3(0, 0.9, 64))
	l.set("vel", Vector3.ZERO)
	place(Vector3(0, 3.5, 64), 0.0)
	await create_timer(0.8).timeout
	mark("riding=%s" % (feel.get("riding") != null))
	ev.press(&"move_forward")
	await create_timer(2.6).timeout
	ev.release(&"move_forward")
	ev.press(&"jump")
	await create_timer(0.2).timeout
	ev.release(&"jump")
	mark("off it, over the edge")
	await create_timer(5.5).timeout
	mark("back at %s" % (player.global_position - city.call("at", Vector3.ZERO)))
	_film = false
