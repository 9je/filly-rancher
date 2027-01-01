extends GutTest
## Rule: nopony falls through the ground (systems/watch/rule_fall.gd). Under it and dropping fast is a line, once; a long jump off
## a cliff, and walking in a cave under the hill, are not.

const Watch := preload("res://systems/watch/watch.gd")
const Rule := preload("res://systems/watch/rule_fall.gd")

class Farm:
	extends Node3D
	var boot_done := true
	var player: CharacterBody3D
	func blocking_menu() -> String: return ""
	func at_a_game() -> bool: return false
	func mid_story() -> bool: return false


var _had: Callable
var _watch: Node
var _you: CharacterBody3D


func before_each() -> void:
	_had = Pony.ground_height
	Pony.ground_height = func(_x: float, _z: float) -> float: return 10.0
	var farm := Farm.new()
	add_child_autofree(farm)
	_you = CharacterBody3D.new()
	farm.add_child(_you)
	farm.player = _you
	_watch = Watch.new()
	_watch.set("ranch", farm)
	farm.add_child(_watch)
	_watch.set_process(false)
	# (Only this one: the others ask the farm for things it has not got.)
	(_watch.get("rules") as Array).clear()
	(_watch.get("_wait") as Array).clear()
	var rule: RefCounted = Rule.new()
	_watch.call("add_rule", rule)


func after_each() -> void:
	Pony.ground_height = _had


func _said(y: float, vy: float) -> int:
	_you.global_position = Vector3(1, y, 1)
	_you.velocity = Vector3(0, vy, 0)
	for i in 3:
		_watch._process(0.016)
	return int((_watch.get("count") as Dictionary).get("fall", 0))


func test_through_the_ground_is_said_once() -> void:
	assert_eq(_said(12.0, -20.0), 0, "falling, over the ground")
	assert_eq(_said(4.0, -3.0), 0, "in a cave under the hill")
	assert_eq(_said(4.0, -20.0), 1, "under the ground and falling")
	assert_eq(_said(-9.0, -30.0), 1, "still the same fall")
