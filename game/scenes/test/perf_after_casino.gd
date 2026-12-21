extends SceneTree
## POST-CASINO LAG (playtest 2026-12-20: "post-casino lag" among the worst). Main-thread CPU at
## 20 fps on the ranch before the palace, then after a visit that opened every casino screen
## and left. AFTERCASINO phase=<> cpu_ms gpu_ms draws nodes; AFTERCASINO_DONE.
const Boot := preload("res://scenes/test/ps_boot.gd")
var ranch: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	ranch = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	while Cinematic.shared(self).playing:
		await process_frame
	var st: Object = ranch.get("_settings")
	if st != null:
		st.set("quality_auto", false)
	Engine.max_fps = 20
	RenderingServer.viewport_set_measure_render_time(root.get_viewport().get_viewport_rid(), true)
	var pl: Node3D = ranch.get("player")
	var spot := pl.global_position
	var yaw := pl.global_rotation.y
	await Boot.frames(self, 60)
	await _phase("before")
	ranch.get("_game_state").get("story").call("set_flag", "palace_open")
	ranch.call("enter_palace", true)
	await Boot.frames(self, 30)
	for id in ["slots", "wheel", "blackjack", "racing", "rainboom", "cloud_drop"]:
		ranch.call("_open_palace_station", id)
		await Boot.frames(self, 20)
		for m in ["slots_menu", "wheel_menu", "blackjack_menu", "race_menu", "rainboom_menu", "cloud_drop_menu"]:
			var mm: Variant = ranch.get(m)
			if mm is Object and (mm as Object).has_method("is_open") and (mm as Object).call("is_open"):
				(mm as Object).call("close")
		await Boot.frames(self, 5)
	await _phase("in_palace")
	ranch.call("exit_palace", true)
	await Boot.frames(self, 30)
	ranch.call("_place_player", spot, yaw)
	await Boot.frames(self, 60)
	await _phase("after")
	print("AFTERCASINO_DONE")
	quit(0)


func _phase(name: String) -> void:
	var vp := root.get_viewport().get_viewport_rid()
	var c0 := _main_cpu_ms()
	var n := 0
	var gpu := 0.0
	var draws := 0.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 5000:
		await process_frame
		n += 1
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var procs := 0
	for x in root.find_children("*", "", true, false):
		if x.is_processing() or x.is_physics_processing():
			procs += 1
	print("AFTERCASINO phase=%s cpu_ms=%.2f gpu_ms=%.2f draws=%.0f nodes=%d processing=%d" % [name,
		(_main_cpu_ms() - c0) / n, gpu / n, draws / n,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), procs])


func _main_cpu_ms() -> float:
	var pid := OS.get_process_id()
	var f := FileAccess.open("/proc/%d/task/%d/stat" % [pid, pid], FileAccess.READ)
	if f == null:
		return 0.0
	var txt := f.get_line()
	var parts := txt.substr(txt.rfind(")") + 2).split(" ")
	return (float(parts[11]) + float(parts[12])) * 10.0
