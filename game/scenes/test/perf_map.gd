extends SceneTree
## LAG BY PLACE (owner, playtest 2026-12-21 N14: "It might be depending on where he is in the
## map"). A real Day 1, the game's own camera; the player is set down on a grid over the valley
## and at the named places, and at each the camera looks four ways. Per spot and direction:
##   MAP at=<name> x z dir=<deg> avg_ms p95_ms draws prims objs
## then MAP_WORST lists the heaviest. Vsync off: the number is what the frame costs.
## Quits itself after --deadline seconds (default 600) with MAP_TIMEOUT.
const Boot := preload("res://scenes/test/ps_boot.gd")
const HOLD_S := 1.0

var ranch: Node
var _rig: Node3D
var _rows: Array = []
var quality := -1


func _initialize() -> void:
	var deadline := 600.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--deadline="):
			deadline = float(a.substr(11))
		elif a.begins_with("--quality="):
			quality = int(a.substr(10))
	create_timer(deadline).timeout.connect(func() -> void:
		print("MAP_TIMEOUT")
		quit(3))
	_run.call_deferred()


func _run() -> void:
	ranch = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	await Boot.frames(self, 60)
	while Cinematic.shared(self).playing:
		await process_frame
	# Daylight, not the dawn: the sun's shadows only start at sunrise, about 90 s in, and every
	# sweep before 2026-12-21 measured the shadowless dawn.
	var sun := root.find_children("*", "DirectionalLight3D", true, false)[0] as DirectionalLight3D
	var t_sun := Time.get_ticks_msec()
	while not sun.shadow_enabled and Time.get_ticks_msec() - t_sun < 150000:
		await process_frame
	print("MAP_SUNRISE after %.0f s" % ((Time.get_ticks_msec() - t_sun) / 1000.0))
	if quality >= 0:
		var st: Object = ranch.get("_settings")
		st.set("quality_auto", false)
		st.set("quality", quality)
		st.call("apply_graphics", root.get_viewport(), false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_rig = ranch.get("_rig")
	var player: Node3D = ranch.get("player")
	var spots: Array = [["start", player.global_position]]
	for goal in [&"market", &"pens", &"mail"]:
		var n: Variant = ranch.call("_guide_place", goal)[0]
		if n is Node3D:
			spots.append([String(goal), (n as Node3D).global_position])
	for gx in range(-120, 121, 60):
		for gz in range(-120, 121, 60):
			spots.append(["g%d_%d" % [gx, gz], Vector3(gx, 0, gz)])
	print("MAP_SETUP spots=%d window=%s quality=%d" % [spots.size(), root.get_window().size, quality])
	for s: Array in spots:
		var at: Vector3 = ranch.call("_ground_point", s[1])
		ranch.call("_place_player", at + Vector3(0, 0.1, 0), 0.0)
		await Boot.frames(self, 30)
		for dir in [0, 90, 180, 270]:
			_rig.global_rotation.y = deg_to_rad(dir)
			await _measure(String(s[0]), at, dir)
	_rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for r: Array in _rows.slice(0, 12):
		print("MAP_WORST ", r[1])
	print("MAP_DONE")
	quit(0)


func _measure(name: String, at: Vector3, dir: int) -> void:
	await Boot.frames(self, 12)
	var times: Array[float] = []
	var draws := 0.0
	var prims := 0.0
	var objs := 0.0
	var gpu := 0.0
	var vp := root.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var t0 := Time.get_ticks_usec()
	var last := t0
	while Time.get_ticks_usec() - t0 < HOLD_S * 1e6:
		await process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		objs += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	var n := times.size()
	var total := 0.0
	for t in times:
		total += t
	var sorted := times.duplicate()
	sorted.sort()
	var line := "at=%s x=%.0f z=%.0f dir=%d avg_ms=%.2f p95_ms=%.2f draws=%.0f prims=%.0f objs=%.0f gpu_ms=%.2f" % [
		name, at.x, at.z, dir, total / n, sorted[int(n * 0.95)], draws / n, prims / n, objs / n, gpu / n]
	print("MAP ", line)
	_rows.append([total / n, line])
