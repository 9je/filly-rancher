extends GutTest
## The one in the glass (world/caves_copy.gd), the two later visits (world/caves_again.gd), and what the
## valley, the heist and the caves themselves make of what you did.

const Copy := preload("res://world/caves_copy.gd")
const Again := preload("res://world/caves_again.gd")
const Tale := preload("res://world/caves_story.gd")
const Light := preload("res://world/cave_light.gd")
const Gray := preload("res://world/gray_valley.gd")


class Book:
	extends RefCounted
	var flags := {}
	var vars := {}
	func has_flag(id: String) -> bool: return bool(flags.get(id, false))
	func set_flag(id: String, on := true) -> void: flags[id] = on
	func get_var(id: String, d: Variant = 0) -> Variant: return vars.get(id, d)
	func set_var(id: String, v: Variant) -> void: vars[id] = v


func test_she_does_the_last_one_you_sent() -> void:
	assert_eq(Copy.pick(["lyra", "octavia"]), &"octavia")
	assert_eq(Copy.pick(["octavia", "maudpie", "marblepie"]), &"octavia", "never a Pie: they are there themselves")
	assert_eq(Copy.pick(["nopony_like_that"]), &"marblepie", "and only one there is a body for")
	assert_eq(Copy.pick([]), &"marblepie", "nopony sent: the one who sat there all week")


func test_the_panes_know_whom_you_sent() -> void:
	assert_eq(Tale.known(["lyra", "maudpie", "octavia"]), [&"octavia", &"lyra"] as Array[StringName], "the last one first")
	assert_eq(Tale.known([]).size(), 0)


func test_her_price_grows_by_the_day() -> void:
	var was := 0.0
	for d in 8:
		var k := Copy.gone_for(d)
		assert_gt(k, was, "day %d" % d)
		was = k
	assert_lte(Copy.gone_for(200), 0.5, "never the whole valley")


func test_one_gem_a_morning_and_none_the_first_day() -> void:
	assert_false(Copy.gem_due(5, 5, 5), "the day she came")
	assert_true(Copy.gem_due(6, 5, 5))
	assert_false(Copy.gem_due(6, 5, 6), "taken")
	assert_true(Copy.gem_due(9, 5, 6), "one, however long you were away")


func test_maud_has_a_word_for_each() -> void:
	var seen := {}
	for s in [Copy.ASKED, Copy.OUT, Copy.BACK, Copy.BROKE]:
		var w := Copy.maud_says(s, "Octavia")
		assert_false(seen.has(w))
		assert_false("—" in w)
		seen[w] = true


func test_the_later_visits_come_one_after_the_other() -> void:
	var b := Book.new()
	assert_eq(Again.due(b, 20, true), &"", "not before she is found")
	b.set_flag("caves_found")
	b.set_var("caves_day", 11)
	assert_eq(Again.due(b, 12, true), &"")
	assert_eq(Again.due(b, 13, true), &"dark")
	assert_eq(Again.due(b, 13, false), &"early", "nopony left to play with: the glass, then")
	b.set_flag(Again.DARK)
	b.set_var(Again.DARK_DAY, 13)
	assert_eq(Again.due(b, 14, true), &"")
	assert_eq(Again.due(b, 15, true), &"early")
	b.set_flag(Again.EARLY)
	assert_eq(Again.due(b, 40, true), &"", "each once")


func test_she_never_hides_beside_you() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in Again.SPOTS.size():
		for k in 20:
			var n := Again.next_spot(Again.SPOTS[i], i, rng)
			assert_ne(n, i)
			assert_gt(Again.SPOTS[n].distance_to(Again.SPOTS[i]), 11.0)


## A pony's own pace gets there in the time she leaves you.
func test_every_place_she_stands_can_be_reached() -> void:
	for i in Again.CATCH.size():
		var a := Again.CATCH[i]
		var b := Again.CATCH[(i + 1) % Again.CATCH.size()]
		var walk := a.distance_to(b) / Again.HER_PACE
		var time := walk + 0.15 + Again.lead(Again.WANT) + Again.DROP
		assert_gt(time * 5.2, a.distance_to(b) - Again.NEAR + 1.5, "%d to %d" % [i, i + 1])
	assert_lt(Again.lead(4), Again.lead(0), "and it gets quicker")


func test_the_valley_pays_while_she_stands_there() -> void:
	var b := Book.new()
	var world := RefCounted.new()
	world.set_script(_script("extends RefCounted\nvar d := 0\nfunc cycle_index() -> int: return d"))
	var ranch: Node3D = autofree(Node3D.new())
	ranch.set_script(_script("extends Node3D\nvar _world: Object\nvar _game_state: Object"))
	ranch.set("_world", world)
	var state := RefCounted.new()
	state.set_script(_script("extends RefCounted\nvar story: Object"))
	state.set("story", b)
	ranch.set("_game_state", state)
	var g: Node = autofree(Gray.new())
	g.set("ranch", ranch)
	assert_eq(g.call("_copy_gray"), 0.0)
	b.set_var(Copy.VAR, Copy.OUT)
	b.set_var(Copy.OUT_DAY, 3)
	world.set("d", 3)
	assert_eq(g.call("_copy_gray"), 0.0, "not before she stands there")
	world.set("d", 6)
	assert_almost_eq(float(g.call("_copy_gray")), Copy.gone_for(3), 0.001)
	for s in [Copy.BACK, Copy.BROKE]:
		b.set_var(Copy.VAR, s)
		assert_eq(g.call("_copy_gray"), 0.0, "and it is over")


func _script(src: String) -> GDScript:
	var s := GDScript.new()
	s.source_code = src
	s.reload()
	return s
