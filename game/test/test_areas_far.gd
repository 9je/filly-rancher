extends GutTest
## What there is at the far ends of the wood, the caves and the beach (2027-01-01).

const Deep := preload("res://world/deep_everfree.gd")
const Stand := preload("res://world/everfree_stand.gd")


func test_the_stand_is_on_the_castles_floor_with_room_all_round() -> void:
	var w := Deep.way_at(Stand.AT.x, Stand.AT.y)
	assert_lt(w.x + 2.3 + 2.0, w.y, "she can walk right round it")
	# The thrones' wall, and the tower to the right of it.
	assert_gt(Stand.AT.y - 2.3 - 171.5, 2.0, "room before it")
	assert_gt(Stand.AT.distance_to(Vector2(Deep.BRIDGE_X + 12.0, 176.0)) - 2.3 - 2.0, 2.0, "room beside the tower")


func test_five_stones_and_each_has_a_pony_and_a_color() -> void:
	assert_eq(Stand.WHO.size(), 5)
	assert_eq(Stand.HUES.size(), 5)
	for id in Stand.WHO:
		assert_true(ResourceLoader.exists("res://data/ponies/%s.tres" % id), id)
	var n: Node3D = autofree((load("res://assets/models/games/ef_elements.glb") as PackedScene).instantiate())
	for i in 6:
		assert_not_null(n.find_child("Mark%d*" % i, true, false), "what is cut into stone %d" % i)


func test_the_rafter_and_what_hangs_on_it_are_over_her_head() -> void:
	# (Banners 5.2 m long, a pony two; the wall before them 5.3 at most, so half of each is seen over it.)
	assert_gt(minf(Deep.RAFTER[0].y, Deep.RAFTER[1].y) - 0.4 - 5.2, 3.0)
