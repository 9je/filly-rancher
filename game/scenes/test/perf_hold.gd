extends SceneTree
## A NORMAL MORNING, HELD, WITH LINUX PERF ATTACHED TO THE MAIN THREAD (lag 1A). Boots Day 1 in
## daylight, walks her in a circle and records --seconds of where the main thread's user time
## goes, by library and address (tools/perf_where.sh reads it).
##   -- --perf=<path to perf> --data=<abs perf.data> [--seconds=12] [--fps=60] [--quality=0]
##   HOLD fps N cpu_ms per frame M           HOLD_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var arg := {}
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			arg[a.get_slice("=", 0).trim_prefix("--")] = a.substr(a.find("=") + 1)
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	var st: Object = ranch.get("_settings")
	if st != null:
		st.set("quality_auto", false)
	Engine.max_fps = int(arg.get("fps", "60"))
	(ranch.get("_world") as Object).call("set_elapsed", 200.0)
	var player := ranch.get("player") as CharacterBody3D
	await Boot.frames(self, 150)
	var secs := float(arg.get("seconds", "12"))
	if arg.has("perf"):
		OS.create_process(arg.perf, ["record", "-e", "cycles:u", "-F", "1999", "-t", str(OS.get_process_id()),
			"-o", arg.data, "--", "sleep", str(secs)])
	Input.action_press(&"move_forward")
	var c0 := _cpu()
	var t0 := Time.get_ticks_msec()
	var n := 0
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		await process_frame
		n += 1
	print("HOLD fps %.1f cpu_ms %.2f at %s herd %d nodes %d" % [n / secs, (_cpu() - c0) / n, player.global_position,
		(ranch.get("spawner").call("get_spawned") as Array).size(), get_node_count()])
	for m in [Performance.TIME_PROCESS, Performance.TIME_PHYSICS_PROCESS, Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME,
			Performance.PHYSICS_3D_ACTIVE_OBJECTS, Performance.OBJECT_NODE_COUNT]:
		print("HOLD monitor %d %.4f" % [m, Performance.get_monitor(m)])
	await create_timer(1.5).timeout
	print("HOLD_DONE")
	quit(0)


func _cpu() -> float:
	var f := FileAccess.open("/proc/self/task/%d/stat" % OS.get_process_id(), FileAccess.READ)
	var parts := f.get_line().get_slice(")", 1).strip_edges().split(" ")
	return (float(parts[11]) + float(parts[12])) * 10.0
