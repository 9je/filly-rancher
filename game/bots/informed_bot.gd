extends "res://test_input/playthrough_input.gd"
## THE OPTIMIZER and THE SPEEDRUNNER (OVERHAUL.md 4b). Both are the real-input playthrough brain
## (every action an InputEvent), which knows the game the way a player on a second run does.
##
##   --mode=optimizer    wins as fast and safely as it can with no attachment to anything: it
##                       skims every line (reads at 400 characters a second), takes the
##                       Factory's contract, delivers whatever pays. Its log is the dominant
##                       strategy: if it is a short repetitive loop, the economy is broken.
##   --mode=speedrunner  the same brain racing for the quickest ending, after first trying the
##                       known sequence breaks (bots/speedrun_skips.gd, from docs/GAME_BIBLE.md).
##
##   ... -s res://bots/informed_bot.gd -- --mode=optimizer --minutes=90 [--ending=gray_gold]
##
## --minutes here is a time limit, not a pacing run. Prints PLAYTHROUGH_OK / PLAYTHROUGH_FAILED
## with the game time, the day reached and the session log's totals.

var mode := "optimizer"
var _limit_min := 90.0


func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="):
			mode = a.substr(7)
		elif a.begins_with("--minutes="):
			_limit_min = float(a.substr(10))
	# The factory path is the "efficient, rewarding" one in the brief; the speedrunner's default
	# is the same until the bible names a quicker ending.
	want = "gray_gold"
	super()
	minutes = 0.0
	_deadline_s = _limit_min * 60.0
	read_cps = 400.0


func _summary() -> String:
	var day := -1
	if ranch != null and is_instance_valid(ranch):
		var w: Object = ranch.get("_world")
		if w != null:
			day = int(w.call("cycle_index")) + 1
	return "%s\nINFORMED_BOT mode=%s day_reached=%d" % [super(), mode, day]


# --- the week (OVERHAUL M3) --------------------------------------------------------------
## A player on a second run sleeps once the day's Requisition is met: the week is seven days,
## and the bot must reach day 7 to prove the economy (OVERHAUL.md M3). Real input: it walks to
## the farmhouse door and presses E on the sleep prompt.
var _slept_cycle := -1


func _path_work() -> bool:
	if await _sleep_if_met():
		return true
	if await _deliver_colour():
		return true
	return await super()


var _colour_rest_until := 0.0


## SHORT ON THE DAY: send the most colourful (OVERHAUL M3). An optimizer gives whatever counts
## most toward the Requisition: Bloomed Drifters, then named ponies, never a blank while those
## are in the pens.
func _deliver_colour() -> bool:
	if _t() < _colour_rest_until or _requisition_met() or _game_state_node() == null:
		return false
	var s := _story()
	if s == null or not s.has_flag("depot_explained"):
		return false
	var l: Object = _game_state_node().get("ledger")
	if l == null or int(l.get("quota")) <= 0:
		return false
	var coloured := 0
	for inst: PonyInstance in _all_penned():
		if not (inst.is_stock() and not inst.is_marked()):
			coloured += 1
	if coloured == 0:
		return false
	_say("short on the Requisition (%.0f/%d): delivers %d coloured" % [float(l.get("yield_this_period")),
		int(l.get("quota")), mini(coloured, 4)])
	var n := await _deliver(func(row: Dictionary) -> bool: return not bool(row.get("blank", false)),
		mini(coloured, 4))
	if n == 0:
		_colour_rest_until = _t() + 90.0
	return true


func _requisition_met() -> bool:
	if _game_state_node() == null:
		return false
	var l: Object = _game_state_node().get("ledger")
	var w: Object = ranch.get("_world")
	if l == null or w == null:
		return false
	var cycle: int = int(w.call("cycle_index"))
	# Day 1 asks nothing: sleep once the lessons have had a day's daylight.
	if int(l.get("quota")) <= 0:
		return cycle == 0 and int(w.call("phase")) >= WorldState.Phase.DUSK
	return float(l.get("yield_this_period")) + 0.001 >= float(l.get("quota"))


func _game_state_node() -> Node:
	return ranch.get("_game_state") if _ranch_ok() else null


func _sleep_if_met() -> bool:
	var w: Object = ranch.get("_world") if _ranch_ok() else null
	if w == null or int(w.call("cycle_index")) == _slept_cycle or not _requisition_met():
		return false
	var house: Node3D = ranch.get_node_or_null(^"Buildings/Farmhouse")
	if house == null:
		return false
	_say("the Requisition is met: walks home to sleep")
	# The door, where the sleep prompt is (ranch._door_gap): the front face, a little out.
	var door: Vector3 = house.global_position + house.global_transform.basis.z * (float(house.get("depth")) * 0.5 + 1.2)
	await _walk(door, 1.2, 90.0)
	for i in 3:
		var act: Dictionary = _interaction()
		if int(act.get("kind", -1)) == InteractionScript.Kind.SLEEP:
			var before: int = int(w.call("cycle_index"))
			await _press(&"interact")
			await _wait(6.0)
			if int(w.call("cycle_index")) > before:
				_slept_cycle = before
				_milestone("slept: day %d" % (before + 2))
				return true
		await _wait(1.0)
	_say("could not find the sleep prompt at the farmhouse ('%s')" % _prompt())
	_slept_cycle = int(w.call("cycle_index"))
	return true
