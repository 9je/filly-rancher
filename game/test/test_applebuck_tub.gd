extends GutTest
## Applejack's tubs (the owner, 2026-12-26: "lot was happening and ... depoting wasn't clear"): one stands at a time; with
## the baskets full she stops, and once the air is empty that one calls; run up to it and they tip.
const PonyScene := preload("res://actors/pony/pony.tscn")
const DT := 1.0 / 30.0

class World extends Node3D:
	func height_at(_x: float, _z: float) -> float:
		return 0.0


func test_full_baskets_and_the_tub_calls() -> void:
	var w := World.new()
	add_child_autofree(w)
	var her: Pony = PonyScene.instantiate()
	her.position = Vector3(0, 0, -4)
	w.add_child(her)
	her.setup(load("res://data/ponies/applejack.tres"))
	var you := CharacterBody3D.new()
	w.add_child(you)
	you.global_position = Vector3(0, 0, 4)
	var g: Node3D = load("res://char_games/applejack.gd").new()
	g.pony = her
	g.player = you
	g.world = w
	w.add_child(g)
	g.begin()
	for i in 40:
		g._process_game(DT, 4.0)
	assert_eq(g.tubs.map(func(t: Dictionary) -> bool: return (t.node as Node3D).visible), [true, false, false], "one tub, no second, no cup")
	g.phase = &"play"
	g.start_play()
	g.wearer = you
	g.load = g.hold - 1
	g.tubs[0].need = g.hold + 2
	g._process_game(DT, 4.0)
	assert_false(g.calling, "there is room yet")
	var apple: Dictionary = g._throw(you.global_position + Vector3(5, 0, 0), &"red", 1.0)
	g.load = g.hold
	g._process_game(DT, 4.0)
	assert_false(g.calling, "not while one is coming down")
	g._drop_flight(apple)
	for i in 90:
		g._process_game(DT, 4.0)
	assert_true(g.calling)
	assert_eq(g.flying.size(), 0, "she kicks no more till they are out")
	assert_eq(g._pips.get_child_count(), g.hold + 2, "as many over it as it wants")
	you.global_position = (g.tubs[0].at as Vector3) + Vector3(0, 0, 1.3)
	for i in 40:
		g._process_game(DT, 4.0)
	assert_eq(g.load, 0)
	assert_eq(g.tubs[0].have, g.hold)
	assert_false(g.calling)
