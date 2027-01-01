extends GutTest
## People in the world (game/world/people.gd): the cast stands where SPOTS puts her, only
## the nearest one in reach is a TALK candidate, a conversation runs to its end through the
## talk box's signals, and what it does comes out as effects.

const PeopleScript := preload("res://world/people.gd")
const InteractionScript := preload("res://world/interaction.gd")

var _people: People
var _player: Node3D
var _flags := {}


func before_each() -> void:
	_flags = {}
	_player = Node3D.new()
	add_child_autofree(_player)
	_people = PeopleScript.new()
	_people.player = _player
	_people.context_provider = func() -> Dictionary:
		return {"chapter": 0, "path": "", "flags": _flags, "counts": {}, "name": "Juniper", "tumble": "Tumble"}
	_people.presence = func(id: StringName) -> bool: return id != &"static" and id != &"clover"
	add_child_autofree(_people)
	_people.effect.connect(func(kind: StringName, value: String) -> void:
		if kind == &"flag":
			_flags[value] = true)
	_people.populate()
	await wait_physics_frames(2)


func test_the_present_cast_stands_and_the_absent_do_not() -> void:
	for id in [&"marigold", &"fennel", &"pip", &"bramble", &"tumble"]:
		assert_not_null(_people.npc(id), "%s stands" % id)
	assert_null(_people.npc(&"static"), "Static is only around on the Rescue path")
	var m := _people.npc(&"marigold")
	assert_almost_eq(m.global_position.x, PeopleScript.SPOTS[&"marigold"][0].x, 0.5)


func test_only_someone_in_reach_is_a_talk_candidate() -> void:
	var far := _people.candidates(Vector3(500, 0, 500))
	assert_eq(far.size(), 0)
	var at: Vector3 = PeopleScript.SPOTS[&"fennel"][0] + Vector3(1.0, 0, 0)
	var near := _people.candidates(at)
	assert_eq(near.size(), 1)
	assert_eq(int(near[0].kind), InteractionScript.Kind.TALK)
	assert_eq(String(near[0].subject), "Old Fennel")


func test_marigolds_arrival_runs_to_the_end_and_hands_over_the_scoop() -> void:
	assert_true(_people.talk("marigold"))
	assert_true(_people.is_talking())
	assert_true(_people.talk_box.is_open())
	var steps := 0
	while _people.is_talking() and steps < 40:
		if _people.runner.has_choices():
			_people.talk_box.chose.emit(0)
		else:
			_people.talk_box.advanced.emit()
		steps += 1
	assert_false(_people.is_talking(), "the conversation ended")
	assert_false(_people.talk_box.is_open(), "and the bubble closed")
	assert_true(_flags.get("has_scoop", false), "she set the has_scoop flag")
	assert_true(_people.library.seen.has("marigold_arrival"), "and it is not offered again")


func test_a_character_with_nothing_new_still_has_a_bark() -> void:
	_people.library.mark_seen(&"marigold_arrival")
	_flags["has_scoop"] = true
	assert_false(_people.has_news(&"marigold"))
	assert_true(_people.talk("marigold"), "a bark is still something to say")


## PLAYTEST 2026-11-10 ITEM 37: "Talk to Tumble" was offered when she had no line, and E did
## nothing. Someone with nothing to say is not a candidate; with a line, she is again.
func test_someone_with_nothing_to_say_is_not_offered() -> void:
	var at: Vector3 = PeopleScript.SPOTS[&"fennel"][0] + Vector3(1.0, 0, 0)
	assert_eq(_people.candidates(at).size(), 1, "Fennel is offered with her lines in the library")
	var kept := _people.library.all.duplicate()
	_people.library.all = _people.library.all.filter(func(d: Dialogue) -> bool: return d.speaker != &"fennel")
	assert_eq(_people.candidates(at).size(), 0, "nothing to say: no prompt")
	assert_false(_people.talk("fennel"), "and talk() would have refused, which is the bug")
	_people.library.all = kept


## Playtest 2026-12-07 item 25: "it could also be more obvious whos a townpony to talk to vs
## a drifter". Near her, a townspony with nothing new wears the talk cue; far off she does
## not; with news, the gold "!" shows instead.
func test_a_townspony_near_the_player_wears_the_talk_cue() -> void:
	var m := _people.npc(&"marigold")
	_player.global_position = m.global_position + Vector3(PeopleScript.TALK_CUE_M + 20.0, 0, 0)
	await wait_seconds(0.35)
	assert_true(_people.shows_news(&"marigold"), "her arrival is news")
	assert_false(_people.shows_talk_cue(&"marigold"), "the cue never beside the !")
	_people.library.mark_seen(&"marigold_arrival")
	_flags["has_scoop"] = true
	await wait_seconds(0.35)
	assert_false(_people.shows_talk_cue(&"marigold"), "far off: no cue")
	_player.global_position = m.global_position + Vector3(4.0, 0, 0)
	await wait_seconds(0.35)
	assert_false(_people.shows_news(&"marigold"))
	assert_true(_people.shows_talk_cue(&"marigold"), "near: someone to talk to")


func test_the_talk_cue_draws_a_real_icon() -> void:
	var marker: Node3D = PeopleScript.talk_marker()
	autofree(marker)
	var mi := marker.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var img: Image = (mi.material_override as ShaderMaterial).get_shader_parameter(&"tex").get_image()
	assert_gt(img.get_pixel(img.get_width() / 2, img.get_height() / 2 - 8).a, 0.5,
		"talk_bare.svg loaded, not the blank fallback")


## OVERHAUL M2: a conversation heard once is not news, even one that can be heard again.
func test_a_heard_conversation_is_not_news() -> void:
	var lib := TalkLibrary.new()
	var d := Dialogue.new()
	d.id = &"repeatable_hint"
	d.speaker = &"fennel"
	d.once = false
	lib.all.append(d)
	assert_true(lib.has_news(&"fennel", {}), "unheard: news")
	lib.mark_seen(&"repeatable_hint")
	assert_false(lib.has_news(&"fennel", {}), "heard: no longer news")
	assert_eq(lib.pick(&"fennel", {}), d, "but she still says it when asked")


## Review, 2026-12-31: Tumble at 1.1 m had E, and Marigold at 1.8 m could not be spoken to.
func test_who_lives_here_comes_before_tumble() -> void:
	var m := _people.npc(&"marigold")
	var t := _people.npc(&"tumble")
	_player.global_position = m.global_position + Vector3(1.8, 0, 0)
	t.global_position = _player.global_position + Vector3(1.1, 0, 0)
	_flags["invited"] = true
	assert_true(_people.has_news(&"tumble"))
	var got := _people.candidates(_player.global_position)
	assert_eq(got.size(), 1)
	assert_eq(String(got[0].subject), "Marigold Mayfair")
	m.global_position += Vector3(-20, 0, 0)
	got = _people.candidates(_player.global_position)
	assert_eq(got.size(), 1)
	assert_eq(String(got[0].subject), "Tumble", "with nobody else there she is offered")


## Her "!" only where E is hers.
func test_no_mark_where_e_is_taken() -> void:
	var t := _people.npc(&"tumble")
	_flags["invited"] = true
	_player.global_position = t.global_position + Vector3(1.1, 0, 0)
	_people.candidates(_player.global_position)
	await wait_seconds(0.5)
	assert_true(_people.shows_news(&"tumble"))
	_people.e_taken = true
	await wait_seconds(0.5)
	assert_false(_people.shows_news(&"tumble"))
