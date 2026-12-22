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
	var cpu0 := _cpu()
	t0 = Time.get_ticks_msec()
	if OS.get_cmdline_user_args().has("--ready-times"):
		node_added.connect(_time_ready)
	current_scene.call("_enter_world")
	var Loading := load("res://ui/loading_screen.gd")
	while not bool(Loading.call("active")):
		await process_frame
	while bool(Loading.call("active")):
		await process_frame
	print("TITLEB loading %d ms, main thread busy %d ms" % [Time.get_ticks_msec() - t0, _cpu() - cpu0])
	print("TITLEB_DONE")
	quit()


## --ready-times: what each thing standing directly in the ranch costs to get ready.
var _entered := 0
func _time_ready(n: Node) -> void:
	if n.name == &"Ranch":
		_entered = Time.get_ticks_usec()
		print("TITLEB_READY ranch enters")
	elif n.get_parent() != null and n.get_parent().name == &"Ranch":
		n.ready.connect(func() -> void:
			var now := Time.get_ticks_usec()
			if now - _entered > 15000:
				print("TITLEB_READY %-24s %.0f ms" % [n.name, (now - _entered) / 1000.0])
			_entered = now, CONNECT_ONE_SHOT)


## The main thread's own CPU time, ms (Linux): what is left when other programs share the PC.
static func _cpu() -> int:
	var f := FileAccess.open("/proc/self/stat", FileAccess.READ)
	if f == null:
		return 0
	f = FileAccess.open("/proc/self/task/%d/stat" % OS.get_process_id(), FileAccess.READ)
	var t := f.get_line().get_slice(") ", 1).split(" ")
	return (int(t[11]) + int(t[12])) * 10
