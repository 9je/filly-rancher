extends SceneTree
## DAY/NIGHT LAG (playtest 2026-12-20: "day/night" among the worst). Jumps the clock through a
## whole day (advance_world) and at each stop measures main-thread CPU at 20 fps, GPU time, draws
## and triangles, and the worst frame in the 3 s after the jump:
##   CYCLE at=<label> phase=<n> progress cpu_ms gpu_ms draws prims worst_after_ms
## --quality=<0..2> (default 0). CYCLE_DONE.
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var q := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quality="):
			q = int(a.substr(10))
	var ranch: Node = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	while Cinematic.shared(self).playing:
		await process_frame
	var st: Object = ranch.get("_settings")
	st.set("quality_auto", false)
	st.set("quality", q)
	st.call("apply_graphics", root.get_viewport(), false)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport().get_viewport_rid(), true)
	await Boot.frames(self, 30)
	await _stop(ranch, "dawn", 0.0)
	for step: Array in [["day_early", 150.0], ["day_mid", 270.0], ["day_late", 220.0],
			["dusk_mid", 110.0], ["night_early", 90.0], ["night_mid", 200.0], ["night_late", 180.0],
			["dawn_next", 100.0]]:
		await _stop(ranch, step[0], step[1])
	print("CYCLE_DONE")
	quit(0)


func _stop(ranch: Node, label: String, seconds: float) -> void:
	Engine.max_fps = 0
	ranch.call("advance_world", seconds)
	var worst := 0.0
	var last := Time.get_ticks_usec()
	var t0 := Time.get_ticks_msec()
	var added: Array[String] = []
	var watch := func(nd: Node) -> void:
		if added.size() < 60:
			added.append(String(nd.name) + ":" + (nd.get_script().resource_path.get_file() if nd.get_script() != null else nd.get_class()))
	node_added.connect(watch)
	while Time.get_ticks_msec() - t0 < 3000:
		await process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		worst = maxf(worst, ms)
		if ms > 50.0:
			print("CYCLE_HITCH at=%s t=%d ms=%.0f added=%d %s" % [label, Time.get_ticks_msec() - t0, ms, added.size(), ",".join(added.slice(0, 10))])
		added.clear()
		last = now
	node_added.disconnect(watch)
	Engine.max_fps = 20
	await Boot.frames(self, 10)
	var vp := root.get_viewport().get_viewport_rid()
	var c0 := _main_cpu_ms()
	var n := 0
	var gpu := 0.0
	var draws := 0.0
	var prims := 0.0
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 4000:
		await process_frame
		n += 1
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var w: Object = ranch.get("_world")
	var lights := 0
	for l in root.find_children("*", "Light3D", true, false):
		if (l as Light3D).is_visible_in_tree():
			lights += 1
	print("CYCLE at=%s phase=%d progress=%.2f cpu_ms=%.2f gpu_ms=%.2f draws=%.0f prims=%.0fk lights=%d worst_after_ms=%.0f" % [
		label, int(w.call("phase")), float(w.call("phase_progress")), (_main_cpu_ms() - c0) / n,
		gpu / n, draws / n, prims / n / 1000.0, lights, worst])


func _main_cpu_ms() -> float:
	var pid := OS.get_process_id()
	var f := FileAccess.open("/proc/%d/task/%d/stat" % [pid, pid], FileAccess.READ)
	if f == null:
		return 0.0
	var txt := f.get_line()
	var parts := txt.substr(txt.rfind(")") + 2).split(" ")
	return (float(parts[11]) + float(parts[12])) * 10.0
