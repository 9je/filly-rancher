extends GutTest
## Tumble in the pony games (char_games/tumble_helper.gd; owner 2026-12-20): she walks up to
## the edge of the game to watch, calls a hint from there after HINT_AFTER seconds, and follows you
## again when it is over. She stays out of the way (owner, 2026-12-24).

const Helper := preload("res://char_games/tumble_helper.gd")


class StubTumble:
	extends Node3D
	var calls: Array = []
	func set_mode_walk_to(at: Vector3) -> void:
		calls.append(["walk", at])
	func set_mode_follow(t: Node3D) -> void:
		calls.append(["follow", t])
	func act(mood: StringName, _anim: StringName = &"") -> void:
		calls.append(["act", mood])
	func last(kind: String) -> Variant:
		for i in range(calls.size() - 1, -1, -1):
			if calls[i][0] == kind:
				return calls[i][1]
		return null


class StubGame:
	extends RefCounted
	var player: Node3D
	var pony: Node3D
	var done := false
	var running := false
	var target := Vector3.INF
	var race := Vector3.INF
	func on_ground(p: Vector3) -> Vector3:
		return Vector3(p.x, 0.0, p.z)
	func hint_point() -> Vector3:
		return target


class StubRace:
	extends StubGame
	func race_point() -> Vector3:
		return race


var _player: Node3D
var _pony: Node3D
var _tumble: StubTumble


func before_each() -> void:
	_player = Node3D.new()
	_pony = Node3D.new()
	_tumble = StubTumble.new()
	for n in [_player, _pony, _tumble]:
		add_child_autofree(n)
	_pony.global_position = Vector3(0, 0, -8)


func _helper(g: Object) -> Object:
	var h = Helper.new()
	h.game = g
	h.tumble = _tumble
	return h


func test_she_watches_from_the_edge_and_stays_there() -> void:
	var g := StubGame.new()
	g.player = _player
	g.pony = _pony
	var h = _helper(g)
	h.show_started()
	var watch: Vector3 = _tumble.last("walk")
	assert_not_null(watch, "she comes to watch when the show starts")
	assert_gt(watch.distance_to(_pony.global_position), 6.0, "outside the game")
	assert_gt(watch.distance_to(_player.global_position), 4.0, "not on top of you")
	var near := Geometry3D.get_closest_point_to_segment(watch, _player.global_position, _pony.global_position)
	assert_gt(near.distance_to(watch), 4.0, "nor between you and the pony")
	_tumble.global_position = watch
	_tumble.calls.clear()
	for i in 5:
		_player.global_position += Vector3(3, 0, 0)
		h.step(0.5)
	assert_null(_tumble.last("walk"), "you move about: she does not")
	g.target = Vector3(6, 0, 3)
	h.step(Helper.HINT_AFTER + 0.5)
	var at: Vector3 = _tumble.last("walk")
	assert_lt(at.distance_to(watch), 1.0, "a hint is a turn and a call from where she is")


func test_she_does_not_run_the_races() -> void:
	var g := StubRace.new()
	g.player = _player
	g.pony = _pony
	g.race = Vector3(0, 0, -30)
	g.running = true
	_helper(g).step(0.1)
	assert_null(_tumble.last("walk"))


func test_after_the_game_she_follows_you_again() -> void:
	var g := StubGame.new()
	g.player = _player
	g.pony = _pony
	var h = _helper(g)
	h.finished(true)
	assert_eq(_tumble.last("act"), &"happy", "a win gets her cheer")
	await wait_seconds(1.8)
	assert_eq(_tumble.last("follow"), _player, "and then she is back at your side")


func test_without_tumble_there_is_no_helper() -> void:
	var g := StubGame.new()
	g.player = _player
	g.pony = _pony
	assert_null(Helper.make(g), "no ranch, no Tumble with you: the game runs as before")


## OFF THE GROUND OF THE GAME, AND NOT ACROSS IT (owner 2026-12-31: "never stands in a minigame area").
class Walker:
	extends CharacterBody3D
	var way: Array[Vector3] = []
	var hurry := 0.0
	var hops := 0
	func set_mode_walk_route(points: Array[Vector3]) -> void:
		way = points
	func is_walking_to() -> bool:
		return not way.is_empty()
	var stood := Vector3.INF
	func set_mode_stand(at: Vector3) -> void:
		stood = at
		way = []
	func hop_past() -> bool:
		hops += 1
		return true
	func act(_mood: StringName, _anim: StringName = &"") -> void:
		pass


class LaidOut:
	extends StubGame
	var _arena_c := Vector3.INF
	var _look_done := true
	var _look_best := Vector3(10, 0, -8)
	func arena_size() -> float:
		return 7.0


func _walker(at: Vector3) -> Walker:
	var w := Walker.new()
	add_child_autofree(w)
	w.global_position = at
	return w


func test_she_runs_out_the_near_way_and_round_the_rim() -> void:
	var g := LaidOut.new()
	g.player = _player
	g.pony = _pony
	_player.global_position = Vector3(10, 0, 0)
	var h = _helper(g)
	var w := _walker(Vector3(12, 0, -4))
	h.tumble = w
	h.show_started()
	assert_gt(w.hurry, 3.0, "at a run")
	assert_gt(w.way.size(), 1)
	for p: Vector3 in w.way:
		assert_gt(p.distance_to(g._look_best), 7.5, "no step of it over the ground, which is where it is about to be laid out")
	w.global_position = w.way[-1]
	w.way = []
	h.step(0.5)
	assert_eq(w.way, [] as Array[Vector3], "there she stays")


func test_the_game_moves_onto_her_and_she_moves_off() -> void:
	var g := LaidOut.new()
	g.player = _player
	g.pony = _pony
	var h = _helper(g)
	var w := _walker(Vector3(12, 0, -4))
	h.tumble = w
	h.show_started()
	w.global_position = w.way[-1]
	w.way = []
	g._arena_c = w.global_position + Vector3(3, 0, 0)
	h.step(0.5)
	assert_gt(w.way[-1].distance_to(g._arena_c), 8.0)
	h.step(0.5)
	assert_eq(w.hops, 1, "stood against something on the way: over it")


class Trees:
	extends LaidOut
	func is_open(p: Vector3, _need := 1.0) -> bool:
		var off := p - _look_best
		return off.length() < 8.6 or off.length() > 10.6 or off.z < -8.5 or off.z > 1.5


## A wood along the rim is gone round, not cut in front of (Dash's lap, 2026-12-31).
func test_a_tree_on_the_rim_is_gone_round_the_outside() -> void:
	var g := Trees.new()
	g.player = _player
	g.pony = _pony
	_player.global_position = Vector3(10, 0, 4)
	var h = _helper(g)
	var w := _walker(g._look_best + Vector3(-1, 0, -5))
	h.tumble = w
	h.show_started()
	var was: Vector3 = w.way[0]
	for p: Vector3 in w.way:
		assert_gt(Geometry3D.get_closest_point_to_segment(g._look_best, was, p).distance_to(g._look_best), 7.0)
		was = p


class Walled:
	extends LaidOut
	var free := Callable()
	func is_open(p: Vector3, _need := 1.0) -> bool:
		return bool(free.call(p))


func _walled(free: Callable) -> Walled:
	var g := Walled.new()
	g.player = _player
	g.pony = _pony
	g.free = free
	_player.global_position = Vector3(10, 0, 4)
	return g


## (Review, 2026-12-31: she pushed at a wall by the rim for the whole game.)
func test_stuck_at_the_rim_she_takes_another_place() -> void:
	var g := _walled(func(_p: Vector3) -> bool: return true)
	var h = _helper(g)
	var w := _walker(g._look_best + Vector3(9, 0, 0))
	h.tumble = w
	h.show_started()
	var first: Vector3 = w.way[-1]
	for i in 8:
		h.in_show(0.4)
	assert_gt(w.way[-1].distance_to(first), 1.0)


func test_with_no_place_free_she_stands_where_she_is_outside() -> void:
	var g := _walled(func(_p: Vector3) -> bool: return false)
	var h = _helper(g)
	var w := _walker(g._look_best + Vector3(9, 0, 0))
	h.tumble = w
	h.show_started()
	assert_eq(w.stood, w.global_position)
	assert_true(w.way.is_empty())


func test_stuck_on_her_way_out_during_the_show_she_hops_on() -> void:
	var g := LaidOut.new()
	g.player = _player
	g.pony = _pony
	var h = _helper(g)
	var w := _walker(Vector3(12, 0, -4))
	h.tumble = w
	h.show_started()
	for i in 3:
		h.in_show(0.5)
	assert_eq(w.hops, 3)
