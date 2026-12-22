extends SceneTree
## What each part of the world costs in FRAME TIME (the GPU needs ~1.3 ms, so with vsync off this
## is the CPU). Each part is hidden in turn, three rounds interleaved with the full scene so
## drift cancels. HIDE part=<> ms=<saved> draws=<saved>    HIDE_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const PARTS := ["Rnl/Backdrop", "Rnl/Props", "Rnl/Ground", "Buildings", "ValleyFrame", "People", "Spawner"]


func _initialize() -> void:
	_run.call_deferred()


func _ms(n: int) -> Array:
	await Boot.frames(self, 4)
	var a: Array[float] = []
	var t := Time.get_ticks_usec()
	for i in n:
		await process_frame
		var u := Time.get_ticks_usec()
		a.append((u - t) / 1000.0)
		t = u
	a.sort()
	return [a[n / 2], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	paused = false
	await Boot.frames(self, 200)
	var saved := {}
	for r in 3:
		for p: String in PARTS:
			var n := ranch.get_node_or_null(NodePath(p)) as Node3D
			if n == null:
				continue
			var on: Array = await _ms(60)
			n.visible = false
			var off: Array = await _ms(60)
			n.visible = true
			var s: Array = saved.get_or_add(p, [])
			s.append([on[0] - off[0], on[1] - off[1], on[0]])
	for p: String in saved:
		var s: Array = saved[p]
		s.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		print("HIDE part=%s ms=%.2f (%.2f..%.2f) draws=%d full=%.2f" % [p, s[1][0], s[0][0], s[2][0], s[1][1], s[1][2]])
	print("HIDE_DONE")
	quit(0)
