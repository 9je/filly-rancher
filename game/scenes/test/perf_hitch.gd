extends SceneTree
## HITCHES IN THE FIRST MINUTES (playtest 2026-12-21 N4/N12/N13: laggy at first, "normal 5
## mins in", worse after penning). A real Day 1 for --secs (default 120) of play, the player
## standing; every frame slower than 40 ms is printed with the wild herd's size then, and a
## line each second sums it up:
##   HITCH t=<s> ms=<frame> herd=<n> nodes=<n>
##   HSEC t=<s> frames=<n> worst_ms=<n> herd=<n>
## Ends with HITCH_DONE (or HITCH_TIMEOUT after --secs + 300 s).
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var secs := 120.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--secs="):
			secs = float(a.substr(7))
	create_timer(secs + 300.0).timeout.connect(func() -> void:
		print("HITCH_TIMEOUT")
		quit(3))
	var ranch: Node = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	while Cinematic.shared(self).playing:
		await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var spawner: Node = ranch.get("spawner")
	var added: Array[String] = []
	node_added.connect(func(n: Node) -> void:
		if added.size() < 400:
			added.append(String(n.name) + ":" + (n.get_script().resource_path.get_file() if n.get_script() != null else n.get_class())))
	var t0 := Time.get_ticks_usec()
	var last := t0
	var sec_frames := 0
	var sec_worst := 0.0
	var sec_mark := 1.0
	while true:
		await process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		var t := (now - t0) / 1e6
		var herd := int((spawner.call("get_spawned") as Array).size()) if spawner.has_method("get_spawned") else -1
		if ms > 40.0:
			print("HITCH t=%.1f ms=%.0f herd=%d nodes=%d pipe_draw=%d pipe_spec=%d pipe_mesh=%d added=%s" % [t, ms, herd, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH), ",".join(added.slice(0, 12))])
		added.clear()
		sec_frames += 1
		sec_worst = maxf(sec_worst, ms)
		if t >= sec_mark:
			print("HSEC t=%.0f frames=%d worst_ms=%.0f herd=%d" % [t, sec_frames, sec_worst, herd])
			sec_frames = 0
			sec_worst = 0.0
			sec_mark += 1.0
		if t >= secs:
			break
	print("HITCH_DONE")
	quit(0)
