extends GutTest
## world/led_out.gd: somepony of yours led away is shown wherever you are, so it takes its turn: not on the heels of what you had
## just walked up to (ranch.gd scene_free() says yes at once to that; 2026-12-31).
const LedOut := preload("res://world/led_out.gd")


class Book extends RefCounted:
	func get_var(_n: String, _d: Variant = null) -> Variant:
		return ["berrypunch"]


class Yard extends Node3D:
	var room := false
	var book := Book.new()
	var asked := 0

	func get_story() -> Object:
		return book

	func scene_free() -> bool:
		return true

	func room_since() -> bool:
		asked += 1
		return room


class Shown extends LedOut:
	var shows := 0

	func _show(_q: Array) -> void:
		shows += 1


func test_it_takes_its_turn() -> void:
	var yard: Yard = add_child_autofree(Yard.new())
	var it: Shown = Shown.new()
	yard.add_child(it)
	it.setup(yard, null)
	StageActor.at_hand(&"berrypunch")
	for i in 600:
		if StageActor.may_stand(&"berrypunch"):
			break
		await wait_process_frames(1)
	it.tick(1)
	assert_eq(it.shows, 0, "something has only just ended")
	yard.room = true
	it.tick(1)
	assert_eq(it.shows, 1)
