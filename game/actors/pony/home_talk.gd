extends RefCounted
## WHAT SHE SAYS WHEN YOU COME TO HER PEN (2026-12-22). A few ponies have a voice; each has two
## small everyday lines, and a third that is a little off, said on a later visit and only then.
## Takes: assets/audio/voice/proof/<id>/say_<the words>.wav (ui/bark.gd plays them).

const Bark := preload("res://ui/bark.gd")
const NEAR := 6.0
## She has to have been left alone this far off before a visit counts as a new one.
const AWAY := 11.0
const AGAIN_MS := 60000
## Between any two ponies: a full yard greets you one at a time.
const HUSH_MS := 9000

const LINES := {
	&"fluttershy": ["Oh, hello. Mind the ladybug.", "Shh. He's napping.", "The other yard's so quiet now."],
	&"trixie": ["Trixie noticed you FIRST.", "Autographs are free! Today!", "Do NOT mention the Ursa."],
	&"applejack": ["Howdy, neighbor!", "Need a hoof with them chores?", "Granny never trusted that sun."],
	&"rarity": ["Darling! Your mane. We'll talk.", "Hay again? How... rustic.", "Gray is NOT my color."],
	&"twilight": ["I made a checklist about you!", "Did I already say hello today?", "Nopony ever writes back."],
	&"pinkiepie": ["Hi! Hi! Hi! That's three!", "I hid a cake. I forget where!", "Do gray ponies like parties?"],
	&"octavia": ["Mind the cello.", "I play until somepony cries.", "The recital was canceled."],
	&"rainbowdash": ["Timed you. You're slow.", "Naps are training.", "Nopony's up there today."],
	&"derpyhooves": ["I brought your mail! It's wet.", "My left eye says hi!", "I can't find their house."],
	&"maudpie": ["Hello. I was watching gravel.", "I'm having so much fun.", "Rocks don't leave."],
}
## What some of them say of it instead, the fourth time, once an Ursa has been to town (world/ursa_night.gd).
const TOLD := {
	&"trixie": "Trixie said MINOR. Minor!", &"applejack": "It hugged our water tower!", &"rarity": "Such sparkle! Such drool.",
	&"twilight": "It only wanted its milk.", &"pinkiepie": "It needs a BIGGER cake!", &"fluttershy": "I hope she sleeps through now.",
	&"rainbowdash": "I could've outrun it. Asleep.", &"derpyhooves": "I flew into its foot!", &"maudpie": "It stepped on a rock. I saw.",
}
static var ursa := false
## The face each line is said with.
const LOOKS := [&"happy", &"happy", &"worried"]

static var _hush_until := 0
static var _visits := {}


static func has_lines(id: StringName) -> bool:
	return LINES.has(id)


## Which line the nth visit gets: the everyday two, then the odd one, then mostly everyday.
static func pick(n: int) -> int:
	return [0, 1, 2, 0, 1][n % 5]


## Asked a few times a second for a penned pony. `gone` is whether you have been away from her
## since she last spoke; returns what it is now.
static func tick(pony: Node3D, id: StringName, dist: float, gone: bool, last_ms: int) -> bool:
	if dist > AWAY:
		return true
	var now := Time.get_ticks_msec()
	if not gone or dist > NEAR or now < _hush_until or (last_ms > 0 and now - last_ms < AGAIN_MS) \
			or Cinematic.is_playing():
		return gone
	_word(pony, id)
	return false


## You said hi (E at her fence): her next line, now. False for a pony with none.
static func answer(pony: Node3D, id: StringName) -> bool:
	if not LINES.has(id) or Cinematic.is_playing():
		return false
	_word(pony, id)
	return true


static func _word(pony: Node3D, id: StringName) -> void:
	var n := int(_visits.get(id, 0))
	_visits[id] = n + 1
	_hush_until = Time.get_ticks_msec() + HUSH_MS
	var i := pick(n)
	Bark.pop(pony, TOLD[id] if ursa and n % 5 == 3 and TOLD.has(id) else LINES[id][i], 3.0)
	if pony.has_method("show_face"):
		pony.call("show_face", LOOKS[i], 3.2, false)
