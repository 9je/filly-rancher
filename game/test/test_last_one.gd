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
