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
