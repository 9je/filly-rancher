extends GutTest
## Minuette's, the Doctor's, Flitter's and Night Light's games as they are since 2026-12-27: never the same turn twice
## running, and the rule each hangs on.
const MINUETTE := preload("res://char_games/minuette.gd")
const DOCTOR := preload("res://char_games/drwhooves.gd")
const FLITTER := preload("res://char_games/flitter.gd")
const NIGHTLIGHT := preload("res://char_games/nightlight.gd")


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
	for script: GDScript in [MINUETTE, DOCTOR, FLITTER, NIGHTLIGHT]:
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
