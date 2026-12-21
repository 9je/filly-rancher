extends GutTest
## Tumble in the pony games (char_games/tumble_helper.gd; owner 2026-12-20): she walks up to
## watch the show, sniffs at the target of a hunt after HINT_AFTER seconds, races in a race,
## and follows you again when the game is over.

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


func test_she_watches_beside_you_then_sniffs_out_the_target() -> void:
	var g := StubGame.new()
	g.player = _player
	g.pony = _pony
	var h = _helper(g)
	h.show_started()
	var watch: Vector3 = _tumble.last("walk")
	assert_not_null(watch, "she walks up when the show starts")
	assert_almost_eq(Vector2(watch.x, watch.z).distance_to(Vector2.ZERO), 2.35, 0.3,
		"beside you, not on top of you or off at the pony")
	g.target = Vector3(6, 0, 3)
	_tumble.calls.clear()
	h.step(Helper.HINT_AFTER - 0.5)
	assert_null(_tumble.last("walk"), "no hint before HINT_AFTER: the player gets to look first")
	h.step(1.0)
	var at: Vector3 = _tumble.last("walk")
	assert_not_null(at, "after HINT_AFTER she goes to it")
	assert_lt(at.distance_to(g.target), 1.5, "she stands at the target (%s)" % str(at))
	assert_gt(at.distance_to(g.target), 0.5, "...just short of it, pointing, not standing on it")
	g.target = Vector3.INF
	_tumble.calls.clear()
	h.step(30.0)
	assert_null(_tumble.last("walk"), "found: no more hints")


func test_in_a_race_she_runs_for_the_finish() -> void:
	var g := StubRace.new()
	g.player = _player
	g.pony = _pony
	g.race = Vector3(0, 0, -30)
	var h = _helper(g)
	h.step(0.1)
	assert_null(_tumble.last("walk"), "not before the race is on")
	g.running = true
	h.step(0.1)
	assert_eq(_tumble.last("walk"), g.race, "off she goes for the arch")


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
