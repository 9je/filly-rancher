extends GutTest
## THE PRESSES AT NIGHT (world/night_presses.gd): when the way under one is open.

const Room := preload("res://world/night_presses.gd")
const Factory := preload("res://world/rainbow_factory.gd")
const WHOLE := 7.5


func test_shut_from_the_bite_until_a_pony_fits() -> void:
	assert_true(Room.shut_between(0.0, 0.0, 0.0, WHOLE))
	assert_true(Room.shut_between(Room.open_from() - 0.1, 0.0, 0.0, WHOLE))
	assert_false(Room.shut_between(Room.open_from() + 0.1, 0.0, 0.0, WHOLE))
	assert_gt(Factory.face_at(Room.open_from() + 0.01), Room.BELT_Y + Room.HEAD - 0.01)


func test_it_says_so_ahead_of_time() -> void:
	assert_false(Room.shut_between(5.0, 0.0, 1.0, WHOLE))
	assert_true(Room.shut_between(5.0, 0.0, 3.0, WHOLE), "it bites in 2.5 s")
	assert_true(Room.shut_between(12.5, 0.0, 3.0, WHOLE), "and the next time round")


func test_open_long_enough_to_be_fair() -> void:
	assert_gt(WHOLE - Room.open_from(), 3.5)


func test_every_press_has_a_beat_of_its_own() -> void:
	var o := Room.ORDER.duplicate()
	o.sort()
	assert_eq(o, [0, 1, 2, 3, 4] as Array[int])
