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


## The eight of 2026-12-25 (world/odd_more.gd): short lines, room round each, and none in a doorway of another.
func test_the_eight_new_ones_say_little_and_stand_in_the_open() -> void:
	var More := preload("res://world/odd_more.gd")
	for lines: Array in [More.COUCH_SAYS, More.BENCH_SAYS, More.HEN_SAYS, More.LETTER_SAYS]:
		for t: String in lines:
			assert_lte(t.length(), 32, t)
	for two: Array in More.ECHO_SAYS:
		assert_lte(maxi(String(two[0]).length(), String(two[1]).length()), 32)
	var was := RnlLayout.active
	RnlLayout.active = true
	for id: String in ["hen", "letter", "echo"]:
		assert_between(Ground.room(Odd.AT[id].x, Odd.AT[id].y), 2.0, 50.0, id)
	# (The solid ones are told to whoever looks for room.)
	for id: String in ["couch", "band", "cannon"]:
		assert_eq(Ground.room(Odd.AT[id].x, Odd.AT[id].y), 0.0, id)
	RnlLayout.active = was
	for a: String in Odd.AT:
		for b: String in Odd.AT:
			if a < b:
				assert_gt(Odd.AT[a].distance_to(Odd.AT[b]), 6.0, "%s and %s" % [a, b])
