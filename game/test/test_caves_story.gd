extends GutTest
## The crystal caves (world/crystal_caves.gd, cave_light.gd, caves_story.gd): when they open, that the
## light's order has no hole in it, and that the ground agrees with it.

const Caves := preload("res://world/crystal_caves.gd")
const Light := preload("res://world/cave_light.gd")
const Tale := preload("res://world/caves_story.gd")


class Book:
	extends RefCounted
	var flags := {}
	var vars := {}
	func has_flag(id: String) -> bool: return flags.has(id)
	func set_flag(id: String) -> void: flags[id] = true
	func get_var(id: String, d: Variant = 0) -> Variant: return vars.get(id, d)
	func set_var(id: String, v: Variant) -> void: vars[id] = v


class State:
	extends RefCounted
	var story := Book.new()


class Farm:
	extends Node3D
	var _game_state := State.new()
	var _deep: Object = null
	var gone: Array = []
	func _delivered_named_ids() -> Array: return gone


func _tale(ranch: Node3D) -> Node3D:
	var t: Node3D = autofree(Tale.new())
	t.set("ranch", ranch)
	return t


func test_it_waits_for_day_five_and_for_daylight() -> void:
	var r: Node3D = autofree(Farm.new())
	var t := _tale(r)
	t.set("_phase", 1)
	t.set("_day", 3)
	assert_false(t.call("due"), "Day 4 is too soon")
	t.set("_day", 4)
	assert_true(t.call("due"), "Day 5")
	t.set("_phase", Tale.WorldStateScript.Phase.NIGHT)
	assert_false(t.call("due"), "not by night")
	assert_false(t.call("is_open"), "the wall stands")


func test_the_wall_is_eaten_once() -> void:
	var r: Node3D = autofree(Farm.new())
	var t := _tale(r)
	t.set("_phase", 1)
	t.set("_day", 9)
	r.get("_game_state").story.set_flag(Tale.MET)
	assert_false(t.call("due"))
	assert_true(t.call("is_open"), "and stays open, by any day's light")


func test_who_is_in_the_glass() -> void:
	var r: Node3D = autofree(Farm.new())
	var t := _tale(r)
	assert_eq(t.call("colors"), Tale.STRANGERS, "nopony sent: strangers")
	r.set("gone", ["octavia", "maudpie"])
	assert_eq((t.call("colors") as Array).size(), 2)
	assert_true(t.call("sent", &"maudpie"), "she is not at the mouth then")


## Every step but the last ones is reached from a gem that has light by then.
func test_the_light_is_never_out_of_reach() -> void:
	var lit := {}
	for s in Light.STEPS.size():
		for k: int in Light.HANDED:
			if k <= s:
				lit[Light.HANDED[k]] = true
		var from: int = Light.STEPS[s][2]
		assert_true(from < 0 or lit.has(from), "step %d comes from a lit gem" % s)
		if Light.STEPS[s][0] == &"gem":
			lit[Light.STEPS[s][1]] = true
	assert_eq(lit.size(), Light.GEMS.size(), "and every gem has its turn")


func test_every_gem_stands_on_firm_floor() -> void:
	var c: Node3D = autofree(Caves.new())
	for p: Vector2 in Light.GEMS + Light.GATES + Light.PANES:
		var folded := Vector2(Caves.fold(p.x, p.y), p.y)
		assert_lt(Caves.way_at(folded.x, folded.y).x, -0.8, "%s is off the wall" % p)
		assert_lt(Caves.gap(folded.x, folded.y), 0.05, "%s is not over the drop" % p)
		assert_gt(float(c.call("h", p.x, p.y)), Caves.base(p.y) - 0.8)


func test_behind_the_glass_is_the_front_again() -> void:
	var c: Node3D = autofree(Caves.new())
	assert_almost_eq(float(c.call("h", 12.0, 115.0)), float(c.call("h", 4.0, 115.0)), 0.001)
	assert_almost_eq(float(c.call("h", 13.0, 76.0)), float(c.call("h", 9.0, 76.0)), 0.001)
	assert_eq(Caves.fold(12.0, 60.0 - 12.0), 12.0, "but only behind a glass")


## The grown ways start and end on a ledge, and cross the drop between.
func test_the_ways_reach_both_sides() -> void:
	for line: Array in [Light.WAY_A, Light.WAY_B]:
		for p: Vector2 in [line[0], line[line.size() - 1]]:
			assert_lt(Caves.gap(p.x, p.y), 0.05, "%s is on a ledge" % p)
	assert_gt(Caves.gap(Light.WAY_B[1].x, Light.WAY_B[1].y), 0.9)


func test_what_they_say_is_short() -> void:
	for s: String in Tale.CALLS:
		assert_lte(s.length(), 32, s)


func test_every_model_is_read_ahead() -> void:
	var named: PackedStringArray = Caves.MODELS.split(" ")
	for f: String in DirAccess.get_files_at("res://assets/models/games/"):
		if f.begins_with("cv_") and f.ends_with(".glb"):
			assert_true(f.trim_prefix("cv_").trim_suffix(".glb") in named, f)
	for id in named:
		assert_true(ResourceLoader.exists("res://assets/models/games/cv_%s.glb" % id), id)


func test_the_wall_says_why_it_is_shut() -> void:
	var r: Node3D = autofree(Farm.new())
	var t := _tale(r)
	t.set("_plug", autofree(Node3D.new()))
	t.set("_phase", 1)
	t.set("_day", 1)
	assert_string_contains(t.call("wall_word"), "Not today")
	t.set("_day", 6)
	assert_eq(t.call("wall_word"), "", "he is on his way to you")
	t.set("_phase", Tale.WorldStateScript.Phase.NIGHT)
	assert_string_contains(t.call("wall_word"), "by day")
	r.get("_game_state").story.set_flag(Tale.MET)
	assert_eq(t.call("wall_word"), "", "it is gone")
