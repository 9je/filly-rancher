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
	for f: StringName in [&"at_a_game", &"mid_story"]:
		if ranch.has_method(f) and bool(ranch.call(f)):
			return true
	var strays: Variant = ranch.get("_strays")
	# (strays.gd: BUSY 2, LEAD 3, DOOR 4: a small one is following you home.)
	return is_instance_valid(strays) and int((strays as Node).get("state")) in [2, 3, 4]
