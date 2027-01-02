extends RefCounted
## SOMEPONY WITH AN ERRAND CALLS TO YOU: twice, and then she waits. Never over somepony else's game, story or the little
## one at your heels. (Owner 2026-12-26: "Applejack wouldn't shut up during fluttershy move the bunnies part": nine of
## them called every 11 s for as long as you were within 20 m, whatever you were in the middle of.)

const TIMES := 2
## Gone this long since her last word, she may ask again.
const AGAIN_AFTER := 150.0
const SAID := &"calls_said"
const LAST := &"calls_last"


## Ask when she is due; a yes counts as said.
static func may(ranch: Node, her: Node) -> bool:
	if her == null or busy(ranch):
		return false
	var now := Time.get_ticks_msec() * 0.001
	var said := int(her.get_meta(SAID, 0))
	if said > 0 and now - float(her.get_meta(LAST, 0.0)) > AGAIN_AFTER:
		said = 0
	if said >= TIMES:
		return false
	her.set_meta(SAID, said + 1)
	her.set_meta(LAST, now)
	return true


static func busy(ranch: Node) -> bool:
	if ranch == null:
		return false
	# (Nor in the pause after the last thing: "My pigs are out!" in the very frame Fluttershy's bunnies were home. Played 2027-01-02.)
	if ranch.has_method(&"room_since") and not bool(ranch.call(&"room_since")):
		return true
	for f: StringName in [&"at_a_game", &"mid_story"]:
		if ranch.has_method(f) and bool(ranch.call(f)):
			return true
	return with_the_bunnies(ranch)


## THE BUNNIES PART IS ALL OF IT (played 2027-01-02: "My pigs are out!" as you came up to the blanket with one at your heels, and again
## over "There, there. All safe."). Only the last walk home counted, and the note is about fetching them. So: a small one behind you,
## one you are creeping up to, all of them home and she about to tell you, or the walk to her house.
const CREEPING := 9.0
const BY_HER := 30.0


static func with_the_bunnies(ranch: Node) -> bool:
	var strays: Variant = ranch.get("_strays")
	if not is_instance_valid(strays):
		return false
	# (strays.gd: READY 1, BUSY 2, LEAD 3, DOOR 4)
	var state := int((strays as Node).get("state"))
	if state in [2, 3, 4]:
		return true
	if state != 1:
		return false
	var line: Variant = (strays as Node).get("line")
	if line is Array and not (line as Array).is_empty():
		return true
	var told: Variant = (strays as Node).get("_told_t")
	if told != null and float(told) >= 0.0:
		return true
	var you: Variant = ranch.get("player")
	# (Told, and about to set out: "My pigs are out!" was the first thing said after "They're all from the same home.")
	if is_instance_valid(you) and you is Node3D and (strays as Node).has_method("camp_at") and not bool((strays as Node).call("down")) and bool((strays as Node).call("_flag", "stray_told")) \
			and (you as Node3D).global_position.distance_to((strays as Node).call("camp_at")) < BY_HER:
		return true
	var loose: Variant = (strays as Node).get("strays")
	if not loose is Dictionary or not is_instance_valid(you) or not you is Node3D:
		return false
	for s: Variant in (loose as Dictionary).values():
		if not is_instance_valid(s):
			continue
		var d := ((s.get("at") as Vector3) - (you as Node3D).global_position) * Vector3(1, 0, 1)
		# (Only those still out, or on their way to you: WILD 0, COMING 1.)
		if int(s.get("mode")) in [0, 1] and d.length() < CREEPING:
			return true
	return false
