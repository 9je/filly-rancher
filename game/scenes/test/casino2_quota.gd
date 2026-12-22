extends SceneTree
## N36: the Requisition in play: the morning's plaque, short at dusk with its call, and met.
const Boot := preload("res://scenes/test/laneb_boot.gd")
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	var r: Node = await Boot.boot(self)
	if r == null:
		print("INFO FAIL no ranch\nCASINO2_QUOTA_DONE")
		quit(1)
		return
	var gs: Node = r.get("_game_state")
	gs.story.set_flag("preview_end")
	gs.ledger.quota = 55
	gs.ledger.yield_this_period = 20.0
	var world: WorldState = r.get("_world")
	world.set_elapsed(1200.0 * 3.0 + 300.0)
	await create_timer(2.5).timeout
	await Boot.shot(self, out.path_join("a_day.png"), 2)
	world.set_elapsed(1200.0 * 3.0 + 655.0)
	gs.ledger.quota = 55
	gs.ledger.yield_this_period = 20.0
	await create_timer(7.5).timeout
	await Boot.shot(self, out.path_join("b_dusk.png"), 2)
	print("INFO ", r.get_node("HUD").call("debt_state"), " phase ", world.phase())
	gs.ledger.yield_this_period = 60.0
	await create_timer(2.0).timeout
	await Boot.shot(self, out.path_join("c_met.png"), 2)
	print("CASINO2_QUOTA_DONE")
	quit(0)
