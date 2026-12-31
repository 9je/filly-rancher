extends GutTest
## What there is to do on a later visit to the bog, under the castle, in the caves and on the beach (docs/AREA_*.md, 2026-12-30).

const Hydra := preload("res://world/everfree_hydra.gd")
const Organ := preload("res://world/everfree_organ.gd")
const Roll := preload("res://world/caves_roll.gd")
const Turtles := preload("res://world/beach_turtles.gd")
const Deep := preload("res://world/deep_everfree.gd")
const Beach := preload("res://world/tide_beach.gd")


func test_another_kind_of_day_each_day_you_come() -> void:
	for s: GDScript in [Hydra, Roll, Turtles]:
		assert_eq(s.kind(0, -1, 9), 0, "the first time, plain")
		assert_eq(s.kind(1, 9, 9), 0, "and all that day")
		assert_eq(s.kind(1, 9, 10), 1)
		assert_eq(s.kind(2, 10, 15), 2)
		assert_eq(s.kind(3, 15, 16), 0, "and round again")
	assert_eq(Organ.kind(1, 9, 10), Organ.ROUND)
	assert_eq(Organ.kind(2, 10, 11), Organ.PLAIN)


func test_small_bits_and_more_for_better() -> void:
	assert_eq(Hydra.worth(0, 0, false), 0)
	assert_gt(Hydra.worth(8, 0, true), Hydra.worth(8, 2, true))
	assert_gt(Hydra.worth(8, 9, true), Hydra.worth(8, 0, false), "over it is better than not, however often it got you")
	assert_between(Hydra.worth(8, 0, true), 40, 120)
	assert_gt(Roll.worth(true), Roll.worth(false))
	assert_eq(Turtles.worth(0), 0)
	assert_gt(Turtles.worth(Turtles.MANY), Turtles.worth(Turtles.MANY - 1) + Turtles.PAY)
	assert_gt(Turtles.worth(Turtles.MANY), 8 * Turtles.worth(Turtles.ALONE), "it pays to stand and watch")
	assert_between(Turtles.worth(Turtles.MANY), 40, 120)
	assert_eq(Organ.worth(0), 0)
	assert_between(Organ.worth(18), 40, 120)


func test_the_nest_is_dry_and_off_the_stream() -> void:
	var b: Node3D = autofree(Beach.new())
	assert_gt(float(b.call("h", Turtles.NEST.x, Turtles.NEST.y)), Turtles.SEA + 0.4, "the sea stands in the nest")
	assert_gt(absf(Turtles.NEST.x - Beach.stream(Turtles.NEST.y)), 4.0, "the stream runs through it")


func test_the_trapdoor_is_in_the_castles_floor() -> void:
	var w := Deep.way_at(Organ.HATCH.x, Organ.HATCH.y)
	assert_lt(w.x, w.y - 1.0, "off the way")


func test_the_keys_lie_apart_and_between_the_walls() -> void:
	for i in Organ.KEY_X.size():
		assert_lt(absf(Organ.KEY_X[i]), 5.6)
		if i > 0:
			assert_gt(Organ.KEY_X[i] - Organ.KEY_X[i - 1], 2.2, "two at once")


func test_every_line_is_short_and_plain() -> void:
	var re := RegEx.create_from_string("\"([A-Z][^\"%]*[.!?])\"")
	for f: String in ["everfree_hydra", "everfree_organ", "caves_roll", "beach_turtles"]:
		var src := FileAccess.get_file_as_string("res://world/%s.gd" % f)
		assert_false(src.contains(char(0x2014)), f)
		for m in re.search_all(src):
			assert_lt(m.get_string(1).length(), 33, m.get_string(1))


func test_poison_joke_grows_at_the_side_where_she_can_walk() -> void:
	var Joke: GDScript = load("res://world/everfree_joke.gd")
	for z: float in Joke.BEDS:
		for side: float in [-1.0, 1.0]:
			var b: Vector2 = Joke.bed(Deep, z, side)
			var w := Deep.way_at(b.x, b.y)
			assert_lt(w.x, w.y, "%s is up the bank" % b)
			assert_gt(w.x, 0.9, "%s is in the middle of the way" % b)


func test_the_trees_with_faces_stand_beside_the_way_and_can_be_walked_up_to() -> void:
	var Faces: GDScript = load("res://world/everfree_faces.gd")
	for i: int in Faces.PLACES.size():
		var q: Vector2 = Faces.place(Deep, i)
		var w := Deep.way_at(q.x, q.y)
		assert_gt(w.x - w.y, 0.6, "%s is in the way" % q)
		assert_lt(w.x - w.y, Faces.NEAR - 1.0, "nopony gets near %s" % q)


func test_who_you_meet_stands_clear_of_the_way_and_in_reach_of_it() -> void:
	var Meets: GDScript = load("res://world/everfree_meets.gd")
	var m: Vector2 = Meets.MANTI
	var w := Deep.way_at(m.x, m.y)
	assert_gt(w.x, 2.4, "the manticore fills the way")
	assert_lt(w.x - w.y, Meets.NEAR - 0.8, "nopony gets near the manticore")
	var p: Vector2 = Meets.POOL
	assert_eq(Vector2(Deep.CLEARINGS[0].x, Deep.CLEARINGS[0].y), m)
	assert_eq(Vector2(Deep.CLEARINGS[1].x, Deep.CLEARINGS[1].y), p)
	w = Deep.way_at(p.x, p.y)
	assert_gt(w.x, 2.8, "the pool is in the way")
	assert_lt(w.x - w.y, 2.6, "nopony can knock")

