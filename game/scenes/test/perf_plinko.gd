extends SceneTree
## PLINKO LAG (playtest 2026-12-21 N49: "Plinko is laggy as fuck"). In the palace at the Cloud
## Drop station, uncapped: the palace with the menu shut, the menu open idle, and the menu with
## coins kept falling. Prints PLINKO phase=<> fps cpu_ms gpu_ms draws, then PLINKO_DONE.
const Boot := preload("res://scenes/test/laneb_boot.gd")
var ranch: Node
var menu: CanvasLayer


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	ranch = await Boot.boot(self, Boot.FIXTURE, Vector2i(1600, 900))
	ranch.get("_game_state").story.set_flag("palace_open")
	(ranch.call("get_economy") as Economy).bits = 100000
	ranch.call("enter_palace", true)
	await process_frame
	var interior: Node3D = ranch.get("palace_interior")
	menu = ranch.get("cloud_drop_menu")
	Boot.stand(ranch, interior.call("station_point", &"cloud_drop"), interior.to_global(Vector3(12.0, 1.5, 0.0)))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport().get_viewport_rid(), true)
	for i in 60:
		await process_frame
	await _phase("palace_shut", false)
	ranch.call("_open_palace_station", "cloud_drop")
	for i in 30:
		await process_frame
	await _phase("menu_idle", false)
	await _phase("menu_dropping", true)
	# Every other casino screen open and idle (they share casino_menu.gd's per-frame paint).
	(menu as Object).call("close")
	for id in ["slots", "slots_rush", "wheel", "blackjack", "racing", "rainboom"]:
		for i in 20:
			await process_frame
		ranch.call("_open_palace_station", id)
		for i in 30:
			await process_frame
		await _phase(id + "_idle", false, 3000)
		for m in ["slots_menu", "slots_rush_menu", "wheel_menu", "blackjack_menu", "race_menu", "rainboom_menu"]:
			var mm: Variant = ranch.get(m)
			if mm is Object and (mm as Object).has_method("is_open") and (mm as Object).call("is_open"):
				(mm as Object).call("close")
	print("PLINKO_DONE")
	quit(0)


func _phase(name: String, dropping: bool, ms := 5000) -> void:
	var vp := root.get_viewport().get_viewport_rid()
	var c0 := _main_cpu_ms()
	var n := 0
	var gpu := 0.0
	var draws := 0.0
	var t0 := Time.get_ticks_msec()
	var next_drop := 0
	while Time.get_ticks_msec() - t0 < ms:
		if dropping and Time.get_ticks_msec() >= next_drop:
			ranch.call("play_cloud_drop", 10)
			next_drop = Time.get_ticks_msec() + 350
		await process_frame
		n += 1
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	print("PLINKO phase=%s fps=%.1f cpu_ms=%.2f gpu_ms=%.2f draws=%.0f" % [name, n / secs,
		(_main_cpu_ms() - c0) / n, gpu / n, draws / n])


func _main_cpu_ms() -> float:
	var pid := OS.get_process_id()
	var f := FileAccess.open("/proc/%d/task/%d/stat" % [pid, pid], FileAccess.READ)
	if f == null:
		return 0.0
	var txt := f.get_line()
	var parts := txt.substr(txt.rfind(")") + 2).split(" ")
	return (float(parts[11]) + float(parts[12])) * 10.0
