extends GutTest
## DERPY'S DEAD LETTERS (world/dead_letters.gd): when, and that no two pictures of a day are of one place.

const Dead := preload("res://world/dead_letters.gd")


func test_one_round_a_day_three_in_all() -> void:
	assert_true(Dead.due(1, 6, 0, -1, false))
	assert_false(Dead.due(1, 6, 1, 6, false), "one a day")
	assert_false(Dead.due(2, 6, 0, -1, false), "by day")
	assert_false(Dead.due(1, 6, 3, 5, false), "three")
	assert_false(Dead.due(1, 6, 0, -1, true), "not for the Steward")


func test_nine_places_well_apart() -> void:
	assert_eq(Dead.SPOTS.size(), Dead.COUNT * 3)
	assert_eq(Dead.HINTS.size(), Dead.SPOTS.size())
	for i in Dead.SPOTS.size():
		assert_lte(Dead.HINTS[i].length(), 32)
		for j in range(i - i % 3, i):
			assert_gt((Dead.SPOTS[i][0] as Vector2).distance_to(Dead.SPOTS[j][0]), Dead.THERE * 2.0, "%d and %d" % [i, j])


func test_the_drawing_is_in_your_colors() -> void:
	var svg: String = load("res://world/derpy_drawing.gd")._svg(Color("123456"), Color("abcdef"))
	assert_true(svg.contains("123456") and svg.contains("abcdef"))


class You extends CharacterBody3D:
	pass


## The rule by itself: how far off the way you may be, and for how long.
func test_walked_away_from_she_goes_home() -> void:
	var d: Node3D = add_child_autofree(Dead.new())
	var you: CharacterBody3D = add_child_autofree(You.new())
	d.set_process(false)
	d.set("player", you)
	d.set("ranch", add_child_autofree(Land.new()))
	d.set("n", 0)
	d.set("at_now", 0)
	d.set("_from", 40.0)
	var stand: Vector3 = d.call("_stand", 0)
	you.global_position = stand + Vector3(-60, 0, 0)
	for i in 100:
		assert_false(d.call("_walked_off", 0.1), "round a house is not away")
	you.global_position = stand + Vector3(-80, 0, 0)
	assert_false(d.call("_walked_off", 1.0))
	you.global_position = stand + Vector3(-50, 0, 0)
	assert_false(d.call("_walked_off", 1.0), "and back again")
	you.global_position = stand + Vector3(-80, 0, 0)
	var t := 0.0
	while not bool(d.call("_walked_off", 0.1)) and t < 20.0:
		t += 0.1
	assert_between(t, 4.0, 8.0)


func test_no_post_for_minutes_is_the_same() -> void:
	var d: Node3D = add_child_autofree(Dead.new())
	d.set_process(false)
	d.set("player", add_child_autofree(You.new()))
	d.set("ranch", add_child_autofree(Land.new()))
	d.set("at_now", 0)
	d.set("_from", 1000.0)
	d.set("t_now", Dead.LEAD_AFTER + 60.0)
	assert_false(d.call("_walked_off", 0.1), "she has only just shown the way")
	d.set("t_now", Dead.NO_POST + 1.0)
	assert_true(d.call("_walked_off", 0.1))


func test_nothing_else_waits_for_her_flight_home() -> void:
	# (ranch.gd mid_story() holds the others back while her state is BUSY to ROUND.)
	assert_gt(int(Dead.FLIES_HOME), int(Dead.ROUND))


class Land extends Node3D:
	func _ground_point(p: Vector3) -> Vector3:
		return Vector3(p.x, 0, p.z)
