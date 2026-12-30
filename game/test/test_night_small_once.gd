extends GutTest
## The raccoon's bits and the jar of light are a night's, once: after a load the same night they paid again.

const Small := preload("res://world/night_small.gd")
const StoryScript := preload("res://systems/story.gd")


class Valley extends Node3D:
	var story: Object
	func get_story() -> Object: return story
	func mid_story() -> bool: return true


func _night(v: Node3D, day: int) -> Node3D:
	var you := CharacterBody3D.new()
	v.add_child(you)
	var n: Node3D = Small.new()
	v.add_child(n)
	n.call("setup", v, you, func(_x: float, _z: float) -> float: return 0.0)
	n.call("tick", 3, day)
	return n


func test_a_load_does_not_fill_the_bin_again() -> void:
	var v := Valley.new()
	v.story = StoryScript.new()
	add_child_autofree(v)
	_night(v, 4).call("_done_with", &"bin")
	# As a save has it.
	var back: Object = StoryScript.new()
	back.call("set_var", Small.KEPT, JSON.parse_string(JSON.stringify(v.story.call("get_var", Small.KEPT, []))))
	v.story = back
	assert_true((_night(v, 4).get("_done") as Dictionary).has(&"bin"))
	assert_false((_night(v, 5).get("_done") as Dictionary).has(&"bin"), "and tomorrow it is full")
