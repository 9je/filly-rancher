extends GutTest
## A heart over everypony you can win, and nopony else (owner 2026-12-24).

const Mark := preload("res://actors/player/catch_mark.gd")


func _at(x: float) -> Node3D:
	var n := Node3D.new()
	add_child_autofree(n)
	n.global_position = Vector3(x, 0, 0)
	return n


func test_the_nearest_you_can_win_wear_one() -> void:
	var m: Node3D = Mark.new()
	add_child_autofree(m)
	var you := _at(0.0)
	var near := _at(6.0)
	var far := _at(Mark.REACH + 5.0)
	m.call("follow", you, func() -> Array: return [far, near], 1.0)
	assert_eq(m.call("shown"), [near] as Array[Node3D])
	assert_true((m.get_child(0) as Node3D).visible)
	m.call("hide_all")
	assert_false((m.get_child(0) as Node3D).visible)


func test_one_who_is_gone_takes_her_heart_with_her() -> void:
	var m: Node3D = Mark.new()
	add_child_autofree(m)
	var you := _at(0.0)
	var her := Node3D.new()
	add_child(her)
	m.call("follow", you, func() -> Array: return [her], 1.0)
	her.free()
	m.call("follow", you, func() -> Array: return [], 0.01)
	assert_false((m.get_child(0) as Node3D).visible)


func test_the_picture_is_there() -> void:
	assert_true(FileAccess.file_exists("res://assets/ui/icons/win_heart_bare.svg"))
