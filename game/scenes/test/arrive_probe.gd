extends SceneTree
## WHO MAKES THE STUTTER AT DUSK AND DAWN (lag 1A). Jumps to nightfall, then to dawn, and for 14 s
## after each prints every frame over 35 ms: how it splits (script+physics vs drawing) and which
## ponies, people or props joined the tree in it or the frame before.   ARRIVE_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
var fresh: Array[String] = []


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
	for i in 120:
		await process_frame
	for jump: Array in [["night", 760.0], ["dawn", 480.0]]:
		ranch.call("advance_world", jump[1])
		var t0 := Time.get_ticks_msec()
		var last := Time.get_ticks_usec()
		var prev: Array[String] = []
		var n := 0
		var bad := 0
		while Time.get_ticks_msec() - t0 < 14000:
			await process_frame
			var now := Time.get_ticks_usec()
			var ms := (now - last) / 1000.0
			last = now
			n += 1
			if ms > 35.0:
				bad += 1
				var who := {}
				for s in prev + fresh:
					var k: String = s.get_slice(":", 1) if ":" in s else s
					who[k] = int(who.get(k, 0)) + 1
				print("ARRIVE %s +%.1fs %.0f ms script=%.0f phys=%.0f pipes=%d new=%s" % [jump[0], (Time.get_ticks_msec() - t0) / 1000.0, ms,
					Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
					int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)),
					str(who).left(260)])
			prev = fresh.duplicate()
			fresh.clear()
		print("ARRIVE %s frames=%d over35=%d" % [jump[0], n, bad])
	print("ARRIVE_DONE")
	quit()
