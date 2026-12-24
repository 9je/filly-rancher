extends GutTest
## THE MAYOR'S IMPROVEMENTS (world/improvements.gd): when there is an easel, what counts as today, how the sun
## on top looks at you.

const Improvements := preload("res://world/improvements.gd")
const Ball := preload("res://world/improve_ball.gd")
const GameProps := preload("res://world/game_props.gd")


func test_the_easel_is_there_from_the_day_after_the_tea_and_only_for_the_steward() -> void:
	assert_false(Improvements.stands("steward", -1, 12, 0), "nopony has had tea")
	assert_false(Improvements.stands("steward", 10, 10, 0), "not the same day")
	assert_true(Improvements.stands("steward", 10, 11, 0))
	assert_false(Improvements.stands("heist", 10, 12, 2), "you have pulled the sheet off")
	assert_false(Improvements.stands("steward", 10, 20, Improvements.JOBS.size()), "all done")


func test_one_a_day_and_none_by_night() -> void:
	assert_true(Improvements.open_today(10, 11, 1))
	assert_false(Improvements.open_today(11, 11, 1))
	assert_false(Improvements.open_today(10, 11, 3))


func test_the_sun_smiles_less_the_longer_you_leave_it() -> void:
	assert_eq(Improvements.mood(10, -1, 11), 1)
	assert_eq(Improvements.mood(10, -1, 12), 0)
	assert_eq(Improvements.mood(10, -1, 15), -1)
	assert_eq(Improvements.mood(10, 14, 15), 1)


func test_every_job_has_a_name_and_no_long_ones() -> void:
	for j in Improvements.JOBS:
		assert_between(String(Improvements.NAMES[j]).length(), 4, 28)


func test_what_nothing_holds_up_comes_down() -> void:
	var bits: Array[Dictionary] = []
	for b: AABB in [AABB(Vector3(0, 0, 0), Vector3(1, 1, 1)), AABB(Vector3(0, 1, 0), Vector3(1, 1, 1)), AABB(Vector3(0, 2, 0), Vector3(3, 1, 1)), AABB(Vector3(5, 0, 0), Vector3(1, 1, 1))]:
		bits.append({"box": b, "need": 1, "up": true, "on": []})
	Ball.hold(bits)
	assert_eq(Ball.loose(bits), [] as Array[int])
	bits[0].up = false
	assert_eq(Ball.loose(bits), [1, 2] as Array[int])


func test_each_building_stands_until_it_is_hit() -> void:
	for id: StringName in [&"imp_shed", &"imp_tower", &"imp_home"]:
		var n := GameProps.make(id)
		add_child_autofree(n)
		var bits: Array[Dictionary] = []
		for m: MeshInstance3D in n.find_children("B*", "MeshInstance3D", true, false):
			var b := (n.global_transform.affine_inverse() * m.global_transform) * m.get_aabb()
			bits.append({"box": b, "need": int(String(m.name).get_slice("_n", 1)) if "_n" in String(m.name) else 1, "up": true, "on": []})
		assert_gt(bits.size(), 15, id)
		Ball.hold(bits)
		assert_eq(Ball.loose(bits), [] as Array[int], id)


