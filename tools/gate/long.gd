extends Node
## THE LONG GATE (tools/long_gate.sh): every day of the story in the SHIPPED build, not twenty seconds of it.
## Owner, 2026-12-25: "Ensure to do crash and lag tests I don't wanna embarrass myself again". The friends' trouble came
## hours in ("breaking at the seams after day 10"); the short gate walks for twenty seconds on the first.
## An autoload put in by override.cfg, like drive.gd. Day after day she goes where the goal points, up to wild ponies,
## to the regions, presses E on what offers it, opens the menus, lets scenes play or skips them at any moment, and sleeps.
##   --from=0 --to=9 (days, from 0; the ones before are slept through)  --secs=6 (a place)  --seed=1
## LONG_HITCH ms, day, what was going on   (over HITCH ms; not the second after a jump: nopony jumps like that)
## LONG_DAY   one line a day: frames, median, 99th, worst, how many over 33 / 50 / 100 ms, GPU ms, memory
## LONG_BAD   stuck, or nothing works any longer   LONG_OK at the end; no LONG_OK is a crash or a freeze
const HITCH := 50.0
## No scene, game or menu lasts this long without an end here.
const TOO_LONG := 150.0

var ranch: Node
var player: Node3D
var day := 0
var doing := "boot"
var _ms: PackedFloat32Array = []
var _gpu: PackedFloat32Array = []
var _last := 0
var _quiet := 0.0
var _on := false
var _scene_t := 0.0
var _skip_at := -1.0
var _e := 0.0
var _busy_t := 0.0
var _jumped := 0
var _worst: Array = []
var seen := {}
# Where a frame goes: the scripts' part of it, the drawing's, and how long the main thread stood in line for a core
# (the PC is hardly ever free while this runs; that part is not the game's).
var _t0 := 0
var _t1 := 0
var _logic: PackedFloat32Array = []
var _draw: PackedFloat32Array = []
var _sched := Vector2.ZERO


func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="):
			return a.split("=")[1]
	return d


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100
	seed(int(arg("seed", "1")))
	_run.call_deferred()
	get_tree().process_frame.connect(func() -> void: _t0 = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: _t1 = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void:
		if _on and _quiet <= 0.0:
			_logic.append((_t1 - _t0) / 1000.0)
			_draw.append((Time.get_ticks_usec() - _t1) / 1000.0))


## The main thread's seconds on a core, and waiting for one.
func _main_thread() -> Vector2:
	var f := FileAccess.open("/proc/self/task/%d/schedstat" % OS.get_process_id(), FileAccess.READ)
	if f == null:
		return Vector2.ZERO
	var l := f.get_line().split(" ")
	return Vector2(l[0].to_float(), l[1].to_float()) / 1e9


func wait(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


func key(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func _menu() -> String:
	return String(ranch.call("blocking_menu"))


func _what() -> String:
	if Cinematic.is_playing():
		return doing + " / scene"
	var m := _menu()
	return doing + (" / menu " + m if m != "" else "")


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0
	_last = now
	if not _on:
		return
	_quiet -= delta
	if _quiet <= 0.0:
		_ms.append(ms)
		_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
		if ms > HITCH:
			print("LONG_HITCH %.0f ms, day %d, %s, at %s" % [ms, day + 1, _what(), player.global_position.round()])
	# Scenes: about half are let play, the others skipped at any moment.
	if Cinematic.is_playing():
		if _scene_t == 0.0:
			_skip_at = randf_range(0.2, 9.0) if randf() < 0.6 else 60.0
			seen["scenes"] = int(seen.get("scenes", 0)) + 1
		_scene_t += delta
		if _scene_t > _skip_at:
			Cinematic.shared(get_tree()).skip()
			_skip_at = _scene_t + 6.0
	else:
		_scene_t = 0.0
	_busy_t = _busy_t + delta if not bool(ranch.call("scene_free")) else 0.0
	if _busy_t > TOO_LONG:
		_busy_t = 0.0
		print("LONG_BAD day %d: nothing could begin for %.0f s, %s, at %s" % [day + 1, TOO_LONG, _what(), player.global_position.round()])


func _run() -> void:
	await wait(4.0)
	var bi: Object = load("res://world/boot_intent.gd")
	bi.set("driven", true)
	bi.call("request_new_game")
	get_tree().change_scene_to_file("res://world/ranch.tscn")
	while get_tree().current_scene == null or get_tree().current_scene.get("boot_done") == null or not bool(get_tree().current_scene.get("boot_done")):
		await get_tree().process_frame
	ranch = get_tree().current_scene
	player = ranch.get("player")
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var cs: Node = ranch.get("creation_screen")
	for i in 600:
		await get_tree().process_frame
		if cs != null and bool(cs.call("is_open")):
			break
	if cs != null and bool(cs.call("is_open")):
		cs.call("confirm")
	await wait(3.0)
	# (What most of them play at; the shipped game starts as big as the screen.)
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1920, 1080)
	print("LONG booted, %s, %s" % [RenderingServer.get_video_adapter_name(), DisplayServer.window_get_size()])
	_on = true
	var from := int(arg("from", "0"))
	var to := int(arg("to", "9"))
	for d in range(0, to + 1):
		day = d
		if d < from:
			doing = "sleeping up to it"
			await _clear()
			ranch.call("sleep_till_dawn")
			await wait(1.5)
			await _clear()
			_ms.clear()
			_gpu.clear()
			continue
		await _day()
	print("LONG seen %s" % [seen])
	print("LONG_OK")
	await wait(1.0)
	get_tree().quit()


## Every hour of it, and somewhere else each time.
func _day() -> void:
	_ms.clear()
	_gpu.clear()
	_logic.clear()
	_draw.clear()
	_sched = _main_thread()
	var began := Time.get_ticks_msec()
	var hours := [40.0, 330.0, 700.0, 860.0, 960.0]
	for h: float in hours:
		if fposmod(float((ranch.get("_world") as Object).call("elapsed")), 1200.0) < h:
			ranch.get("_world").call("set_elapsed", day * 1200.0 + h)
		for k: String in ["goal", "pony", "place"]:
			await _go(k)
	await _menus()
	doing = "to bed"
	await _clear()
	_quiet = 1.5
	ranch.call("sleep_till_dawn")
	await wait(1.0)
	_line()
	var m := _main_thread() - _sched
	var all := maxf(0.001, (Time.get_ticks_msec() - began) / 1000.0)
	_logic.sort()
	_draw.sort()
	if not _logic.is_empty():
		print("LONG_WHERE %d scripts50=%.1f scripts99=%.1f draw50=%.1f draw99=%.1f; main thread on a core %.0f%%, in line for one %.0f%%" % [day + 1,
			_logic[_logic.size() / 2], _logic[int(_logic.size() * 0.99)], _draw[_draw.size() / 2], _draw[int(_draw.size() * 0.99)], 100.0 * m.x / all, 100.0 * m.y / all])


func _spot(k: String) -> Vector3:
	var at := Vector3.INF
	if k == "goal":
		var g: Dictionary = ranch.call("current_objective")
		doing = "goal " + String(g.get("words", ""))
		var p: Array = ranch.call("_guide_place", g.get("goal", &"")) if g.get("goal", &"") != &"" else []
		if not p.is_empty() and p[0] is Vector3:
			at = p[0]
		elif not p.is_empty() and p[0] is Node3D and is_instance_valid(p[0]):
			at = (p[0] as Node3D).global_position
	elif k == "pony":
		var w: Node3D = ranch.call("_guide_wild_pony")
		doing = "a wild pony"
		if w != null:
			at = w.global_position
			doing = "wild " + String(w.get("pony_id") if w.get("pony_id") != null else w.name)
	if at == Vector3.INF or not at.is_finite():
		var c: Array = (load("res://world/rnl_layout.gd") as Script).get_script_constant_map()["REGION_CENTRES"].values()
		var r: Vector2 = c[randi() % c.size()]
		doing = "about %s" % r
		at = Vector3(r.x + randf_range(-30, 30), 0, r.y + randf_range(-30, 30))
	return at


func _go(k: String) -> void:
	await _clear()
	var at := _spot(k)
	var a := randf() * TAU
	var stand := at + Vector3(sin(a), 0, cos(a)) * 6.0
	if player.global_position.distance_to(at) > 12.0:
		_quiet = 1.2
		_jumped += 1
		ranch.call("_place_player", (ranch.call("_ground_point", stand) as Vector3) + Vector3(0, 0.3, 0), a)
	var secs := float(arg("secs", "6"))
	var t := 0.0
	var turn := 0.0
	var from := player.global_position
	while t < secs:
		var dt := get_process_delta_time()
		t += dt
		turn -= dt
		_e -= dt
		if Cinematic.is_playing():
			t -= dt * 0.7
		if turn < 0.0:
			turn = randf_range(0.3, 1.1)
			# Toward it, as a person does: not straight, and now and then not at all.
			var to := at - player.global_position
			var cam := get_viewport().get_camera_3d()
			if cam != null:
				var f := (-cam.global_basis.z * Vector3(1, 0, 1)).normalized()
				var w := Vector3(to.x, 0, to.z).normalized().rotated(Vector3.UP, randf_range(-0.8, 0.8))
				if randf() < 0.2:
					w = -w
				_axis(&"move_right", &"move_left", w.dot(f.cross(Vector3.UP)))
				_axis(&"move_forward", &"move_back", w.dot(f))
			if randf() < 0.25:
				Input.action_press(&"jump")
			else:
				Input.action_release(&"jump")
		if _e < 0.0:
			_e = randf_range(0.5, 1.6)
			await key(KEY_E)
		await get_tree().process_frame
	_stop()
	# (The factory and the jobs' rooms stand at -160: only below them has she fallen.)
	if player.global_position.y < -200.0 or player.global_position.y < -40.0 and not player.is_on_floor() and player.velocity.y < -20.0:
		print("LONG_BAD day %d: fell out of the world, %s" % [day + 1, doing])
	seen[k] = int(seen.get(k, 0)) + 1


## Whatever is open is shut, as a player shuts it; a scene has its end.
func _clear() -> void:
	_stop()
	var t := 0.0
	while t < 40.0 and (Cinematic.is_playing() or _menu() != "" or get_tree().paused):
		if not Cinematic.is_playing():
			await key(KEY_ESCAPE if randf() < 0.7 else KEY_E)
		t += 0.25
		await wait(0.25)
	if _menu() != "" or get_tree().paused:
		print("LONG_BAD day %d: '%s' would not shut in 40 s, %s" % [day + 1, _menu(), doing])
		get_tree().paused = false


func _menus() -> void:
	doing = "menus"
	for k: Key in [KEY_ESCAPE, KEY_TAB, KEY_M, KEY_J]:
		await _clear()
		await key(k)
		await wait(0.7)
		for a: Key in [KEY_DOWN, KEY_RIGHT, KEY_DOWN]:
			await key(a)
		await wait(0.3)
	await _clear()


func _stop() -> void:
	for a: StringName in [&"move_right", &"move_left", &"move_forward", &"move_back", &"jump"]:
		Input.action_release(a)


func _axis(pos: StringName, neg: StringName, k: float) -> void:
	if k >= 0.0:
		Input.action_release(neg)
		Input.action_press(pos, k)
	else:
		Input.action_release(pos)
		Input.action_press(neg, -k)


func _rss() -> float:
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	while f != null and not f.eof_reached():
		var l := f.get_line()
		if l.begins_with("VmRSS"):
			return l.get_slice(":", 1).strip_edges().to_float() / 1024.0
	return 0.0


func _line() -> void:
	var s := _ms.duplicate()
	s.sort()
	var g := _gpu.duplicate()
	g.sort()
	var n := s.size()
	if n == 0:
		return
	var over := [0, 0, 0]
	for v in s:
		over[0] += int(v > 33.4)
		over[1] += int(v > 50.0)
		over[2] += int(v > 100.0)
	print("LONG_DAY %d frames=%d median=%.1f p99=%.1f worst=%.0f over33=%d over50=%d over100=%d gpu50=%.1f gpu99=%.1f ram=%.0f video=%.0f tex=%.0f nodes=%d objects=%d" % [day + 1, n, s[n / 2], s[int(n * 0.99)], s[n - 1],
		over[0], over[1], over[2], g[n / 2], g[int(n * 0.99)], _rss(), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, get_tree().get_node_count(), int(Performance.get_monitor(Performance.OBJECT_COUNT))])
