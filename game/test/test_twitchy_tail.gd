extends GutTest
## PINKIE'S TWITCHY TAIL (world/twitchy_tail.gd): when, and that what the tail says can be used.

const Twitchy := preload("res://world/twitchy_tail.gd")


func test_one_a_day_three_in_all() -> void:
	assert_true(Twitchy.due(1, 6, 0, -1, false))
	assert_false(Twitchy.due(1, 6, 1, 6, false), "one a day")
	assert_false(Twitchy.due(2, 6, 0, -1, false), "by day")
	assert_false(Twitchy.due(1, 6, 3, 5, false), "three")
	assert_false(Twitchy.due(1, 6, 0, -1, true), "not for the Steward")


func test_the_tail_tells_the_place() -> void:
	# She faces -z; a turn of a quarter to the left is -x.
	assert_almost_eq(Twitchy.told(Vector3.ZERO, 0.0, 1), Vector3(0, 0, -Twitchy.STEPS[0]), Vector3.ONE * 0.001)
	assert_almost_eq(Twitchy.told(Vector3.ZERO, PI * 0.5, 3), Vector3(-Twitchy.STEPS[2], 0, 0), Vector3.ONE * 0.001)
	# One twitch more is another bed's width off, and all of it is on the lawn.
	for i in 2:
		assert_gt(Twitchy.STEPS[i + 1] - Twitchy.STEPS[i], Twitchy.CATCH)
	assert_lte(Twitchy.STEPS[2], Twitchy.ROUND)


func test_nearer_is_faster() -> void:
	assert_lt(Twitchy.beat(1.0), Twitchy.beat(5.0))
	assert_gte(Twitchy.beat(0.0), 0.36, "never faster than one twitch lasts")


func test_all_that_falls_is_known() -> void:
	for list: Array in Twitchy.DAYS:
		for id: StringName in list:
			assert_true(Twitchy.THINGS.has(id), String(id))
