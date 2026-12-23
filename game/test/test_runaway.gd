extends GutTest
## THE RUNAWAY (world/runaway.gd): what she hears, and when she goes.

const Run := preload("res://world/runaway.gd")


func test_she_hears_a_run_before_a_walk_before_a_creep_and_nothing_of_who_stands_still() -> void:
	assert_eq(Run.hears(0.0, false), 0.0)
	assert_gt(Run.hears(7.8, false), Run.hears(5.2, false))
	assert_gt(Run.hears(5.2, false), Run.hears(1.3, true))
	assert_lt(Run.hears(1.3, true), Run.REACH, "creeping, you can get your hooves on her")


func test_you_are_quicker_round_a_bush_than_she_is() -> void:
	assert_lt(Run.AROUND, 1.32)


func test_not_at_first_and_not_every_night() -> void:
	assert_false(Run.tonight(2, 9, -9))
	assert_true(Run.tonight(3, 9, -9))
	assert_false(Run.tonight(5, 9, 8))
	assert_true(Run.tonight(5, 10, 8))


func test_what_she_says_fits() -> void:
	for t in Run.BEGS:
		assert_lt(t.length(), 33)
