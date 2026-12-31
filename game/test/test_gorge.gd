extends "res://addons/gut/test.gd"
## Ghastly Gorge (world/ghastly_gorge.gd, gorge_race.gd, gorge_eel.gd, gorge_story.gd): the way through it, the time each thing in it
## gives you, and what is said.

const Gorge := preload("res://world/ghastly_gorge.gd")
const Race := preload("res://world/gorge_race.gd")
const Eel := preload("res://world/gorge_eel.gd")
const Tale := preload("res://world/gorge_story.gd")
const Dig := preload("res://world/gorge_maud.gd")

const RUN := 5.2
var gorge: Node3D
var race: Node3D


func before_each() -> void:
	gorge = Gorge.new()
	gorge.call("measure")
	race = Race.new()
	race.set("gorge", gorge)


func after_each() -> void:
	gorge.free()
	race.free()


func test_along_and_back_agree() -> void:
	for z in range(4, 316, 7):
		var m: float = gorge.call("along", gorge.call("way", gorge.call("along", Vector2(0, z))))
		assert_almost_eq(m, float(gorge.call("along", gorge.call("way", m))), 0.6)


func test_the_floor_goes_all_the_way_but_for_the_gap() -> void:
	var last := INF
	var m: float = gorge.call("along", Vector2(-7.6, 50.0))
	while m < float(gorge.get("long")) - 2.0:
		var c: Vector2 = gorge.call("way", m)
		var y: float = gorge.call("h", c.x, c.y)
		if c.y < Gorge.GAP.x - 3.0 or c.y > Gorge.GAP.y + 3.0:
			if last != INF:
				assert_lt(absf(y - last), 0.62, "a step at z %.1f" % c.y)
			last = y
		else:
			last = INF
		m += 0.5


func test_the_way_down_is_one_you_can_walk() -> void:
	for i in Gorge.RAMP.size() - 1:
		var a: Vector3 = Gorge.RAMP[i]
		var b: Vector3 = Gorge.RAMP[i + 1]
		assert_lt(absf(b.z - a.z) / Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y)), 0.75)


func test_every_stake_stands_on_the_floor() -> void:
	for z in Race.STAKES:
		var c: Vector2 = gorge.call("way", gorge.call("along", Vector2(0, z)))
		assert_lt(gorge.call("way_at", c.x, z).x, -1.5, "z %.0f" % z)
		assert_false(z > Gorge.GAP.x - 2.0 and z < Gorge.GAP.y + 2.0)


func test_an_eel_always_says_so_first() -> void:
	assert_gte(Eel.WARN, 1.2)
	var e := Eel.new()
	var was := &"in"
	for i in 900:
		var s: StringName = e.call("at_time", i / 60.0)[0]
		if s == &"lunge" and was != &"lunge":
			assert_eq(was, &"warn")
		was = s
	e.free()


## From one of them to the next there is room to stand, and past each there is time to run.
func test_there_is_time_and_room_between_the_eels() -> void:
	for i in range(1, Race.HOLES.size()):
		assert_gt(Race.HOLES[i].y - Race.HOLES[i - 1].y, 2.0 * Eel.THICK + 2.5)
	var free := 4.4 - Eel.LUNGE - Eel.HOLD
	assert_gt(free * RUN, 2.0 * Eel.THICK + 3.0)


func test_there_is_a_stone_for_every_wind() -> void:
	# From one to the next at a run, in the time it is still or only whistling.
	var still := Race.GUST.x + Race.GUST.y
	for i in range(1, Race.LEES.size()):
		var a := Vector2(Race.LEES[i - 1].x, Race.LEES[i - 1].y)
		assert_lt(a.distance_to(Vector2(Race.LEES[i].x, Race.LEES[i].y)) / RUN, still, "stone %d" % i)
	for l in Race.LEES:
		var m: float = gorge.call("along", Vector2(l.x, l.y))
		var against: Vector2 = ((gorge.call("way", m - 3.0) as Vector2) - (gorge.call("way", m + 3.0) as Vector2)).normalized()
		assert_true(race.call("sheltered", Vector2(l.x, l.y) + against * 2.2, against), "behind the stone at %.0f" % l.y)
		assert_false(race.call("sheltered", Vector2(l.x, l.y) - against * 2.2, against), "before the stone at %.0f" % l.y)
	assert_eq(race.call("wind_at", 0.1), 0.0)
	assert_eq(race.call("wind_at", still + 0.1), 2.0)


func test_medals() -> void:
	assert_true(Race.MEDALS[0] < Race.MEDALS[1] and Race.MEDALS[1] < Race.MEDALS[2])
	assert_eq(Tale.PAID.size(), Race.MEDALS.size() + 1)
	assert_eq(Race.clock_text(78.34), "1:18.3")


func test_every_sound_is_there() -> void:
	for f: String in race.call("sounds"):
		assert_true(ResourceLoader.exists(f), f)


func test_what_is_said() -> void:
	for path: String in ["res://world/gorge_story.gd", "res://world/gorge_race.gd", "res://world/ghastly_gorge.gd", "res://world/gorge_eel.gd", "res://world/gorge_maud.gd"]:
		var text := FileAccess.get_file_as_string(path)
		assert_false(text.contains(char(0x2014)) or text.contains(char(0x2013)), path)
	var say := RegEx.create_from_string("bark\\(\"[a-z]+\", \"([^\"]+)\"")
	for m in say.search_all(FileAccess.get_file_as_string("res://world/gorge_story.gd")):
		assert_lte(m.get_string(1).length(), 32, m.get_string(1))
	for s in Tale.MAUD_SAYS:
		assert_lte(s.length(), 32, s)


func test_the_visitors_are_ponies_there_are() -> void:
	for id in Tale.VISITORS:
		assert_true(ResourceLoader.exists("res://data/ponies/%s.tres" % id), id)


# --- "What eel?" (world/gorge_maud.gd) ---------------------------------------------------------------------

func test_what_maud_says_is_short() -> void:
	for all: Array in [Dig.WORDS, Dig.SHOVED_SAYS, Dig.INSIDE_SAYS, Dig.RUN_SAYS]:
		for s: String in all:
			assert_lte(s.length(), 32, s)


func test_shoved_she_is_out_of_that_one_and_not_in_the_next() -> void:
	assert_eq(Dig.WARNS.size(), Dig.STOPS.size())
	for k in Dig.STOPS:
		var z := Race.HOLES[k].y + Dig.SHOVED
		for i in Race.HOLES.size():
			assert_gt(absf(Race.HOLES[i].y - z), Eel.THICK + 0.6, "from hole %d, at hole %d" % [k, i])


func test_there_is_time_to_shove_her() -> void:
	for w in Dig.WARNS:
		assert_gte(w, Eel.WARN)


## Where the mother breaks out no small one does, and from where you see her there is time to stop.
func test_the_way_home_can_be_run() -> void:
	for b in Dig.BREAKS:
		for q in Race.HOLES:
			assert_gt(absf(q.y - b.x), 2.0, "%s at %s" % [b, q])
	for i in range(1, Dig.BREAKS.size()):
		assert_gt(Dig.BREAKS[i - 1].x - Dig.BREAKS[i].x, Dig.SEES + 3.0)
	assert_gt((Dig.SEES - 1.72 * Eel.THICK) / 7.8, 0.9)
	assert_lt(Dig.BREAKS[0].x + 2.0, Dig.EGG_AT.y)


func test_bitten_on_the_way_home_you_do_not_gain_by_it() -> void:
	race.set("homeward", true)
	var e := Node3D.new()
	for q in Race.HOLES:
		e.position = Vector3(0, 0, q.y)
		assert_gt(Race.STAKES[race.call("_back_to", e)], q.y)
	race.set("homeward", false)
	for q in Race.HOLES:
		e.position = Vector3(0, 0, q.y)
		assert_lt(Race.STAKES[race.call("_back_to", e)], q.y)
	e.free()
