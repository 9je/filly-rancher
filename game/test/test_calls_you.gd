extends GutTest
## Owner 2026-12-26: "Applejack wouldn't shut up during fluttershy move the bunnies part".

const CallsYou := preload("res://world/calls_you.gd")


class Leads extends Node:
	var state := 3


class Town extends Node:
	var game := false
	var story := false
	var _strays: Node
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
