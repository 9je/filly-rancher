extends GutTest
## THE LAST ONE (world/last_one.gd): when Spike is on the step, and what he has to say.

const Last := preload("res://world/last_one.gd")


func test_only_when_nopony_is_left_and_you_sent_enough() -> void:
	assert_true(Last.due("steward", 8, 0))
	assert_false(Last.due("steward", 8, 1))
	assert_false(Last.due("steward", 7, 0))
	assert_false(Last.due("heist", 20, 0))
	assert_false(Last.due("steward", 9, 0, true), "Tumble first")


func test_he_begins_on_the_step_ends_at_the_door_and_it_fits() -> void:
	assert_ne(Last.TALK[0][1], "")
	assert_ne(Last.TALK[-1][1], "")
	for r: Array in Last.TALK:
		assert_lt(String(r[1]).length(), 33)


class Games extends Node:
	var on: Array[Node3D] = []
	var laughing := false
	func live_others(_pony: Node3D) -> Array[Node3D]:
		return on.duplicate()
	func _char_end(pony: Node3D) -> void:
		on.erase(pony)
	func _ending_by_you() -> bool:
		return laughing


## A pony's game you had walked away from went on under every film of the end (the watch, 2026-12-31).
func test_a_game_is_over_when_you_knock() -> void:
	var src := FileAccess.get_file_as_string("res://world/last_one.gd")
	for f: String in ["_knock", "_go_in", "_after_you"]:
		var at := src.find("func %s(" % f)
		var over := src.find("_leave_games()", at)
		assert_between(over, at, src.find("await", at), f)
	var hunt := Node.new()
	hunt.set_script(_with("var encounters: Node"))
	add_child_autofree(hunt)
	var games := Games.new()
	add_child_autofree(games)
	hunt.set("encounters", games)
	var ranch := Node3D.new()
	ranch.set_script(_with("var hunt: Node", "Node3D"))
	add_child_autofree(ranch)
	ranch.set("hunt", hunt)
	for i in 2:
		games.on.append(add_child_autofree(Node3D.new()))
	var last: Node3D = autofree(Last.new())
	last.ranch = ranch
	last.call("_leave_games")
	assert_eq(games.on.size(), 0)
	last.state = Last.OPEN
	games.laughing = true
	assert_eq(last.call("offer", Vector3.ZERO), "", "won: her laugh first")


func _with(line: String, of := "Node") -> GDScript:
	var s := GDScript.new()
	s.source_code = "extends %s\n%s\n" % [of, line]
	s.reload()
	return s
