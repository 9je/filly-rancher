extends SceneTree
## THE FIRST TIME YOU DO EACH THING (lag 1A): opens every big menu, walks into the casino and out,
## and catches a pony, twice each, and prints the main thread's worst single frame of work for
## each, and how many render pipelines it had to build.   HITCH_TOUR_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
var _works: Array[float] = []
var _cpu := 0.0
var _last := 0
var _slow := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _cpu_ms() -> float:
	var f := FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ)
	return f.get_line().get_slice(" ", 0).to_float() / 1e6 if f != null else 0.0


func _tick() -> void:
	var c := _cpu_ms()
	var now := Time.get_ticks_usec()
	_works.append(c - _cpu)
	_slow = maxf(_slow, (now - _last) / 1000.0)
	_cpu = c
	_last = now


func _pipes() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)
		+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS))


func _time(what: String, act: Callable, frames: int) -> void:
	await process_frame
	_works.clear()
	_slow = 0.0
	var p := _pipes()
	act.call()
	for i in frames:
		await process_frame
	_works.sort()
	_works.reverse()
	print("HITCH_TOUR %-18s worst work %5.0f ms, next %4.0f %4.0f, worst frame %5.0f ms, built %d%s" % [what, _works[0], _works[1], _works[2],
		_slow, _pipes() - p, "  did " + BootClock.take() if BootClock.on else ""])


func _run() -> void:
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	(ranch.get("_world") as Object).call("set_elapsed", 300.0)
	ranch.get("_game_state").get("story").call("set_flag", "palace_open")
	Engine.max_fps = 60
	for i in 240:
		await process_frame
	process_frame.connect(_tick)
	await _time("standing", func() -> void: pass, 60)
	for turn in 2:
		var n := " #%d" % (turn + 1)
		for m: String in ["pause_menu", "market_menu", "depot_menu", "race_menu", "show_menu"]:
			var menu: Object = ranch.get(m)
			if menu == null:
				continue
			await _time(m + n, func() -> void: menu.call("open"), 30)
			if m == "pause_menu":
				for page in 6:
					await _time("  page %d%s" % [page, n], func() -> void: menu.call("open_page", page), 20)
			await _time("  close" + n, func() -> void: menu.call("close"), 20)
			paused = false
		await _time("into the casino" + n, func() -> void: ranch.call("enter_palace"), 150)
		for m: String in ["slots_menu", "wheel_menu", "blackjack_menu", "casino_menu", "prize_menu"]:
			var menu: Object = ranch.get(m)
			if menu == null:
				continue
			await _time(m + n, func() -> void: menu.call("open"), 30)
			await _time("  close" + n, func() -> void: menu.call("close"), 20)
			paused = false
		await _time("out again" + n, func() -> void: ranch.call("exit_palace"), 150)
		var beam: Object = ranch.get("player").find_child("MagicBeam", true, false)
		var herd: Array = ranch.get("spawner").call("get_spawned")
		var pony: Node3D = herd[turn]
		await _time("a catch" + n, func() -> void: beam.call("store_won", pony, beam.call("mint_for", pony)), 180)
	print("HITCH_TOUR_DONE")
	quit()
