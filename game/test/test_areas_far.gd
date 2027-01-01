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


const Caves := preload("res://world/crystal_caves.gd")
const Light := preload("res://world/cave_light.gd")
const Eyes := preload("res://world/caves_eyes.gd")
const Beach := preload("res://world/tide_beach.gd")
const Steven := preload("res://world/beach_steven.gd")
const Tide := preload("res://world/beach_tide.gd")


func test_the_hole_is_by_the_wall_and_out_of_the_gems_reach() -> void:
	var w := Caves.way_at(Eyes.AT.x, Eyes.AT.y)
	assert_between(w.x, -4.2, 1.0, "by the wall")
	for g in Light.GEMS:
		assert_gt(g.distance_to(Eyes.AT), Eyes.NEAR, "a gem is leaned on, not past")
	for s in Light.SLEEPERS:
		assert_gt(Vector2(s.x, s.y).distance_to(Eyes.AT), 5.0, "room by the one that sleeps")


## He lies where the water begins: in it, clear of the humps, the wreck and the whale, at every height of the sea.
func test_steven_goes_out_with_the_sea_and_is_in_nothings_way() -> void:
	var t := 0.0
	while t < 88.0:
		var level := Tide.at_time(t)
		var z := Steven.edge(Beach.SLOPE, level) + Steven.OFF
		assert_between(z, 45.0, 185.0)
		for k in Beach.KNOLLS:
			assert_gt(Vector2(k.x, k.y).distance_to(Vector2(Steven.X, z)), k.z + 1.5, "a hump at %.0f" % z)
		t += 2.0


func test_what_they_say_is_short() -> void:
	for l: String in Eyes.LINES + Eyes.AFTER:
		assert_lt(l.length(), 28, l)
		assert_false(l.contains("—"), l)
