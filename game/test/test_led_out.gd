extends GutTest
## world/led_out.gd: somepony of yours led away is shown wherever you are, so it takes its turn: not on the heels of what you had
## just walked up to (ranch.gd scene_free() says yes at once to that; 2026-12-31).
const LedOut := preload("res://world/led_out.gd")


class Book extends RefCounted:
	var has := {"led_out": ["berrypunch"]}

	func get_var(n: String, d: Variant = null) -> Variant:
		return has.get(n, d)

	func set_var(n: String, v: Variant) -> void:
		has[n] = v


class Yard extends Node3D:
	var room := false
	var book := Book.new()

	func get_story() -> Object:
		return book

	func scene_free() -> bool:
		return true

	func by_itself() -> bool:
		return room


class Shown extends LedOut:
	var shows := 0
	var near := true

	func _by_the_road() -> bool:
		return near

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
	it.near = false
	it.tick(1)
	assert_eq(it.shows, 0, "you are at the other end of the valley")
	it.near = true
	it.tick(1)
	assert_eq(it.shows, 1)
	# Brought out on the big night before you ever came by: nopony is led past.
	yard.book.has["heist_out"] = [&"berrypunch"]
	it.tick(1)
	assert_eq(it.shows, 1, "she is home")
	assert_eq(yard.book.has["led_out"], [])


## It cut across the valley to the road, from wherever you were running (the soak, 2027-01-01: 22 to 78 m off). She goes past you: so you are there.
func test_you_are_by_the_road() -> void:
	var it: LedOut = autofree(LedOut.new())
	var you := CharacterBody3D.new()
	add_child_autofree(you)
	it.player = you
	for row: Array in [[Vector3(-75, 3, 4), true], [Vector3(-76, 3, -12), true], [Vector3(-114.7, 3, 18.5), false], [Vector3(-85.7, 3, 21.8), false], [Vector3(12.9, 1.2, -57.2), false]]:
		you.global_position = row[0]
		assert_eq(it.call("_by_the_road"), row[1], str(row[0]))


## The slip on the covered board began 5 s after a talk with Fennel, for whoever ran into the barn (the watch, 2026-12-31).
func test_the_slip_on_the_board_waits_for_its_turn_too() -> void:
	var src := FileAccess.get_file_as_string("res://world/heist_board.gd")
	var at := src.find("\t\t\t_slip()")
	assert_gt(at, 0)
	assert_string_contains(src.substr(at - 200, 200), '"by_itself"')
