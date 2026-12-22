extends SceneTree
## WHO MAKES THE STUTTER AT DUSK AND DAWN (lag 1A). Jumps to nightfall, then to dawn, and for 14 s
## after each prints every frame over 35 ms: how it splits (script+physics vs drawing) and which
## ponies, people or props joined the tree in it or the frame before.   ARRIVE_DONE
## With --boot-times also what each part of building a pony cost in that frame.
const Boot := preload("res://scenes/test/ps_boot.gd")
var fresh: Array[String] = []
var _drew := 0
var _draw_ms := 0.0


## What the main thread really worked, in ms: other programs on the PC do not count.
func _cpu_ms() -> float:
	var f := FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ)
	return f.get_line().get_slice(" ", 0).to_float() / 1e6 if f != null else 0.0


func _initialize() -> void:
	_run.call_deferred()


func _top(n: Node) -> String:
	var p := n
	while p.get_parent() != null and p.get_parent() != root and not (p is CharacterBody3D):
		p = p.get_parent()
	return "%s:%s" % [String(n.name).left(26), p.name] if p is CharacterBody3D else String(n.get_path()).right(60)


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	Engine.max_fps = 60
	node_added.connect(func(n: Node) -> void: fresh.append(_top(n)))
	RenderingServer.frame_pre_draw.connect(func() -> void: _drew = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _draw_ms = (Time.get_ticks_usec() - _drew) / 1000.0)
	for i in 120:
		await process_frame
	for jump: Array in [["night", 760.0], ["dawn", 480.0]]:
		ranch.call("advance_world", jump[1])
		var t0 := Time.get_ticks_msec()
		var cpu := _cpu_ms()
		var works: Array[float] = []
		var last := Time.get_ticks_usec()
		var prev: Array[String] = []
		var did := ""
		var n := 0
		var bad := 0
		while Time.get_ticks_msec() - t0 < 14000:
			await process_frame
			var now := Time.get_ticks_usec()
			var ms := (now - last) / 1000.0
			last = now
			var c := _cpu_ms()
			var work := c - cpu
			cpu = c
			works.append(work)
			n += 1
			var doing := BootClock.take()
			if ms > 35.0 or work > 25.0:
				bad += int(ms > 35.0)
				var who := {}
				for s in prev + fresh:
					var k: String = s.get_slice(":", 1) if ":" in s else s
					who[k] = int(who.get(k, 0)) + 1
				print("ARRIVE %s +%.1fs %.0f ms work=%.0f draw=%.0f script=%.0f phys=%.0f pipes=%d new=%s" % [jump[0], (Time.get_ticks_msec() - t0) / 1000.0, ms, work, _draw_ms,
					Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
					int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)),
					str(who).left(260)])
				if BootClock.on:
					print("ARRIVE    did [%s] the frame before [%s]" % [doing, did])
			did = doing
			prev = fresh.duplicate()
			fresh.clear()
		works.sort()
		works.reverse()
		print("ARRIVE %s frames=%d over35=%d work: middle %.1f, worst %s, over 20 ms %d, over 25 ms %d" % [jump[0], n, bad,
			works[works.size() / 2], str(works.slice(0, 12).map(func(w: float) -> int: return roundi(w))),
			works.filter(func(w: float) -> bool: return w > 20.0).size(), works.filter(func(w: float) -> bool: return w > 25.0).size()])
	print("ARRIVE_DONE")
	quit()
