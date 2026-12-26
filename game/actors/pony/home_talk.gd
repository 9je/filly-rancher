extends RefCounted
## WHAT SHE SAYS WHEN YOU COME TO HER PEN (2026-12-22), and while you stay in it or walk with her behind you (2026-12-26, the
## owner: "Twilight is the only one who talks in the pen and lots of repeats dialogue"). Only a few ponies have a voice; every
## line here has a take, assets/audio/voice/proof/<id>/say_<the words>.wav (ui/bark.gd plays them), many first said elsewhere.
##
## Whose turn: of those with a voice who are near and calm, whoever has been quiet longest. Which line: the first of hers she has
## not said since she last ran out, everyday ones first, the odd one third; kept in the save (story var "pen_said").

const Bark := preload("res://ui/bark.gd")
const NEAR := 6.0
## She is heard from this far off while you stay about.
const HEAR := 9.0
## She has to have been left alone this far off before a visit counts as a new one.
const AWAY := 11.0
const AGAIN_MS := 60000
## Between any two ponies: a full yard greets you one at a time.
const HUSH_MS := 9000
## And once they have all said hello, one of them says something this often.
const IDLE_MS := 32000
## Somepony not heard from for this long has wandered off, or gone to sleep: nopony waits for her.
const LAPSED_MS := 1500

const LINES := {
	&"fluttershy": ["Oh, hello. Mind the ladybug.", "Shh. He's napping.", "The other yard's so quiet now.",
		"Oh, what a lovely home!", "There, there. All safe.", "Oh my..."],
	&"trixie": ["Trixie noticed you FIRST.", "Autographs are free! Today!", "Do NOT mention the Ursa.",
		"Trixie wins again!", "It always comes back. Mostly.", "That was a volunteer. Once.", "Trixie meant that."],
	&"applejack": ["Howdy, neighbor!", "Need a hoof with them chores?", "Granny never trusted that sun.",
		"Applebuck season!", "Don't let the pigs near it.", "Somepony'll want that back."],
	&"rarity": ["Darling! Your mane. We'll talk.", "Hay again? How... rustic.", "Gray is NOT my color.",
		"I've gone off pink.", "Your window was lit all night."],
	# (The owner, twice: she needs more of them. Thirteen new takes, 2026-12-26.)
	&"twilight": ["I made a checklist about you!", "The fence passed inspection.", "Nopony ever writes back.",
		"That cloud is four minutes late.", "I named a star after this pen!", "Did I already say hello today?",
		"I counted us. Then I recounted.", "Shh. I'm on the last chapter.", "Today I learned about gates.",
		"Is there a library in here? No?", "Stars come out at dusk!", "There's a form for goodbyes.",
		"I'm grading the sunset. B plus.", "I saved you the good quill.", "Hmm, not that one.",
		"Nopony's returned my book yet.", "My checklist has a checklist!", "I studied for this. Ask me!"],
	&"pinkiepie": ["Hi! Hi! Hi! That's three!", "I hid a cake. I forget where!", "Do gray ponies like parties?",
		"My tail likes you.", "Emergency cake!", "Can I blink now?", "Same time tomorrow?"],
	&"octavia": ["Mind the cello.", "I play until somepony cries.", "The recital was canceled.",
		"That hen is flat.", "They never miss an evening.", "I need a glass of water. Four."],
	&"rainbowdash": ["Timed you. You're slow.", "Naps are training.", "Nopony's up there today.",
		"Not bad. For a walker.", "What's the holdup?", "Wake me when you get here."],
	&"derpyhooves": ["I brought your mail! It's wet.", "My left eye says hi!", "I can't find their house.",
		"My other eye knows the way!", "Smells like cake!", "I check every house. Twice."],
	&"maudpie": ["Hello. I was watching gravel.", "I'm having so much fun.", "Rocks don't leave.",
		"Boulder approves.", "I have more rocks.", "This is not Boulder."],
}
## What some of them have to say besides, after the odd one, once an Ursa has been to town (world/ursa_night.gd). (No takes.)
const TOLD := {
	&"trixie": "Trixie said MINOR. Minor!", &"applejack": "It hugged our water tower!", &"rarity": "Such sparkle! Such drool.",
	&"twilight": "It only wanted its milk.", &"pinkiepie": "It needs a BIGGER cake!", &"fluttershy": "I hope she sleeps through now.",
	&"rainbowdash": "I could've outrun it. Asleep.", &"derpyhooves": "I flew into its foot!", &"maudpie": "It stepped on a rock. I saw.",
}
static var ursa := false
const ODD := 2
const BOOK := "pen_said"

## The ranch whose save keeps it (world/ranch.gd); without one it is only remembered while you play.
static var ranch: Node = null
static var _said := {}
static var _hush_until := 0
static var _idle_from := 0
## Pony (its instance id) -> when she was last near and calm, and in whose turn she last spoke.
static var _here := {}
static var _spoke := {}
static var _turn := 0
static var _clock: SceneTreeTimer = null


static func has_lines(id: StringName) -> bool:
	return LINES.has(id)


## Milliseconds of the game's own time.
static func now_ms() -> int:
	if _clock == null:
		_clock = (Engine.get_main_loop() as SceneTree).create_timer(1.0e8)
	return int((1.0e8 - _clock.time_left) * 1000.0)


static func forget() -> void:
	ranch = null
	_said = {}
	_hush_until = 0
	_idle_from = 0
	_here = {}
	_spoke = {}


## Everything she has to say, in the order she says it.
static func lines_of(id: StringName) -> Array:
	var all: Array = (LINES[id] as Array).duplicate()
	if ursa and TOLD.has(id):
		all.insert(ODD + 1, TOLD[id])
	return all


static func _book() -> Dictionary:
	var story: Object = ranch.call("get_story") if is_instance_valid(ranch) else null
	if story == null:
		return _said
	var b: Variant = story.call("get_var", BOOK, {})
	if not b is Dictionary:
		b = {}
	story.call("set_var", BOOK, b)
	return b


## The next of her lines: none twice until she has said them all.
static func next_line(id: StringName) -> String:
	var book := _book()
	var all := lines_of(id)
	var said: Array = book.get(String(id), []) if book.get(String(id), []) is Array else []
	var left := all.filter(func(t: String) -> bool: return not said.has(t))
	if left.is_empty():
		said = []
		left = all
	book[String(id)] = said + [left[0]]
	return left[0]


## Is there somepony near who has been quiet for longer than she has?
static func _hers(pony: Node3D, now: int) -> bool:
	var mine := int(_spoke.get(pony.get_instance_id(), 0))
	for other: int in _here:
		if now - int(_here[other]) < LAPSED_MS and int(_spoke.get(other, 0)) < mine and is_instance_id_valid(other):
			return false
	return true


## Asked a few times a second for a penned pony, or one who walks behind you. `gone` is whether you have been away from her
## since she last spoke; returns what it is now.
static func tick(pony: Node3D, id: StringName, dist: float, gone: bool, last_ms: int) -> bool:
	if dist > AWAY:
		_here.erase(pony.get_instance_id())
		return true
	var now := now_ms()
	if dist > (NEAR if gone else HEAR) or Cinematic.is_playing():
		return gone
	_here[pony.get_instance_id()] = now
	if now < _hush_until or Bark.talk_left() > 0.0 or (last_ms > 0 and now - last_ms < AGAIN_MS) \
			or (not gone and now < _idle_from) or not _hers(pony, now):
		return gone
	_word(pony, id)
	return false


## You said hi (E at her fence): her next line, now. False for a pony with none, or while another is talking.
static func answer(pony: Node3D, id: StringName) -> bool:
	if not LINES.has(id) or Cinematic.is_playing() or Bark.talk_left() > 0.0:
		return false
	_word(pony, id)
	return true


static func _word(pony: Node3D, id: StringName) -> void:
	var now := now_ms()
	_turn += 1
	_spoke[pony.get_instance_id()] = _turn
	_hush_until = now + HUSH_MS
	_idle_from = now + IDLE_MS
	var line := next_line(id)
	Bark.pop(pony, line, 3.0)
	if pony.has_method("show_face"):
		pony.call("show_face", &"worried" if line == LINES[id][ODD] else &"happy", 3.2, false)
