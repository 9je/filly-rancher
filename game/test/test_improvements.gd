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


const Press := preload("res://world/improve_press.gd")


func test_press_on_the_beat() -> void:
	assert_eq(Press.judge(0.05), 2)
	assert_eq(Press.judge(-0.2), 1)
	assert_eq(Press.judge(0.4), 0)
	assert_eq(Press.judge(0.6), -1)


func test_everypony_is_on_the_mark_at_her_beat_and_only_then() -> void:
	assert_almost_eq(Press.off_mark(0.0), 0.0, 0.001)
	assert_almost_eq(Press.off_mark(0.1), 0.0, 0.001)
	assert_lt(Press.off_mark(-0.5), -0.5)
	assert_almost_eq(Press.off_mark(-1.0), -Press.STEP, 0.001)


func test_the_song_goes_forward_and_there_is_a_shelf_for_all_of_them() -> void:
	var n := 1
	for i in Press.SONG.size():
		n += int(Press.SONG[i][1])
		if i > 0:
			assert_gt(float(Press.SONG[i][0]), float(Press.SONG[i - 1][0]))
	assert_gt(Press.LAST, float(Press.SONG[-1][0]) + 3.0)
	assert_lt(n * 0.205, Press.WIDE)


const Stack := preload("res://world/improve_stack.gd")
const Water := preload("res://world/improve_water.gd")
const Carpet := preload("res://world/improve_carpet.gd")
const Saw := preload("res://world/improve_saw.gd")


func test_a_ring_lands_well_or_badly_or_not_at_all() -> void:
	assert_eq(Stack.lands(0.05), 2)
	assert_eq(Stack.lands(-0.5), 1)
	assert_eq(Stack.lands(1.2), 0)


func test_a_bottle_is_full_or_nearly_or_spoiled() -> void:
	assert_eq(Water.judge(0.7, 0.72), 2)
	assert_eq(Water.judge(0.7, 0.78), 1)
	assert_eq(Water.judge(1.0, 0.7), 0)


func test_the_lake_is_cut_out_of_the_water_and_the_stream_is_not() -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(100, 100)
	var r := Rect2(-10, -5, 20, 10)
	var m := Water.holed(p, Transform3D.IDENTITY, r)
	var v: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var ix: Variant = m.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var idx: PackedInt32Array = ix if ix != null else PackedInt32Array(range(v.size()))
	var area := 0.0
	for i in range(0, idx.size(), 3):
		var a := v[idx[i]]
		var b := v[idx[i + 1]]
		var c := v[idx[i + 2]]
		area += (b - a).cross(c - a).length() * 0.5
		var mid := (a + b + c) / 3.0
		assert_false(r.grow(-0.01).has_point(Vector2(mid.x, mid.z)))
	assert_almost_eq(area, 100.0 * 100.0 - 200.0, 1.0)


func test_the_roll_grows_and_a_hoof_reaches_only_so_far() -> void:
	assert_almost_eq(Carpet.radius(0.0), Carpet.R0, 0.001)
	assert_almost_eq(Carpet.radius(Carpet.LONG), Carpet.R1, 0.001)
	assert_gt(Carpet.radius(10.0), Carpet.radius(5.0))
	assert_true(Carpet.under(1.0))
	assert_false(Carpet.under(Carpet.REACH + 0.1))


func test_the_squeezy_keeps_out_of_fluttershys_garden_and_eats_no_stumps() -> void:
	assert_true(Saw.may_go(Saw.START))
	assert_false(Saw.may_go(Vector2(74.0, 38.0)))
	assert_false(Saw.may_go(Vector2(40.0, 50.0)))
	assert_true(Saw._food("rnl_everfree_tree_big_multicolor"))
	assert_false(Saw._food("rnl_bigtreestump"))
	assert_false(Saw._food("rnl_ponyville_pebbles_large"))
