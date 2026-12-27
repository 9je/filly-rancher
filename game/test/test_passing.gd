extends GutTest
## PASSING BY (world/passing.gd): only on a long quiet walk, a thing of each a day, nopony you have sent or keep,
## nothing by a pony whose game would begin; and every one of them is over by itself, whatever you do.

const Passing := preload("res://world/passing.gd")


class FakeStory extends RefCounted:
	var v := {}
	func get_var(k: String, d: Variant = 0) -> Variant:
		return v.get(k, d)
	func set_var(k: String, x: Variant) -> void:
		v[k] = x


class FakeRanch extends Node3D:
	var free := true
	var sent: Array = []
	var kept: Array = []
	var paid := 0
	var story := FakeStory.new()
	var hunt: Variant = null
	func scene_free() -> bool: return free
	func mid_story() -> bool: return false
	func at_a_game() -> bool: return false
	func blocking_menu() -> String: return ""
	func get_story() -> Object: return story
	func _not_in_the_wild() -> Array: return sent
	func _owned_named_ids() -> Array: return kept
	func _pay_winnings(n: int) -> void: paid += n
	func _toast(_t: String) -> void: pass


class You extends CharacterBody3D:
	pass


var ranch: FakeRanch
var p: Node3D
var you: You


func before_each() -> void:
	ranch = add_child_autofree(FakeRanch.new())
	you = You.new()
	ranch.add_child(you)
	p = Passing.new()
	ranch.add_child(p)
	p.call("setup", ranch, you, func(_x: float, _z: float) -> float: return 0.0)
	p.set_process(false)
	you.velocity = Vector3(0, 0, -7)
	p.call("tick", 1, 1)


func _steps(secs: float) -> void:
	for i in int(secs * 20.0):
		p.call("_process", 0.05)
		if StringName(p.get("now")) == &"":
			return


func test_a_scene_or_a_game_keeps_it_away() -> void:
	ranch.free = false
	p.set("quiet", 90.0)
	p.call("_process", 0.1)
	assert_eq(float(p.get("quiet")), 0.0, "quiet is counted again from the end of it")
	assert_eq(StringName(p.get("now")), &"")


func test_nopony_you_sent_or_keep() -> void:
	for k: StringName in Passing.WHO:
		assert_true(p.call("may", k), "%s may come" % k)
		ranch.sent = [Passing.WHO[k]]
		assert_false(p.call("may", k), "%s was sent" % k)
		ranch.sent = []
		ranch.kept = [String(Passing.WHO[k])]
		assert_false(p.call("may", k), "%s is in your pens" % k)
		ranch.kept = []


func test_each_is_over_by_itself() -> void:
	for k: StringName in Passing.ALL:
		p.set("s", {})
		assert_true(p.call("begin", k), "%s begins" % k)
		_steps(60.0)
		assert_eq(StringName(p.get("now")), &"", "%s ends with you standing still" % k)


func test_a_thing_of_each_a_day() -> void:
	for i in Passing.ALL.size():
		p.set("s", {})
		var k: StringName = p.call("_pick")
		assert_ne(k, &"")
		p.call("begin", k)
		p.call("end")
	assert_eq(StringName(p.call("_pick")), &"", "all of them have been")
	p.call("tick", 1, 2)
	assert_ne(StringName(p.call("_pick")), &"", "a new day")


func test_the_muffin_pays_once() -> void:
	p.set("s", {})
	p.call("begin", &"muffin")
	var at: Vector3 = (p.get("s") as Dictionary).at
	for i in 60:
		p.call("_process", 0.05)
	assert_eq(ranch.paid, 0, "not from over there")
	you.global_position = at
	for i in 40:
		p.call("_process", 0.05)
	assert_eq(ranch.paid, 12)
	_steps(30.0)
	assert_eq(ranch.paid, 12)


func test_a_scene_cuts_it_short() -> void:
	p.call("begin", &"bunnies")
	p.call("end")
	assert_eq(StringName(p.get("now")), &"")
	assert_eq((p.get("s") as Dictionary).size(), 0)


## Run at her and she is quicker; stand and look at her and she gives in.
func test_the_hen_is_stared_at_not_caught() -> void:
	p.set("s", {})
	assert_true(p.call("begin", &"hen"))
	var s: Dictionary = p.get("s")
	for i in 60:
		you.global_position = (s.hen as Node3D).global_position + Vector3(0, 0, 1.5)
		p.call("_process", 0.05)
	assert_gt(int(s.bolts), 1, "she bolts")
	assert_eq(ranch.paid, 0)
	you.velocity = Vector3.ZERO
	var d := (s.hen as Node3D).global_position - you.global_position
	for i in 20:
		p.call("_process", 0.05)
	d = ((s.hen as Node3D).global_position - you.global_position) * Vector3(1, 0, 1)
	you.global_position = (s.hen as Node3D).global_position - d.normalized() * 8.0
	you.rotation.y = atan2(-d.x, -d.z)
	for i in 60:
		p.call("_process", 0.05)
	assert_eq(ranch.paid, 15)
	_steps(30.0)
	assert_eq(ranch.paid, 15, "once")


func test_one_sprite_is_four_and_then_none() -> void:
	p.set("s", {})
	p.call("begin", &"sprite")
	for i in 60:
		p.call("_process", 0.05)
	assert_eq(((p.get("s") as Dictionary).all as Array).size(), 1)
	for i in 130:
		p.call("_process", 0.05)
	assert_eq(((p.get("s") as Dictionary).all as Array).size(), 4)
	_steps(30.0)
	assert_eq(StringName(p.get("now")), &"")


## Day 9, all four of them in the pens: two of the seven still come, and the bunnies (2026-12-27: only the bunnies did).
func test_with_everypony_caught_something_still_crosses_the_road() -> void:
	for k: StringName in Passing.WHO:
		ranch.kept.append(String(Passing.WHO[k]))
	var came := 0
	for i in 5:
		p.set("s", {})
		var k: StringName = p.call("_pick")
		if k != &"":
			came += 1
			p.call("begin", k)
			p.call("end")
	assert_eq(came, 3)


## After dark: no pony is up, and nothing came by at all. Stars, three a night, and the sprite.
func test_at_night_stars_come_down_and_the_day_stays_home() -> void:
	p.call("tick", 3, 1)
	var came := []
	for i in 6:
		p.set("s", {})
		var k: StringName = p.call("_pick")
		if k == &"":
			continue
		came.append(k)
		p.call("begin", k)
		p.call("end")
	assert_eq(came.count(&"star"), 3)
	assert_eq(came.count(&"sprite"), 1)
	assert_eq(came.size(), 4)


func test_a_star_is_picked_up_once_and_goes_by_itself() -> void:
	p.set("s", {})
	p.call("tick", 3, 1)
	assert_true(p.call("begin", &"star"))
	for i in 34:
		p.call("_process", 0.05)
	assert_true((p.get("s") as Dictionary).has("down"))
	you.global_position = (p.get("s") as Dictionary).at
	_steps(5.0)
	assert_eq(ranch.paid, 15)
	assert_eq(StringName(p.get("now")), &"")
	you.global_position = Vector3.ZERO
	p.set("s", {})
	assert_true(p.call("begin", &"star"))
	_steps(40.0)
	assert_eq(ranch.paid, 15)
	assert_eq(StringName(p.get("now")), &"")


class Behind extends Node3D:
	var with_you := true
	var scene_hold := false
	func is_following() -> bool: return with_you
	func get_data() -> Object: return null


func test_the_pony_in_your_line_does_not_clear_the_road() -> void:
	var her := Behind.new()
	her.add_to_group(&"pony_body")
	ranch.add_child(her)
	her.global_position = Vector3(1, 0, 2)
	assert_true(p.call("_free", [Vector3(0, 0, -9)]), "she is with you")
	assert_null(p.call("nearest_pony"), "no gems to your own pony")
	her.with_you = false
	assert_false(p.call("_free", [Vector3(0, 0, -9)]), "hers may begin")
	assert_eq(p.call("nearest_pony"), her)
