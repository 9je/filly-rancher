extends GutTest
## ODD THINGS (world/odd_things.gd).

const Odd := preload("res://world/odd_things.gd")
const Ground := preload("res://world/open_ground.gd")


func test_the_gnome_is_a_stop_nearer_every_day_and_ends_on_the_roof() -> void:
	assert_eq(Odd.stop(-1), 0)
	assert_eq(Odd.stop(1), 1)
	assert_eq(Odd.stop(99), Odd.ROAD.size() + 1)
	var home := Vector2(-75.5, -33.5)
	assert_lt(Odd.ROAD[-1].distance_to(home), Odd.ROAD[0].distance_to(home))


func test_every_one_of_them_can_be_found() -> void:
	for id in Odd.ALL:
		assert_true(Odd.REACH.has(id), id)
		assert_true(id == "gnome" or Odd.AT.has(id), id)
		assert_true(id == "scope" or Odd.WORD.has(id), id)


func test_there_is_ground_to_stand_on_by_them() -> void:
	for id: String in ["muffin", "sprite", "rock"]:
		assert_gt(Ground.room(Odd.AT[id].x, Odd.AT[id].y), 2.0, id)
