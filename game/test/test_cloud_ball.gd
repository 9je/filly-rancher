extends GutTest
## The snowball (world/cloud_ball.gd): where it can go, what sticks when, and that it can grow all the way.

const Ball := preload("res://world/cloud_ball.gd")
const City := preload("res://world/cloudsdale.gd")


func test_it_stays_on_the_floor_and_every_yard_can_be_reached() -> void:
	for a in 24:
		var p := Vector2(sin(a * 0.4), cos(a * 0.4)) * 90.0
		var k := Ball.keep_on(p)
		assert_true(Ball.FLOORS.any(func(f: Vector3) -> bool: return k.distance_to(Vector2(f.x, f.y)) <= f.z + 0.01))
	assert_eq(Ball.keep_on(Vector2(3, 4)), Vector2(3, 4))
	# From the square through each gap, at the size it is at the end.
	for gap: Vector2 in [Vector2(-16.8, 8), Vector2(17.0, 8), Vector2(0, -9)]:
		assert_almost_eq(Ball.keep_on(gap).distance_to(gap), 0.0, 0.01, "no way through at %s" % gap)


func test_bigger_things_need_a_bigger_ball() -> void:
	var order := ["scrap", "loose", "pony", "flag", "gag", "board", "pillar", "storm", "arch", "winch", "room"]
	for i in range(1, order.size()):
		assert_gte(float(Ball.NEEDS[order[i]][0]), float(Ball.NEEDS[order[i - 1]][0]))
	assert_true(Ball.sticks("scrap", Ball.START_R))
	assert_false(Ball.sticks("loose", Ball.START_R))


func test_there_is_always_enough_smaller_stuff() -> void:
	# What is laid out of each, and no snow counted: greedily, does it get to the next thing every time?
	var there := {"scrap": 34, "loose": 10, "pony": 3, "flag": 2, "gag": 1, "board": 1, "pillar": 8, "storm": 3, "arch": 4, "winch": 1, "room": 1}
	var bulk := pow(Ball.START_R, 3.0)
	for kind: String in there:
		assert_true(Ball.sticks(kind, pow(bulk, 1.0 / 3.0)), "stuck at %.2f before any %s" % [pow(bulk, 1.0 / 3.0), kind])
		bulk += float(Ball.NEEDS[kind][1]) * int(there[kind])


func test_the_pay() -> void:
	assert_lt(Ball.worth(20, true), Ball.worth(80, true))
	assert_lt(Ball.worth(80, false), Ball.worth(20, true))


func test_the_kick_is_by_the_press_and_off_its_pads() -> void:
	var snow: Vector3 = City.SNOW
	assert_lt(Vector2(Ball.KICK.x - snow.x, Ball.KICK.z - snow.z).length(), 11.0)


func test_every_bark_is_short() -> void:
	for h: String in Ball.HEYS + Ball.NOW.values() + Ball.OOPS + Ball.GAGS.map(func(g: Array) -> String: return g[1]):
		assert_lt(h.length(), 33, h)
	var re := RegEx.create_from_string("_guide_says\\(\"([^\"]+)\"")
	for m in re.search_all(FileAccess.get_file_as_string("res://world/cloud_ball.gd")):
		assert_lt(m.get_string(1).length(), 33, m.get_string(1))


func test_a_small_one_goes_through_an_arch_and_a_block_is_never_in_the_way_of_one() -> void:
	assert_gt(4.2 - 0.8, float(Ball.NEEDS["arch"][0]) * 0.92, "between the legs till it can take the legs")
	for b in Ball.BLOCKS:
		assert_gt(Vector2(-16.8, 8).distance_to(Vector2(b.x, b.y)), 6.0)
		assert_gt(Vector2(-24.6, 12.6).distance_to(Vector2(b.x, b.y)), b.z + Ball.START_R + 0.5, "it does not begin in one")


func test_the_practice_is_one_line_with_no_jumps_and_clear_of_the_bowl() -> void:
	const Arena := preload("res://world/cloud_arena.gd")
	for laps: int in [1, 2]:
		for side: float in [-5.0, 0.0, 5.0]:
			var was := Arena.way(0.0, side, laps)
			for i in range(1, 541):
				var p := Arena.way(i / 540.0, side, laps)
				assert_lt(p.distance_to(was), 1.3, "a jump at %d" % i)
				assert_gt(p.y, 21.0, "into the statue")
				was = p
