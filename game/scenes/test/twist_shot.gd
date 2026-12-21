extends SceneTree
## The Day 4 dawn cart (playtest 2026-12-20 C5), played as in the game: stills every 0.75 s.
const Boot := preload("res://scenes/test/ps_boot.gd")
const OUT := "/home/admin/Documents/filly-rancher/playtest/2026-12-20/twist"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	var gs: Object = ranch.get("_game_state")
	# No Mayor's welcome first (fb-intro): it would play over the cart.
	gs.get("story").call("set_flag", "intro_mayor")
	await Boot.frames(self, 60)
	while Cinematic.shared(self).playing:
		await process_frame
	var data: PonyData = load("res://data/ponies/caramel.tres")
	var inst := PonyInstance.new()
	inst.data_id = data.id
	gs.get("story").call("set_var", "first_placed", {"inst": inst.to_dict(), "cycle": 0, "family": "the Buttercups"})
	var world: Object = ranch.get("_world")
	world.call("set_elapsed", 3 * 1200.0 + 30.0)
	await Boot.frames(self, 90)
	print("TWIST cycle=%d" % int(world.call("cycle_index")))
	ranch.call("play_twist")
	for i in 15:
		await create_timer(0.75).timeout
		await Boot.shot(self, OUT, "t%02d" % i)
	print("TWIST_OK")
	quit(0)
