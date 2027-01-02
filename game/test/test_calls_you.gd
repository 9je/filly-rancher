extends GutTest
## Owner 2026-12-26: "Applejack wouldn't shut up during fluttershy move the bunnies part".

const CallsYou := preload("res://world/calls_you.gd")


class Leads extends Node:
	var state := 3


class Town extends Node:
	var game := false
	var story := false
	var room := true
	var _strays: Node
	func room_since() -> bool:
		return room
	func at_a_game() -> bool:
		return game
	func mid_story() -> bool:
		return story


func test_she_calls_twice_and_then_waits() -> void:
	var town: Town = autofree(Town.new())
	var her: Node = autofree(Node.new())
	var said := 0
	for i in 10:
		said += int(CallsYou.may(town, her))
	assert_eq(said, 2)
	her.set_meta(CallsYou.LAST, -1000.0)
	assert_true(CallsYou.may(town, her), "another day she may ask again")


func test_never_over_what_you_are_doing() -> void:
	var town: Town = autofree(Town.new())
	var her: Node = autofree(Node.new())
	town._strays = autofree(Leads.new())
	assert_false(CallsYou.may(town, her), "leading the small one home")
	town._strays.set("state", 1)
	town.game = true
	assert_false(CallsYou.may(town, her), "in a pony's game")
	town.game = false
	town.story = true
	assert_false(CallsYou.may(town, her), "in a story")
	town.story = false
	assert_true(CallsYou.may(town, her))


class Bunny extends RefCounted:
	var mode := 0
	var at := Vector3.ZERO


class Fetching extends Node:
	var state := 1
	var line: Array = []
	var strays := {}
	var _told_t := -1.0
	var told := false
	func camp_at() -> Vector3:
		return Vector3.ZERO
	func down() -> bool:
		return false
	func _flag(_id: String) -> bool:
		return told


class Meadow extends Town:
	var player: Node3D


## Played 2027-01-02: "My pigs are out!" with a bunny at your heels. Only the last walk home had counted as the bunnies part.
func test_never_while_you_fetch_the_bunnies() -> void:
	var town: Meadow = autofree(Meadow.new())
	var her: Node = autofree(Node.new())
	var tale: Fetching = autofree(Fetching.new())
	town._strays = tale
	town.player = add_child_autofree(Node3D.new())
	var b := Bunny.new()
	tale.line = [b]
	assert_false(CallsYou.may(town, her), "one at your heels")
	tale.line = []
	tale.strays = {0: b}
	b.at = Vector3(5, 0, 0)
	assert_false(CallsYou.may(town, her), "creeping up to one")
	b.at = Vector3(40, 0, 0)
	tale._told_t = 0.5
	assert_false(CallsYou.may(town, her), "all home, and Fluttershy has something to say")
	tale._told_t = -1.0
	tale.told = true
	assert_false(CallsYou.may(town, her), "told, and they are about to set out")
	tale.told = false
	var gone := Node3D.new()
	tale.strays = {0: gone, 1: b}
	gone.free()
	assert_true(CallsYou.may(town, her), "the errand lies there and you are elsewhere (and one that is no more is no bunny)")


## "My pigs are out!" in the very frame Fluttershy's bunnies were home (played 2027-01-02).
func test_nor_right_after_the_last_thing() -> void:
	var town: Town = autofree(Town.new())
	var her: Node = autofree(Node.new())
	town.room = false
	assert_false(CallsYou.may(town, her))
	town.room = true
	assert_true(CallsYou.may(town, her), "and a little later she does")
