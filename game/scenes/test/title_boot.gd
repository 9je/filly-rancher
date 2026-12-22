extends SceneTree
## A REAL START, TIMED: the title, --wait=<s> of nobody touching it, New game, until the ranch's
## loading screen has gone. Prints the title's worst frame while it works ahead.   TITLEB_DONE
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var wait := 8.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wait="):
			wait = float(a.substr(7))
	change_scene_to_file("res://ui/title_screen.tscn")
	await process_frame
	await process_frame
	var t0 := Time.get_ticks_msec()
	var worst := 0.0
	var last := Time.get_ticks_usec()
	while Time.get_ticks_msec() - t0 < wait * 1000.0:
		await process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
	print("TITLEB title worst frame %.0f ms" % worst)
	t0 = Time.get_ticks_msec()
	current_scene.call("_enter_world")
	var Loading := load("res://ui/loading_screen.gd")
	while not bool(Loading.call("active")):
		await process_frame
	while bool(Loading.call("active")):
		await process_frame
	print("TITLEB loading %d ms" % (Time.get_ticks_msec() - t0))
	print("TITLEB_DONE")
	quit()
