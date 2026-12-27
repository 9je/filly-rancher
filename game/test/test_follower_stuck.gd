extends GutTest
## A PONY IN YOUR LINE WHO GETS NOWHERE is set down behind you (actors/player/follower_line.gd _is_stuck): human_days.gd day 5,
## 2026-12-27, two stood 26 m off for good.

const Line := preload("res://actors/player/follower_line.gd")
var line: Node
var her: Node3D


func before_each() -> void:
	line = add_child_autofree(Line.new())
	her = add_child_autofree(Node3D.new())


func _for(secs: float, spot: Vector3, step := Vector3.ZERO) -> bool:
	for i in int(secs * 10.0):
		her.global_position += step
		if bool(line.call("_is_stuck", her, spot, 0.1, null)):
			return true
	return false


func test_who_stands_still_far_from_her_place_is_fetched() -> void:
	assert_false(_for(2.5, Vector3(20, 0, 0)), "not at once")
	assert_true(_for(1.0, Vector3(20, 0, 0)))


func test_who_is_on_her_way_is_not() -> void:
	assert_false(_for(10.0, Vector3(90, 0, 0), Vector3(0.2, 0, 0)))


func test_who_is_at_her_place_or_told_to_wait_is_not() -> void:
	assert_false(_for(10.0, Vector3(3, 0, 0)))
	line.set("waiting", true)
	assert_false(_for(10.0, Vector3(20, 0, 0)))


func test_in_sight_it_takes_longer() -> void:
	var cam: Camera3D = add_child_autofree(Camera3D.new())
	cam.global_position = Vector3(0, 0, 10)
	assert_true(cam.is_position_in_frustum(her.global_position))
	var t := 0.0
	while t < 12.0 and not bool(line.call("_is_stuck", her, Vector3(20, 0, 0), 0.1, cam)):
		t += 0.1
	assert_between(t, 7.0, 9.0)


## The third pen's gate is 22 m from the yard: they stayed there while you stood at it.
func test_by_any_pen_with_room_you_are_home() -> void:
	line.set("player", her)
	line.set("home_at", Vector3.ZERO)
	her.global_position = Vector3(10, 0, 0)
	assert_true(line.call("_you_are_home"))
	her.global_position = Vector3(-22, 0, 3)
	assert_false(line.call("_you_are_home"))
	var open: Array[Vector3] = [Vector3(-22, 0, 0)]
	line.set("gates", func() -> Array: return open)
	assert_true(line.call("_you_are_home"))
	open.clear()
	assert_false(line.call("_you_are_home"), "a full pen calls nopony")


## Old Fennel stood a meter from the middle of the yard where they wait, and they ran into her for good.
func test_nopony_of_the_town_stands_in_the_yard() -> void:
	var ranch: Script = load("res://world/ranch.gd")
	var people: Script = load("res://world/people.gd")
	var plots: PackedStringArray = FileAccess.get_file_as_string("res://world/ranch.tscn").split('[node name="Slot1"')
	var nums := plots[1].get_slice("Transform3D(", 1).get_slice(")", 0).split_floats(",")
	var yard: Vector3 = Vector3(nums[9], 0, nums[11]) + (ranch.get_script_constant_map()["PEN_YARD"] as Vector3)
	var spots: Dictionary = people.get_script_constant_map()["SPOTS"]
	assert_gt(spots.size(), 4)
	for who: StringName in spots:
		var at: Vector3 = spots[who][0]
		assert_gt(Vector2(at.x - yard.x, at.z - yard.z).length(), 3.2, String(who))
