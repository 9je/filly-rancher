extends Node3D
## THE TWO POOLS (playtest 2026-12-24: "behind like a building, and then there was like a pool, I don't know
## what that thing was, and there's a tall thing next to it").
## That one is RnL's diving pool, behind the houses on the west street: a grandstand, the water, and a painted
## square post 6 m high with nothing on it to say it is for diving. It has its boards and its ladder now.
## The other lies behind the hospital: its rim was a black and white test card, level with the water, with
## nothing beside it. The rim is stone now (rnl_world.gd _stone_rim), and patients lie by it.

const GameProps := preload("res://world/game_props.gd")
const ApplesScript := preload("res://world/appleloosa.gd")
const LayersScript := preload("res://world/collision_layers.gd")

const GROUND := -99.0
const HOSPITAL_WATER := 2.64
## [prop, x, y (GROUND: on it), z, turn, size, does she bump into it]
const SET := [
	# The tower stands at x -30.1..-29.3, z -1.2..-0.4, and its top is at 7.5; the water starts at z 1.
	[&"ramp_deck", -29.7, 7.52, 1.0, 0.0, Vector3(0.5, 0.7, 1.15), false], [&"ramp_deck", -29.7, 4.0, 0.7, 0.0, Vector3(0.5, 0.7, 0.9), false],
	[&"dig_ladder", -29.7, 1.15, -1.42, 0.0, Vector3(0.85, 0.82, 0.85), false], [&"dig_ladder", -29.7, 4.32, -1.42, 0.0, Vector3(0.85, 0.82, 0.85), false],
	[&"track_flag", -32.4, GROUND, 0.2, 2.6, Vector3.ONE * 0.8, false], [&"track_flag", -32.4, GROUND, 11.4, 3.6, Vector3.ONE * 0.8, false],
	[&"towel", -34.6, 2.14, 3.2, 0.3, Vector3.ONE, false], [&"towel", -33.9, 1.65, 8.6, 1.4, Vector3.ONE, false],
	[&"chaise", 43.4, GROUND, -65.0, 0.15, Vector3.ONE, true], [&"chaise", 50.6, GROUND, -65.1, -0.2, Vector3.ONE, true],
	[&"bch_umbrella", 45.4, GROUND, -65.6, 0.5, Vector3.ONE, false], [&"bch_umbrella", 52.6, GROUND, -65.7, 2.1, Vector3.ONE, false],
	[&"towel", 47.5, GROUND, -64.2, 0.6, Vector3.ONE, false], [&"nurse_cart", 38.2, GROUND, -60.4, 1.4, Vector3.ONE, true],
	[&"lotus", 42.3, HOSPITAL_WATER, -61.2, 0.0, Vector3.ONE, false], [&"lotus", 53.2, HOSPITAL_WATER, -59.6, 1.0, Vector3.ONE, false],
	[&"lotus", 52.6, HOSPITAL_WATER, -60.5, 2.2, Vector3.ONE * 0.8, false],
]


func setup(height_at: Callable) -> void:
	name = "Pools"
	for r: Array in SET:
		var n := GameProps.make(r[0])
		add_child(n)
		var y: float = r[2] if r[2] != GROUND else float(height_at.call(r[1], r[3]))
		n.global_transform = Transform3D(Basis(Vector3.UP, r[4]).scaled_local(r[5]), Vector3(r[1], y, r[3]))
		if r[6]:
			ApplesScript.solid(n, LayersScript.PROPS)
