extends GutTest
## THE MAYOR'S TEA (world/tea_morning.gd): what she sees, and what you hide.

const Tea := preload("res://world/tea_morning.gd")


func test_she_sees_where_she_looks() -> void:
	# Yaw 0 looks along -z.
	assert_true(Tea.sees(0.0, Vector2(0, -5), Vector2(9, 9)))
	assert_false(Tea.sees(0.0, Vector2(0, 5), Vector2(9, 9)))
	assert_false(Tea.sees(PI, Vector2(0, -5), Vector2(9, 9)))


func test_you_are_not_a_window() -> void:
	assert_false(Tea.sees(0.0, Vector2(0, -5), Vector2(0.2, -3)))
	assert_true(Tea.sees(0.0, Vector2(0, -5), Vector2(0.2, -7)), "behind the pony you hide nothing")
	assert_true(Tea.sees(0.0, Vector2(0, -5), Vector2(1.5, -3)), "nor beside her")


func test_more_of_them_as_the_cake_goes_round() -> void:
	assert_eq(Tea.bold(0.0, 6), 1)
	assert_eq(Tea.bold(30.0, 6), 2)
	assert_eq(Tea.bold(60.0, 6), 3)
	assert_eq(Tea.bold(60.0, 1), 1)


func test_the_hedges_stand_all_round() -> void:
	for i in Tea.HIDES:
		assert_almost_eq(Tea.hide_at(i).length(), Tea.RING, 0.01)
		assert_gt(Tea.hide_at(i).distance_to(Tea.hide_at((i + 1) % Tea.HIDES)), 5.0)
