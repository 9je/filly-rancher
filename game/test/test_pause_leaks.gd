extends GutTest
## NOTHING RUNS ON UNDER THE PAUSE MENU (docs/REPEATS.md 11). Two mistakes let it, and both came back with every new story: a create_timer() that is
## not told `false` runs through a pause, and so does a loop that awaits frames (the tree's frames go on when the tree is paused; what is written in
## the loop counts on, and moves things). Tell the timer `false`; in the loop: `if get_tree().paused: continue`.
## Each list is how many a file may have, and why. One more than that fails; fewer too, so that a file set right comes off its list.

const DIRS := ["world", "encounters", "char_games", "ui"]

## create_timer( without `false`.
const TIMERS := {
	# Waits before the game runs, or for a frame's room while it loads: not a thing that is seen to happen.
	"ui/update_card.gd": 2, "world/stamp_baker.gd": 2,
	# KNOWN, each with whoever has the file (2026-12-31): to be set right there.
	"world/barrels.gd": 1, "world/smash.gd": 1, "world/pen.gd": 1, "world/tumble_tag.gd": 1,
	"world/apple_hay.gd": 1, "world/apple_story.gd": 1, "world/cloud_stations.gd": 2, "world/cloud_shift.gd": 2,
	"char_games/minuette.gd": 1, "char_games/derpyhooves.gd": 1, "char_games/rainbowdash.gd": 1, "char_games/rarity.gd": 2, "char_games/tumble_helper.gd": 1,
	# Three that must run on: your eyes opening behind the new day's card, the counter that closes itself, the camera's wait for the toasts.
	"world/ranch.gd": 3,
}

## Loops that await frames and ask neither `paused` nor a process mode.
const LOOPS := {
	# They wait for a body, a file, a worker or a room to be ready, and move nothing.
	"world/apple_herd.gd": 1, "world/heist_board.gd": 1, "world/night_heist.gd": 2, "world/pinkie_day.gd": 1, "world/rainboom_day.gd": 1, "world/sky_events.gd": 1, "world/stamp_baker.gd": 2,
	"world/tea_morning.gd": 1, "world/vegas_finds.gd": 1, "ui/portrait_baker.gd": 1, "world/the_fall.gd": 2, "world/beach_boat.gd": 3,
	# They put a set up a piece a frame.
	"world/caves_roll.gd": 2, "world/caves_run.gd": 2, "world/everfree_story.gd": 1, "world/gala_sitting.gd": 1, "world/gala_smooze.gd": 2, "ui/settings_menu.gd": 2,
	"char_games/pinkiepie.gd": 1, "encounters/visits/_pen_setup.gd": 2, "world/cloud_ball.gd": 4,
	# They wait for what stands still itself: a talk's end, a place she walks to, a carry of the tide, a guide's walk, a dream's own clock.
	"world/factory_run.gd": 2, "world/sight_invited.gd": 1, "world/beach_story.gd": 1, "world/gala_story.gd": 1, "ui/dream.gd": 1,
	# Loading, the door's black, and the checks that the ranch runs on itself.
	"world/ranch.gd": 29,
	# KNOWN, each with whoever has the file (2026-12-31).
	"world/apple_fun.gd": 4, "world/apple_station.gd": 3, "world/apple_story.gd": 2, "world/apple_hay.gd": 1,
}


static func timers_in(src: String) -> int:
	var n := 0
	for l: String in src.split("\n"):
		var at := l.find("create_timer(")
		if at < 0 or l.strip_edges().begins_with("#"):
			continue
		var depth := 1
		var i := at + 13
		var told := ""
		while i < l.length() and depth > 0:
			var c := l[i]
			depth += 1 if c in "([{" else -1 if c in ")]}" else 0
			if c == "," and depth == 1:
				told = l.substr(i + 1).strip_edges()
			i += 1
		if told == "" or told.begins_with("true"):
			n += 1
	return n


static func _deep(l: String) -> int:
	return l.length() - l.lstrip("\t").length()


static func loops_in(src: String) -> int:
	var lines := src.split("\n")
	var n := 0
	for i in lines.size():
		var l := lines[i]
		if not ("process_frame" in l or "physics_frame" in l) or not "await " in l or l.strip_edges().begins_with("#"):
			continue
		# The loop it stands in, if any.
		var deep := _deep(l)
		var head := -1
		var j := i
		while j > 0 and head < 0 and deep > 0:
			j -= 1
			var s := lines[j].strip_edges()
			if s == "" or _deep(lines[j]) >= deep:
				continue
			deep = _deep(lines[j])
			if s.begins_with("while ") or s.begins_with("for "):
				head = j
			elif s.begins_with("func ") or s.begins_with("static func "):
				break
		if head < 0:
			continue
		var body := lines[head]
		j = head + 1
		while j < lines.size() and (lines[j].strip_edges() == "" or _deep(lines[j]) > _deep(lines[head])):
			body += "\n" + lines[j]
			j += 1
		if not "paused" in body and not "process_mode" in body and not "Cinematic.held" in body:
			n += 1
	return n


func _files(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f: String in DirAccess.get_files_at("res://" + dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for d: String in DirAccess.get_directories_at("res://" + dir):
		out.append_array(_files(dir + "/" + d))
	return out


func _check(count: Callable, may: Dictionary, what: String) -> void:
	var seen := {}
	for dir: String in DIRS:
		for f: String in _files(dir):
			var n := int(count.call(FileAccess.get_file_as_string("res://" + f)))
			if n > 0:
				seen[f] = n
	assert_gt(seen.size(), 0, "it finds them at all")
	for f: String in seen:
		assert_lte(int(seen[f]), int(may.get(f, 0)), "%s: %s" % [f, what])
	for f: String in may:
		assert_eq(int(seen.get(f, 0)), int(may[f]), "%s has fewer now: set its number in this list right" % f)


func test_timers_stand_still_under_a_pause() -> void:
	_check(timers_in, TIMERS, "create_timer(x) runs on under the pause menu: create_timer(x, false)")


func test_loops_stand_still_under_a_pause() -> void:
	_check(loops_in, LOOPS, "a loop that awaits frames runs on under the pause menu: if get_tree().paused: continue")


func test_it_knows_one_when_it_sees_one() -> void:
	assert_eq(timers_in("\tawait get_tree().create_timer(maxf(0.1, a)).timeout"), 1)
	assert_eq(timers_in("\tawait get_tree().create_timer(maxf(0.1, a), false).timeout"), 0)
	assert_eq(timers_in("\tawait get_tree().create_timer(1.0, true).timeout"), 1)
	assert_eq(loops_in("func a():\n\twhile t < 1.0:\n\t\tawait get_tree().process_frame\n\t\tt += 1.0"), 1)
	assert_eq(loops_in("func a():\n\twhile t < 1.0:\n\t\tawait get_tree().process_frame\n\t\tif get_tree().paused:\n\t\t\tcontinue"), 0)
	assert_eq(loops_in("func a():\n\tfor i in 3:\n\t\tpass\n\tawait get_tree().process_frame"), 0)
