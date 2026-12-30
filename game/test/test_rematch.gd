extends GutTest
## ONCE MORE (world/rematch.gd): who comes out, when, and what a round is worth.

const Rematch := preload("res://world/rematch.gd")


class FakeStory extends RefCounted:
	var v := {}
	func get_var(k: String, d: Variant = null) -> Variant: return v.get(k, d)
	func set_var(k: String, x: Variant) -> void: v[k] = x


class FakeHer extends Node3D:
	var data: PonyData
	func get_data() -> PonyData: return data
	func is_held() -> bool: return false
	func is_following() -> bool: return false


class FakeInst extends RefCounted:
	var uid: StringName


class FakePen extends Node3D:
	var them := {}
	func ponies() -> Array:
		return them.keys().map(func(k: StringName) -> FakeInst:
			var i := FakeInst.new()
			i.uid = k
			return i)
	func body_for(uid: StringName) -> Node3D: return them[uid]


class FakeSlot extends Node:
	var pen: Node3D
	func get_built() -> Node3D: return pen


class FakeRanch extends Node3D:
	var slot := FakeSlot.new()
	var story := FakeStory.new()
	func _plot_slots() -> Array: return [slot]
	func get_story() -> Object: return story
	func mid_story() -> bool: return false
	func _exit_tree() -> void: slot.free()


var ranch: FakeRanch
var r: Node3D


func before_each() -> void:
	ranch = FakeRanch.new()
	add_child_autofree(ranch)
	var pen := FakePen.new()
	ranch.slot.pen = pen
	ranch.add_child(pen)
	for id: StringName in [&"lyra", &"scootaloo", &"berrypunch"]:
		var h := FakeHer.new()
		h.data = load("res://data/ponies/%s.tres" % id)
		pen.add_child(h)
		pen.them[id] = h
	r = Rematch.new()
	ranch.add_child(r)
	r.call("setup", ranch, ranch)
	r.set("_phase", 1)


func test_a_clean_round_is_three_and_a_helped_one_is_one() -> void:
	assert_eq(Rematch.stars_for(0, false), 3)
	assert_eq(Rematch.stars_for(1, false), 2)
	assert_eq(Rematch.stars_for(2, false), 2)
	assert_eq(Rematch.stars_for(3, false), 1)
	assert_eq(Rematch.stars_for(0, true), 1)
	for n in 3:
		assert_gt(Rematch.PAYS[n + 1], Rematch.PAYS[n])


func test_not_on_the_day_she_moved_in() -> void:
	assert_eq(r.call("pick", 4), &"", "all three are new today")
	assert_ne(r.call("pick", 5), &"", "and by tomorrow they are not")


func test_the_fewest_stars_come_first_and_everypony_rests() -> void:
	r.call("pick", 2)
	ranch.story.v["rm_stars_lyra"] = 3
	ranch.story.v["rm_stars_scootaloo"] = 1
	assert_eq(r.call("pick", 6), &"berrypunch")
	ranch.story.v["rm_day_berrypunch"] = 5
	assert_eq(r.call("pick", 6), &"scootaloo", "Berry Punch had hers yesterday")
	ranch.story.v["rm_day_scootaloo"] = 6
	assert_eq(r.call("pick", 6), &"lyra")


func test_one_who_is_away_in_a_story_is_not_out_twice() -> void:
	r.call("pick", 2)
	for h: Node3D in (ranch.slot.pen as FakePen).them.values():
		StageActor.put_away(h)
	assert_eq(r.call("pick", 6), &"")


func test_one_you_sent_is_never_out_there() -> void:
	r.call("pick", 2)
	(ranch.slot.pen as FakePen).them.erase(&"berrypunch")
	for day in range(5, 12):
		assert_ne(r.call("pick", day), &"berrypunch")
	assert_eq((r.call("_in_pen", &"berrypunch") as Array).size(), 0)


func test_with_few_left_to_win_more_of_yours_come_out() -> void:
	assert_eq(Rematch.in_a_day(20), 2)
	assert_eq(Rematch.in_a_day(5), 2)
	assert_eq(Rematch.in_a_day(3), 4)
	assert_eq(Rematch.in_a_day(0), 5)


func test_one_you_went_past_makes_room_but_the_last_one_waits() -> void:
	r.set("out_today", 1)
	assert_false(r.call("passed_by"))
	r.set("_alone", 200.0)
	assert_true(r.call("passed_by"))
	r.set("out_today", Rematch.AT_MOST)
	assert_false(r.call("passed_by"))
