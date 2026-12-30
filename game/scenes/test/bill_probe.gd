extends SceneTree
## A COLLECTION DAY, SHORT OF COLOR (ranch.gd run_collection_day, world/led_out.gd): two mornings of it, with one to take in
## the pens and with nopony. FILLY_MAYOR=kept|all (ps_boot.gd) has it on the Mayor's side.   BLP_DONE bad=<n>
const Boot := preload("res://scenes/test/ps_boot.gd")
const TrueSave := preload("res://scenes/test/true_save.gd")
var ranch: Node
var bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	bad += int(not good)
	print("BLP %s %s" % ["ok  " if good else "BAD ", what])


func _run() -> void:
	OS.set_environment("FILLY_LIVE", "1")
	ranch = await Boot.boot(self)
	var gs: Object = ranch.get("_game_state")
	var story: Object = ranch.call("get_story")
	for f: String in TrueSave.MET:
		story.call("set_flag", f)
	for s: Node in ranch.call("_plot_slots"):
		if s.call("get_built") == null:
			s.call("set_overgrown", false)
			s.call("build", load("res://data/plots/pen_grand.tres"))
			break
	ranch.get("_world").call("set_elapsed", 12.0 * 1200.0 + 300.0)
	ranch.get("_economy").call("grant", 5000)
	var all := OS.get_environment("FILLY_MAYOR") == "all"
	if not all:
		for id: StringName in [&"minuette", &"fluttershy"]:
			story.call("set_flag", "cine_" + String(id))
			TrueSave._put(ranch, gs, id, false)
	await _still(2.0)
	for turn in 2:
		var had := int(ranch.get("_economy").get("bits"))
		# The night before its dawn, and over into it, as the clock does it.
		var ledger: Object = gs.get("ledger")
		var day := int(ranch.get("_world").call("cycle_index"))
		while not bool(ledger.call("is_collection_day_due", day)) and day < 40:
			day += 1
		ranch.get("_world").call("set_elapsed", day * 1200.0 - 4.0)
		var films := 0
		var was := false
		for i in 60 * 60:
			await process_frame
			var now := Cinematic.is_playing()
			films += int(now and not was)
			was = now
		_ok(not Cinematic.is_playing() and not paused, "day %d: the morning goes on, films %d, card '%s'" % [day + 1, films, (ranch.call("current_objective") as Dictionary).get("words", "")])
		print("BLP bits %+d, balance %s, taken %s, in the pens %s, gone %d" % [int(ranch.get("_economy").get("bits")) - had, ledger.get("balance"), story.call("get_var", "taken_ids", []),
			ranch.call("_owned_named_ids"), (ranch.call("_gone_named_ids") as Array).size()])
		_ok((story.call("get_var", "taken_ids", []) as Array).size() == (0 if all else 1), "one with a name, once, if there is one")
		_ok(all or (ranch.call("_owned_named_ids") as Array).has(&"fluttershy"), "and never one with a story of her own")
	print("BLP_DONE bad=%d" % bad)
	quit()


func _still(secs: float) -> void:
	for i in int(secs * 60.0):
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await process_frame
