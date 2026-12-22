extends GutTest
## THE ONE WHO GOT AWAY (world/gray_pony.gd): nothing on Day 1; from Day 2 a trail and a row with
## one gray thing in it; the matching food, and only that, can be left; one gift a day.

const GrayPony := preload("res://world/gray_pony.gd")


class FakeStory extends RefCounted:
	var v := {"gray_seen": true}
	func get_var(k: String, d: Variant = 0) -> Variant:
		return v.get(k, d)
	func set_var(k: String, x: Variant) -> void:
		v[k] = x
	func has_flag(k: String) -> bool:
		return bool(v.get(k, false))
	func set_flag(k: String, on := true) -> void:
		v[k] = on


class FakeState extends RefCounted:
	var story := FakeStory.new()


class FakeRanch extends Node3D:
	var _game_state := FakeState.new()


class Bag extends RefCounted:
	var has := {}
	func count(id: StringName) -> int:
		return int(has.get(id, 0))
	func remove(id: StringName, n: int) -> bool:
		if count(id) < n:
			return false
		has[id] = count(id) - n
		return true


var ranch: FakeRanch
var gray: Node3D
var player: CharacterBody3D


func before_each() -> void:
	ranch = add_child_autofree(FakeRanch.new())
	player = CharacterBody3D.new()
	ranch.add_child(player)
	gray = GrayPony.new()
	ranch.add_child(gray)
	gray.call("setup", ranch, player, func(_x: float, _z: float) -> float: return 0.0)


func test_nothing_on_day_one() -> void:
	gray.call("new_day", 0)
	assert_eq(gray.get_child_count(), 0)


func test_day_two_lays_a_trail_and_a_row() -> void:
	gray.call("new_day", 1)
	assert_gt(gray.find_children("*", "Decal", true, false).size(), 15, "hoofprints")
	assert_eq((gray.get("row") as Array).size(), 6, "the rainbow row")
	assert_eq((gray.call("want") as Array)[1], &"daffodil")


func test_only_the_missing_color_can_be_left_and_only_near() -> void:
	gray.call("new_day", 1)
	gray.set("state", GrayPony.WATCHING)
	var bag := Bag.new()
	var at: Vector3 = gray.call("hollow")
	assert_eq(gray.call("offer", at, bag), "", "nothing in the pantry")
	bag.has = {&"apple": 3}
	assert_eq(gray.call("offer", at, bag), "", "not what is missing")
	bag.has = {&"daffodil": 1}
	assert_eq(gray.call("offer", at, bag), "a daffodil")
	assert_eq(gray.call("offer", at + Vector3(12, 0, 0), bag), "", "from too far")


func test_one_gift_a_day_and_the_next_day_wants_another() -> void:
	gray.call("new_day", 1)
	ranch._game_state.story.v["gray_gifts"] = 1
	ranch._game_state.story.v["gray_day"] = 1
	gray.set("state", GrayPony.WATCHING)
	var bag := Bag.new()
	bag.has = {&"apple": 1}
	assert_eq(gray.call("offer", gray.call("hollow"), bag), "", "she has been today")
	gray.call("new_day", 2)
	gray.set("state", GrayPony.WATCHING)
	assert_eq(gray.call("offer", gray.call("hollow"), bag), "an apple")


func test_the_words_on_the_prompt() -> void:
	var I := preload("res://world/interaction.gd")
	assert_true(I.PRIORITY.has(I.Kind.GIVE))
