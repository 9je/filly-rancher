extends SceneTree
## N60: Gem Dig's table in the hall with her at it, the table opened by its station, and what a
## frame costs with it open beside Cloud Drop's.
const Boot := preload("res://scenes/test/laneb_boot.gd")
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _ms(what: String) -> void:
	for i in 60:
		await process_frame
	var t0 := Time.get_ticks_usec()
	for i in 150:
		await process_frame
	print("INFO ", what, " frame ms ", snappedf(float(Time.get_ticks_usec() - t0) / 150000.0, 0.1))


func _run() -> void:
	var r: Node = await Boot.boot(self)
	if r == null:
		print("INFO FAIL no ranch\nCASINO2_HALL_DONE")
		quit(1)
		return
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	r.get("_game_state").story.set_flag("palace_open")
	r.call("_move_into_palace")
	var hall: Node3D = r.get("palace_interior")
	Boot.stand(r, hall.call("station_point", &"gem_dig") + Vector3(-1.6, 0, 0.9), hall.to_global(Vector3(11.2, 1.5, 4.8)))
	await _ms("hall")
	await Boot.shot(self, out.path_join("a_hall.png"), 2)
	print("INFO opened ", r.call("_open_palace_station", "gem_dig"))
	await _ms("gem dig ready")
	r.call("play_gem_dig", 10, 20)
	r.call("dig_gem", (r.get("_dig_bugs") as Array)[0])
	await _ms("gem dig, 20 parasprites out")
	await Boot.shot(self, out.path_join("b_twenty.png"), 2)
	r.get("gem_dig_menu").call("close")
	print("INFO opened ", r.call("_open_palace_station", "cloud_drop"))
	await _ms("cloud drop")
	r.get("cloud_drop_menu").call("close")
	# The form guide's names in full ("Twilight Sparkle" was cut to "Twilight Spark").
	print("INFO opened ", r.call("_open_palace_station", "racing"))
	await Boot.shot(self, out.path_join("c_guide.png"), 60)
	print("CASINO2_HALL_DONE")
	quit(0)
