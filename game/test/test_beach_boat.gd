extends GutTest
## The boat trip (world/beach_boat.gd): whose story it is, what it pays, that the sea on the screen is the one she sails on, and that
## there is always a way through.

const Boat := preload("res://world/beach_boat.gd")
const Beach := preload("res://world/tide_beach.gd")
const ALL: Array[StringName] = [&"rarity", &"pinkiepie", &"applejack"]


func test_another_story_every_day_you_come_and_the_true_one_last() -> void:
	var told: Array[int] = []
	for n in 5:
		told.append(Boat.kind(n, 10 + n - 1, 10 + n, ALL))
	assert_eq(told, [Boat.RARITY, Boat.PINKIE, Boat.APPLEJACK, Boat.TRUE, Boat.RARITY] as Array[int])
	# The same day it is the same one still.
	assert_eq(Boat.kind(2, 12, 12, ALL), Boat.PINKIE)


func test_nopony_you_sent_tells_a_story() -> void:
	assert_eq(Boat.tellings([&"pinkiepie"] as Array[StringName]), [Boat.PINKIE, Boat.TRUE] as Array[int])
	for n in 6:
		assert_ne(Boat.kind(n, 0, 9, [&"rarity", &"applejack"] as Array[StringName]), Boat.PINKIE)
		# All three: only what is really there.
		assert_eq(Boat.kind(n, 0, 9, [] as Array[StringName]), Boat.TRUE)


func test_what_it_pays() -> void:
	assert_eq(Boat.worth(0, 0, true), 0)
	assert_eq(Boat.worth(10, 3, true), 60)
	assert_eq(Boat.worth(500, 3, true), Boat.MOST + 30)
	assert_lt(Boat.worth(500, 3, false), 30)


func test_the_sea_you_see_is_the_sea_you_sail() -> void:
	var sh := FileAccess.get_file_as_string("res://shaders/beach_sea.gdshader")
	assert_true(sh.contains("0.72 * sin(p.y * 0.23 + swell.y * 1.35 + 0.9 * sin(p.x * 0.045)) + 0.28 * sin(p.y * 0.13 - p.x * 0.17 + swell.y * 0.9)"))
	assert_true(sh.contains("smoothstep(0.5, 2.6, sea - bed_at(p))"))
	assert_true(sh.contains("smoothstep(-3.6 - wall.w, 0.0, dz) * (1.0 - smoothstep(0.0, 13.0, dz))"))
	assert_almost_eq(Boat.wall(0.0), 1.0, 0.001)
	assert_almost_eq(Boat.wall(-Boat.WIDE), 0.0, 0.001)
	for i in 400:
		assert_between(Boat.swell(i * 0.7 - 60.0, i * 1.3, i * 0.37), -1.0, 1.0)


func test_the_stones_are_where_the_beach_has_them() -> void:
	for k in Beach.KNOLLS:
		assert_true(Boat.ROCKS.any(func(r: Vector4) -> bool: return Vector2(r.x, r.y).distance_to(Vector2(k.x, k.y)) < 1.5), "the umbrella at %s" % k)
	assert_true(Boat.ROCKS.any(func(r: Vector4) -> bool: return Vector2(r.x, r.y).distance_to(Beach.WHALE) < 0.1))
	assert_eq(Boat.WHALE, Beach.WHALE)


func test_there_is_a_way_in_through_all_of_it() -> void:
	var z := Boat.FROM_Z
	var last := Boat.good_line(z)
	while z > Boat.ASHORE:
		var x := Boat.good_line(z)
		assert_true(absf(x - last) / 0.5 * Boat.PACE < 11.5, "she can steer that fast at %.0f" % z)
		assert_true(Boat.clear(Vector2(x, z), Boat.HULL + 0.4), "free water at %.0f, %.0f" % [x, z])
		last = x
		z -= 0.5


func test_he_can_be_dodged_by_turning_and_by_jumping() -> void:
	# Hard over for as long as the sea is white: so far to the side of where she would have been.
	var q := Vector2.ZERO
	var f := 0.0
	var dt := 1.0 / 60.0
	for i in roundi(Boat.RISES / dt):
		f += Boat.TURN * dt
		q += Boat.way(f) * Boat.CRUISE * dt
	assert_gt(q.distance_to(Vector2(0, Boat.CRUISE * Boat.RISES)), Boat.TOSS)
	assert_gt(Boat.HOP * Boat.HOP / (2.0 * Boat.G), 1.3)


func test_where_she_begins_is_free_water() -> void:
	assert_true(Boat.clear(Boat.START, 5.0))
	assert_true(Boat.FIELD.has_point(Boat.START))
	for i in 20:
		assert_true(Boat.clear(Boat.START + Vector2(0, i), 2.0))


func test_every_line_is_short() -> void:
	var src := FileAccess.get_file_as_string("res://world/beach_boat.gd")
	for m in RegEx.create_from_string("\"([A-Z][^\"]*[.!?])\"").search_all(src):
		assert_lt(m.get_string(1).length(), 33, m.get_string(1))
