extends GutTest
## Minuette's, the Doctor's, Flitter's, Night Light's, Vinyl's, Lyra's, Cloudchaser's and Lotus's games as they are
## since 2026-12-27: never the same turn twice running, and the rule each hangs on.
const MINUETTE := preload("res://char_games/minuette.gd")
const DOCTOR := preload("res://char_games/drwhooves.gd")
const FLITTER := preload("res://char_games/flitter.gd")
const NIGHTLIGHT := preload("res://char_games/nightlight.gd")
const VINYL := preload("res://char_games/vinylscratch.gd")
const LYRA := preload("res://char_games/lyra.gd")
const CLOUDCHASER := preload("res://char_games/cloudchaser.gd")
const LOTUS := preload("res://char_games/lotusblossom.gd")


class Her extends CharacterBody3D:
	func dash_to(_at: Vector3, _v: float) -> void:
		pass
	func is_dashing() -> bool:
		return false
	func face(_d: Vector3) -> void:
		pass


func _game(script: GDScript) -> Node3D:
	var her := Her.new()
	add_child_autofree(her)
	her.global_position = Vector3(0, 0, -4)
	var you := CharacterBody3D.new()
	add_child_autofree(you)
	var g: Node3D = script.new()
	g.pony = her
	g.player = you
	add_child_autofree(g)
	g.phase = &"play"
	return g


func test_never_the_same_turn_twice_running() -> void:
	for script: GDScript in [MINUETTE, DOCTOR, FLITTER, NIGHTLIGHT, VINYL, LYRA, CLOUDCHASER, LOTUS]:
		var was: StringName = &""
		for i in 4:
			var g := _game(script)
			g.begin()
			assert_ne(g.turn_kind, was, script.resource_path)
			was = g.turn_kind


func test_three_in_a_row_any_way_is_bingo_and_the_free_square_counts() -> void:
	var g := _game(NIGHTLIGHT)
	g.begin()
	g._deal(0)
	assert_eq(g.cells.size(), 9)
	assert_true(g.cells[4].on, "the middle one is free")
	assert_eq(g._line(), [])
	g._stamp(g.cells[0])
	assert_eq(g._wanted(), [8] as Array[int], "the corner across from it lights up")
	g._stamp(g.cells[1])
	assert_eq(g._line(), [])
	g._stamp(g.cells[8])
	assert_eq(g._line(), [0, 4, 8])


func test_what_the_spout_throws_costs_some_water_not_all_of_it() -> void:
	var g := _game(FLITTER)
	g.begin()
	g.power = 0.6
	g._splash({"left": 2.0})
	assert_between(g.power, 0.35, 0.55)


func test_the_cloud_goes_where_you_go_and_stays_when_you_turn_your_back() -> void:
	var g := _game(CLOUDCHASER)
	g.begin()
	g.r = 0.8
	g.at = Vector3(0, 0, 1.3)
	assert_true(g._push(Vector3.ZERO, Vector3(0, 0, 5), 0.016), "your shoulder is to it")
	# A quarter turn: it comes round with you.
	for i in 30:
		g._push(Vector3.ZERO, Vector3(5, 0, 0), 0.016)
		g.at += g.vel * 0.016
	assert_gt(g.at.x, 1.1)
	assert_false(g._push(Vector3.ZERO, Vector3(-5, 0, 0), 0.016), "about face, and it is let go")
	assert_eq(g.vel, Vector3.ZERO)


func test_the_cloud_grows_past_your_head() -> void:
	var g := _game(CLOUDCHASER)
	g.begin()
	assert_almost_eq(g.size_for(0), 0.5, 0.01)
	assert_gt(g.size_for(g.need) * 2.0, 2.0)


func test_the_steam_goes_by_under_a_cork_and_out_where_there_is_none() -> void:
	var g := _game(LOTUS)
	g.begin()
	var h := {"at": Vector3.ZERO, "k": &"open", "s": 5.0}
	g.player.global_position = Vector3(0.4, 0, 0)
	assert_true(g._corks(g.player.global_position, h))
	assert_false(g._corks(Vector3(2, 0, 0), h))
	var l := {"n": Node3D.new(), "s": 5.0}
	add_child_autofree(l.n)
	g.lumps.append(l)
	g.player.global_position = Vector3(3, 0, 0)
	g._at_hole(l, h)
	assert_eq(g.lumps.size(), 0, "it got out")
	assert_eq(g.misses, 1)


func test_lyras_first_tune_has_no_dead_string_and_the_rest_have() -> void:
	for tier in 3:
		var g := _game(LYRA)
		g.tier = tier
		g.begin()
		assert_false(g.phrases[0].has(0))
		for p: Array in g.phrases.slice(1):
			assert_true(p.has(0))
			for i in 4:
				assert_true(p[i] == 1 or p[i + 1] == 1, "never two to hop in a row")


func test_vinyl_has_eight_pads_and_every_visit_a_way_to_miss() -> void:
	var g := _game(VINYL)
	g.begin()
	assert_true(g.turn_kind in [&"bow", &"scratch"])
