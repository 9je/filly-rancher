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
