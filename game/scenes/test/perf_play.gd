extends SceneTree
## LAG IN PLAY, NOT IN CUTSCENES (owner, playtest 2026-12-21 N5/N6: "maybe 15 fps",
## "Cutscenes smooth af"). perf.gd flies its own camera, so it measures what a cutscene
## costs and never the game camera, HUD and player. This boots a real Day 1, then times
## frames in phases while the player walks in a circle, switching the play-only systems
## off one at a time:
##   PLAY phase=<name> frames=N avg_ms p95_ms worst_1s_fps proc_ms phys_ms draws
const Boot := preload("res://scenes/test/ps_boot.gd")
const PHASE_S := 5.0

var ranch: Node
var _player: Node3D
var _rig: Node
var _hud: CanvasLayer
var _fly: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	ranch = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	await Boot.frames(self, 60)
	while Cinematic.shared(self).playing:
		await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_player = ranch.get("player")
	_rig = ranch.get("_rig")
	_hud = ranch.get_node_or_null(^"HUD") as CanvasLayer
	print("PLAY_SETUP rig=%s hud=%s window=%s quality=%s" % [_rig, _hud, root.get_window().size,
		ranch.get("_settings").get("quality") if ranch.get("_settings") != null else "?"])
	await Boot.frames(self, 120)
	await _phase("stand", false)
	await _phase("walk", true)
	_rig.set_process(false)
	await _phase("walk_rig_off", true)
	_rig.set_process(true)
	_hud.visible = false
	await _phase("walk_hud_off", true)
	_hud.visible = true
	get_tree_cam_swap(true)
	await _phase("walk_fly_cam", true)
	get_tree_cam_swap(false)
	_hud.visible = false
	_rig.set_process(false)
	await _phase("walk_all_off", true)
	Input.action_release("move_forward")
	print("PLAY_DONE")
	quit(0)


func get_tree_cam_swap(on: bool) -> void:
	if on:
		_fly = Camera3D.new()
		_fly.fov = 60
		ranch.add_child(_fly)
		_fly.make_current()
	elif _fly != null:
		_fly.queue_free()
		_fly = null


func _phase(name: String, walk: bool) -> void:
	if walk:
		Input.action_press("move_forward")
	await Boot.frames(self, 20)
	var times: Array[float] = []
	var proc := 0.0
	var phys := 0.0
	var draws := 0.0
	var t0 := Time.get_ticks_usec()
	var last := t0
	var cpu0 := _main_cpu_ms()
	var pf0 := Engine.get_physics_frames()
	while (Time.get_ticks_usec() - t0) < PHASE_S * 1e6:
		if walk and _rig.has_method("add_look_delta"):
			_rig.call("add_look_delta", 0.012, 0.0)  # a slow circle: the view keeps changing
		if _fly != null:
			_fly.global_position = _player.global_position + Vector3(0, 2.5, 5.5)
			_fly.look_at(_player.global_position + Vector3(0, 1, 0))
		await process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var n := times.size()
	var cpu_ms := (_main_cpu_ms() - cpu0) / float(n)
	var ticks := float(Engine.get_physics_frames() - pf0) / float(n)
	var sorted := times.duplicate()
	sorted.sort()
	var total := 0.0
	for t in times:
		total += t
	# Worst one-second window.
	var worst := INF
	var acc := 0.0
	var j := 0
	for i in n:
		acc += times[i]
		while acc > 1000.0 and j < i:
			acc -= times[j]
			j += 1
		if acc >= 900.0:
			worst = minf(worst, (i - j + 1) * 1000.0 / acc)
	print("PLAY phase=%s frames=%d avg_ms=%.2f p95_ms=%.2f worst_1s_fps=%.0f proc_ms=%.2f phys_ms=%.2f draws=%.0f main_cpu_ms=%.2f phys_ticks_per_frame=%.2f" % [
		name, n, total / n, sorted[int(n * 0.95)], worst, proc / n, phys / n, draws / n, cpu_ms, ticks])
	if walk:
		Input.action_release("move_forward")


## The main thread's own CPU time so far, in ms (/proc: utime + stime of the thread whose id
## is the process id). Unlike wall time it does not grow when other programs load the machine.
func _main_cpu_ms() -> float:
	var pid := OS.get_process_id()
	var f := FileAccess.open("/proc/%d/task/%d/stat" % [pid, pid], FileAccess.READ)
	if f == null:
		return 0.0
	var txt := f.get_line()
	var parts := txt.substr(txt.rfind(")") + 2).split(" ")
	# After the ")": state is field 3, so utime (14) and stime (15) are at 11 and 12.
	return (float(parts[11]) + float(parts[12])) * 10.0
