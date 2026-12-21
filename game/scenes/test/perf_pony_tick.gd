extends SceneTree
## Where a pony's physics tick goes (lag work 2026-12-21). Prints PTICK lines, PTICK_DONE.
const Boot := preload("res://scenes/test/ps_boot.gd")
const PonyScript := preload("res://actors/pony/pony.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	while Cinematic.shared(self).playing:
		await process_frame
	Engine.max_fps = 20
	await Boot.frames(self, 60)
	var herd: Array = ranch.get("spawner").call("get_spawned")
	var tiers := {}
	for p in herd:
		var d: int = p.get("detail")
		tiers[d] = int(tiers.get(d, 0)) + 1
	print("PTICK herd=%d tiers=%s" % [herd.size(), tiers])
	PonyScript.PROF_ON = true
	var t0 := Time.get_ticks_msec()
	var f0 := Engine.get_physics_frames()
	while Time.get_ticks_msec() - t0 < 8000:
		await process_frame
	PonyScript.PROF_ON = false
	var ticks := float(Engine.get_physics_frames() - f0)
	var P: Array[float] = PonyScript.PROF
	var names := ["ran", "skipped", "head", "think", "body_space", "move_and_slide", "tail", "total"]
	print("PTICK physics_ticks=%d ran=%d skipped=%d" % [ticks, P[0], P[1]])
	for i in range(2, 8):
		print("PTICK %s us_per_physics_tick=%.0f us_per_pony_run=%.1f" % [names[i], P[i] / ticks, P[i] / maxf(1.0, P[0])])
	print("PTICK_DONE")
	quit(0)
