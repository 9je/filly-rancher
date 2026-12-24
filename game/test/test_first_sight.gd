extends GutTest
## THE FIRST SIGHT (world/first_sight.gd): who it is, and when the door is open.

const Sight := preload("res://world/first_sight.gd")


class FakeStory extends RefCounted:
	var vars := {}
	var flags := {}
	func get_var(k: String, d: Variant = null) -> Variant:
		return vars.get(k, d)
	func set_var(k: String, v: Variant) -> void:
		vars[k] = v
	func has_flag(k: String) -> bool:
		return flags.has(k)
	func set_flag(k: String, on := true) -> void:
		flags[k] = on


class FakeState extends RefCounted:
	var story := FakeStory.new()


class FakeRecital extends Node:
	var sent: Array = []
	func _sent() -> Array:
		return sent


class FakeRanch extends Node3D:
	var _game_state := FakeState.new()
	var r := FakeRecital.new()
	func recital() -> Node:
		return r


var ranch: FakeRanch
var sight: Node3D


func before_each() -> void:
	ranch = add_child_autofree(FakeRanch.new())
	ranch.add_child(ranch.r)
	sight = Sight.new()
	ranch.add_child(sight)
	sight.setup(ranch, null)


func test_the_last_one_with_a_name_goes_in_and_never_the_gray_one() -> void:
	ranch.r.sent = ["bonbon", "lyra"]
	assert_eq(sight.pick(), &"lyra")
	ranch._game_state.story.vars["first_placed"] = {"inst": {"data_id": "lyra"}}
	assert_eq(sight.pick(), &"bonbon")


func test_with_nopony_named_it_is_one_from_the_road_and_she_stays_the_same() -> void:
	assert_eq(sight.pick(), &"carrottop")
	ranch._game_state.story.vars["fs_her"] = "trixie"
	ranch.r.sent = ["lyra"]
	assert_eq(sight.pick(), &"trixie")


func test_not_before_day_nine_not_if_you_sent_nopony_and_only_once() -> void:
	sight._day = 8
	assert_false(sight.due(), "nopony sent")
	ranch._game_state.story.vars["sent_looks"] = [["ffffff", "000000"]]
	assert_true(sight.due())
	sight._day = 7
	assert_false(sight.due())
	sight._day = 9
	sight._done("heist")
	assert_false(sight.due())
	assert_eq(ranch._game_state.story.vars["reveal_route"], "heist")


class FakeWorks extends Node3D:
	const ORIGIN := Vector3(0, -160, 0)
	var inside := true


func test_go_out_is_only_said_in_there() -> void:
	var works: FakeWorks = add_child_autofree(FakeWorks.new())
	sight.works = works
	sight.step = Sight.SEEN
	assert_eq(sight.offer(Vector3(2.5, -157.1, 1.0)), "go out")
	works.inside = false
	sight.step = Sight.CHOSEN
	assert_eq(sight.offer(Vector3(-82, 3, -1)), "", "back in the valley")


## THE THREE WAYS (world/sight_ways.gd).
const Ways := preload("res://world/sight_ways.gd")


func test_a_lot_sent_is_a_guest_and_a_few_clues_and_few_sent_is_a_burglar() -> void:
	assert_eq(Ways.way(7, 8, 0), Ways.INVITED)
	assert_eq(Ways.way(7, 12, 7), Ways.INVITED, "a lot sent beats what was found out")
	assert_eq(Ways.way(7, 2, 2), Ways.BROKE_IN)
	assert_eq(Ways.way(7, 7, 4), Ways.BROKE_IN)
	assert_eq(Ways.way(7, 3, 3), "", "neither: not before Day 9")
	assert_eq(Ways.way(8, 3, 3), Ways.FOLLOWED)


func test_none_before_day_eight_and_nopony_is_left_out() -> void:
	for sent in 20:
		for clues in 8:
			assert_eq(Ways.way(6, sent, clues), "")
			assert_ne(Ways.way(10, sent, clues), "", "sent %d, clues %d" % [sent, clues])
			for was: String in [Ways.INVITED, Ways.BROKE_IN, Ways.FOLLOWED]:
				assert_eq(Ways.way(12, sent, clues, was), was, "only one a save")


func test_a_save_from_before_that_had_followed_her_still_does() -> void:
	sight._day = 9
	ranch._game_state.story.vars["fs_her"] = "lyra"
	for f in Ways.CLUES:
		ranch._game_state.story.set_flag(f)
	assert_eq(sight.kind(), Ways.FOLLOWED)


func test_the_clues_are_the_storys_own_flags() -> void:
	sight._day = 7
	for f in ["mail_done", "burp_done"]:
		ranch._game_state.story.set_flag(f)
	assert_eq(sight.kind(), Ways.BROKE_IN)
