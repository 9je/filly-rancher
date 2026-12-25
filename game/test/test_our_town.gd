extends GutTest
## A STRAIGHTER ROAD (world/our_town.gd): the line, when it is offered and when not, the row, who lives in it, and the
## shader the drum is put into.

const Town := preload("res://world/our_town.gd")
const Job := preload("res://world/improve_road.gd")
const GameProps := preload("res://world/game_props.gd")


func test_the_line_measures_there_and_back() -> void:
	for p: Vector2 in [Vector2(0, 0), Vector2(20, -3), Vector2(61, 5.5)]:
		assert_almost_eq(Town.along(Town.flat(p.x, p.y)), p, Vector2.ONE * 0.001)
	assert_gt(Town.flat(30, 4).y, Town.flat(30, -4).y, "to the right is south")


func test_the_nose_points_down_the_road() -> void:
	var nose := -Basis(Vector3.UP, Town.heading()).z
	assert_almost_eq(Vector2(nose.x, nose.z), Town.dir(), Vector2.ONE * 0.001)
	var back := -Basis(Vector3.UP, Town.heading(-1.0)).z
	assert_almost_eq(Vector2(back.x, back.z), -Town.dir(), Vector2.ONE * 0.001)
	assert_almost_eq(Town.YAW, Town.heading(), 0.02)


## Only for the one who sat down to tea, after two of her jobs, and never on a day that had one.
func test_it_is_offered_and_never_forced() -> void:
	assert_true(Town.comes("steward", false, 2, 2, 9, 10, 1))
	assert_true(Town.comes("steward", false, 0, 4, -1, 10, 1))
	for no: Array in [["heist", false, 2, 2, 9, 10, 1], ["", false, 6, 9, 9, 10, 1], ["steward", true, 2, 2, 9, 10, 1], ["steward", false, 1, 1, 9, 10, 1],
			["steward", false, 2, 2, 10, 10, 1], ["steward", false, 2, 2, 9, 10, 3]]:
		assert_false(Town.comes(no[0], no[1], no[2], no[3], no[4], no[5], no[6]), str(no))


func test_the_fronts_look_across_the_road_and_leave_it_free() -> void:
	for i in Town.MANY:
		var out := Basis(Vector3.UP, Town.face_road(i)).z
		var in_ := Town.flat(0, 0) - Town.flat(0, Town.side(i))
		assert_almost_eq(Vector2(out.x, out.z), in_, Vector2.ONE * 0.001)
	assert_gt(Town.PONY_U, 3.5, "the drum goes by them")
	assert_gt(Town.ROW[0], 16.5, "and it stops before the first")
	assert_lt(Town.ROW[-1], Job.STOPS)


func test_it_stops_an_inch_from_her_nose() -> void:
	assert_lt(Job.STOPS + Town.R, Job.HER_S - 0.8)
	assert_gt(Job.STOPS + Town.R, Job.HER_S - 1.6)
	assert_gt(Job.STOPS + Town.R, Job.RIBBON_S, "and through the ribbon")


## Never the same pony twice, and in the row she has half her color.
func test_who_lives_there() -> void:
	var seen := {}
	for batch in 6:
		for i in Town.MANY:
			var k := str(Town.look_of(i, batch, true))
			assert_false(seen.has(k), "%d of row %d has been before" % [i, batch])
			seen[k] = true
			var was := Color(str(Town.look_of(i, batch, false).coat))
			assert_lt(Color(str(Town.look_of(i, batch, true).coat)).s, was.s * 0.7)


func test_all_ten_come_out_of_the_three_houses() -> void:
	var all: Array = []
	for w: Array in Job.WHOSE:
		all.append_array(w)
	assert_eq(all.size(), Town.MANY)
	assert_eq(Town.HOUSES.size(), Job.WHOSE.size())


func test_the_drum_fits_into_both_shaders() -> void:
	for path: String in ["res://shaders/toon.gdshader", "res://shaders/outline.gdshader"]:
		var s := Town.roll_shader(load(path))
		assert_string_contains(s.code, "rolled(")
		assert_eq(s.code.count("void vertex() {"), 1)


func test_the_props_have_their_parts() -> void:
	for a: Array in [[&"rd_roller", ["Drum", "Body", "Wheels"]], [&"rd_ribbon", ["L", "R", "Posts"]], [&"rd_front", []], [&"rd_slab", []], [&"rd_print", []], [&"rd_bell", []]]:
		var n := GameProps.make(a[0])
		for part: String in a[1]:
			assert_not_null(n.find_child(part, true, false), "%s %s" % [a[0], part])
		n.free()
