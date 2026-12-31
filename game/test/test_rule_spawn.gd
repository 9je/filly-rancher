extends GutTest
## The watch's rule for where a pony's game is laid out (systems/watch/rule_spawn.gd): open ground says nothing; a rock on it, a
## roof over it, a hill under it, a wall round a place of hers or round you, and herself in a rock each say theirs.

const Rule := preload("res://systems/watch/rule_spawn.gd")


class Game:
	extends Node3D
	var pony: Node3D
	var _arena_c := Vector3.ZERO
	var slope := 0.0
	func arena_size() -> float: return 5.0
	func ground(x: float, _z: float) -> float: return maxf(0.0, x - 2.0) * slope


var game: Game
var you: Node3D


func before_each() -> void:
	RnlLayout.active = false
	_box(Vector3(120, 1, 120), Vector3(0, -0.5, 0), CollisionLayers.TERRAIN)
	game = Game.new()
	game.pony = Node3D.new()
	game.add_child(game.pony)
	add_child_autofree(game)
	you = Node3D.new()
	add_child_autofree(you)
	you.position = Vector3(12, 0, 0)


func _box(size: Vector3, at: Vector3, layer := CollisionLayers.PROPS) -> void:
	var b := StaticBody3D.new()
	b.name = "Box"
	b.collision_layer = layer
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	b.add_child(cs)
	add_child_autofree(b)
	b.position = at


func _judge(places: Array[Vector3] = [], usec := 0) -> Array:
	await wait_physics_frames(2)
	var l := Rule.Look.new()
	l.set_up(game, you, places, true)
	var n := 0
	while not l.go_on(usec) and n < 100000:
		n += 1
	return l.faults.map(func(f: Dictionary) -> String: return f.what)


func test_open_ground() -> void:
	assert_eq(await _judge([Vector3(-4, 0, 2)] as Array[Vector3]), [])


func test_a_little_at_a_time_is_the_same() -> void:
	_box(Vector3(1, 3, 1), Vector3(2, 1, 0))
	assert_eq(await _judge([], 100), ["a thing stands on a game's ground"])


func test_a_thing_beside_it_is_no_matter() -> void:
	_box(Vector3(1, 3, 1), Vector3(0, 1, 7))
	assert_eq(await _judge(), [])


func test_a_roof() -> void:
	_box(Vector3(14, 0.3, 14), Vector3(0, 5, 0))
	assert_eq(await _judge(), ["a game under a roof or a hill"])


func test_a_high_bough_over_the_edge_is_no_matter() -> void:
	_box(Vector3(1.5, 0.3, 1.5), Vector3(4, 7, 0))
	assert_eq(await _judge(), [])


func test_a_steep_side_and_ground_that_is_not_there() -> void:
	game.slope = 1.4
	var got := await _judge()
	assert_has(got, "a game on ground too steep to walk")
	assert_has(got, "a game's ground is not where it is drawn")


func test_she_stands_in_a_thing() -> void:
	_box(Vector3(1, 3, 1), Vector3(0, 1, 0))
	assert_has(await _judge(), "she stands in a thing")


func test_a_place_behind_a_wall_is_walked_round_to_but_not_seen() -> void:
	_box(Vector3(6, 3, 0.4), Vector3(0, 1, 6.5))
	assert_eq(await _judge([Vector3(0, 0, 7.8)] as Array[Vector3]), ["a place of a game cannot be seen from its middle"])


func test_a_place_shut_in_cannot_be_walked_to() -> void:
	for d: Vector3 in [Vector3(3, 0, 0), Vector3(-3, 0, 0)]:
		_box(Vector3(0.6, 3, 6.6), Vector3(0, 1, 11) + d)
	for d: Vector3 in [Vector3(0, 0, 3), Vector3(0, 0, -3)]:
		_box(Vector3(6.6, 3, 0.6), Vector3(0, 1, 11) + d)
	assert_has(await _judge([Vector3(0, 0, 11)] as Array[Vector3]), "a place of a game cannot be walked to")


## THE WHOLE GROUND IS LOOKED AT, NOT 24 POINTS OF IT (char_game.gd solids_on(); 302 grounds in 1268 had something on them,
## spawn_sweep.gd, 2026-12-31): a post between the points, eaves over the edge.
class Real:
	extends "res://char_games/char_game.gd"
	func arena_size() -> float: return 7.0


func _middle() -> Vector3:
	var g := Real.new()
	g.pony = Node3D.new()
	g.add_child(g.pony)
	add_child_autofree(g)
	await wait_physics_frames(2)
	return g.arena(g.arena_size())


func test_she_lays_it_out_clear_of_a_post_between_the_points() -> void:
	var post := Vector3(cos(0.26), 0, sin(0.26)) * 5.95
	_box(Vector3(0.3, 3, 0.3), post + Vector3(0, 1.5, 0))
	var mid := await _middle()
	assert_gt(Vector2(mid.x - post.x, mid.z - post.z).length(), 6.4)


func test_she_lays_it_out_clear_of_eaves() -> void:
	_box(Vector3(1.2, 0.3, 1.2), Vector3(5.74, 1.9, 1.53))
	var mid := await _middle()
	assert_gt(Vector2(mid.x - 5.74, mid.z - 1.53).length(), 6.4)


func test_open_ground_is_where_she_stands() -> void:
	assert_eq(await _middle(), Vector3.ZERO)


## NEVER A GAME FAR AWAY (review of 7a39a199, 2026-12-31: play began with you up to 37 m from it), room for it there or not.
func test_with_no_room_near_she_does_not_go_far() -> void:
	RnlLayout.active = true
	var g := Real.new()
	g.pony = Node3D.new()
	g.add_child(g.pony)
	add_child_autofree(g)
	g.pony.global_position = Vector3(48, 0, -44)
	await wait_physics_frames(2)
	var mid: Vector3 = g.arena(g.arena_size())
	RnlLayout.active = false
	assert_lte(Vector2(mid.x - 48.0, mid.z + 44.0).length(), 16.5)


## A straight game's lane neither, nor over a shut fence.
func test_a_lane_no_farther_and_not_over_a_shut_fence() -> void:
	for i in 9:
		_box(Vector3(60, 3, 0.3), Vector3(0, 1.5, -20.0 + 4.0 * i))
	var g := await _real()
	var lane: Array = g.clear_lane(Vector3.BACK, 8.5, 8.5)
	assert_lte(Vector2(lane[0].x, lane[0].z).length(), 16.5)
	g = await _real()
	g.shut_between = func(a: Vector3, b: Vector3) -> bool: return (a.x > 3.0) != (b.x > 3.0)
	_box(Vector3(6, 3, 6), Vector3(-4, 1.5, 0))
	assert_lte((g.clear_lane(Vector3.BACK, 8.5, 8.5)[0] as Vector3).x, 3.0)


class Goer:
	extends Node3D
	var to := Vector3.INF
	func dash_to(at: Vector3, _speed: float) -> void: to = at
	func is_dashing() -> bool: return to != Vector3.INF


func _real() -> Real:
	var g := Real.new()
	g.pony = Goer.new()
	g.add_child(g.pony)
	g.player = Node3D.new()
	g.add_child(g.player)
	add_child_autofree(g)
	await wait_physics_frames(2)
	return g


## THE FIELD NEXT DOOR IS NOT YOURS YET: with the roomier ground past a shut fence she lays it on this side, past an open one there.
func test_not_over_a_shut_fence() -> void:
	_box(Vector3(9, 3, 9), Vector3(-6.0, 1.5, 0))
	var open_ := await _real()
	assert_gt(open_.arena(7.0).x, 3.0, "with the gate open the clear side")
	var shut := await _real()
	shut.shut_between = func(a: Vector3, b: Vector3) -> bool: return (a.x > 3.0) != (b.x > 3.0)
	assert_lte(shut.arena(7.0).x, 3.0)


## Neither show nor play while you are nowhere near its ground, whoever you stand by; and there is a light on it.
func test_it_waits_for_you_at_its_ground() -> void:
	var g := await _real()
	g._arena_c = Vector3(16, 0, 0)
	g._look_r = 7.0
	for i in 300:
		g._process_game(1.0 / 60.0, 1.0)
	assert_true(g.waiting())
	assert_true(is_instance_valid(g._way_ring))
	g.player.position = Vector3(6, 0, 0)
	g.pony.position = Vector3(8, 0, 0)
	for i in 30:
		g._process_game(1.0 / 60.0, 2.0)
	assert_false(g.waiting())
	g.player.position = Vector3(-20, 0, 0)
	for i in 900:
		g._process_game(1.0 / 60.0, 2.0)
	assert_eq(g.phase, &"show", "you left in the middle of it: play waits too")
	g.player.position = Vector3(6, 0, 0)
	for i in 900:
		g._process_game(1.0 / 60.0, 2.0)
	assert_eq(g.phase, &"play")


class Placed:
	extends Real
	func her_place() -> Vector3: return Vector3(6, 0, 0)


## Where she begins from she walks to while it waits: not set down there before your eyes (Minuette 22 times of 22, 2026-12-31).
func test_she_walks_to_where_she_begins() -> void:
	var g := Placed.new()
	g.pony = Goer.new()
	g.add_child(g.pony)
	g.player = Node3D.new()
	g.add_child(g.player)
	var cam := Camera3D.new()
	cam.position = Vector3(3, 2, 12)
	g.add_child(cam)
	add_child_autofree(g)
	cam.make_current()
	await wait_physics_frames(2)
	for i in 60:
		g._process_game(1.0 / 60.0, 4.0)
	assert_true(g.waiting(), "she is not there yet")
	assert_eq(g.pony.position, Vector3.ZERO, "nor set down there in the picture")
	g.pony.position = Vector3(5.8, 0, 0)
	for i in 10:
		g._process_game(1.0 / 60.0, 4.0)
	assert_false(g.waiting())


## You are at the place and she is forty metres off: she comes, however far (Pokey and Bon Bon never began, 2026-12-31).
func test_she_comes_to_it_from_far_off() -> void:
	var g := Placed.new()
	g.pony = Goer.new()
	g.add_child(g.pony)
	g.player = Node3D.new()
	g.add_child(g.player)
	var cam := Camera3D.new()
	cam.position = Vector3(5, 2, 12)
	g.add_child(cam)
	add_child_autofree(g)
	cam.make_current()
	g.player.position = Vector3(5, 0, 0)
	g.pony.position = Vector3(45, 0, 0)
	await wait_physics_frames(2)
	for i in 30:
		g._process_game(1.0 / 60.0, 40.0)
	assert_eq(g.pony.to, Vector3(6, 0, 0))


func test_the_rule_says_so() -> void:
	var g := await _real()
	g._arena_c = Vector3(37, 0, 0)
	assert_eq(Rule.far_faults(g, g.player).size(), 1)
	g._arena_c = Vector3(12, 0, 0)
	assert_eq(Rule.far_faults(g, g.player).size(), 0)


func test_the_lie_of_the_land_is_not_a_thing_on_it() -> void:
	_box(Vector3(9, 1, 9), Vector3(3, -0.07, 0), CollisionLayers.TERRAIN)
	assert_eq(await _middle(), Vector3.ZERO)
