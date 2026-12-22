class_name NoFlySign
extends Node3D
## THE NO FLYING SIGN by the Market fence. Derpy flies into it (encounters/scenes/
## derpy_opening.gd; owner, 2026-12-22: "I liked her flying into building better or a hanging
## sign like the iconic clip"). One chain snaps and it hangs crooked for the rest of the game.
## A struck-through wing, no words. +Z is the side she hits.

const GROUP := &"no_fly_sign"
const HOOK_Y := 3.67
## The chain that holds: the board turns about its top.
const HELD_X := 0.8
## Hanging from that one chain, the board's middle comes to rest under it.
const CROOKED := 0.53
const PropsScript := preload("res://world/game_props.gd")
const LayersScript := preload("res://world/collision_layers.gd")

var _pivot: Node3D
var _loose: Node3D


func _ready() -> void:
	add_to_group(GROUP)
	add_child(PropsScript.make(&"no_fly_frame"))
	_pivot = Node3D.new()
	_pivot.position = Vector3(HELD_X, HOOK_Y, 0)
	add_child(_pivot)
	var board := PropsScript.make(&"no_fly_board")
	board.position.x = -HELD_X
	_pivot.add_child(board)
	_loose = PropsScript.make(&"no_fly_chain")
	_loose.position.x = -2.0 * HELD_X
	_pivot.add_child(_loose)
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.TERRAIN
	body.collision_mask = 0
	for x: float in [-1.75, 1.75]:
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(0.24, 4.2, 0.24)
		c.shape = b
		c.position = Vector3(x, 2.0, 0)
		body.add_child(c)
	add_child(body)


## The middle of the face she hits, in the world.
func face_point() -> Vector3:
	return to_global(Vector3(0, HOOK_Y - 1.35, 0.09))


## Straight or already broken, with no motion (a loaded game).
func set_broken(on: bool) -> void:
	_let_go(on)
	_pivot.rotation = Vector3(0, 0, CROOKED if on else 0.0)


func _let_go(on: bool) -> void:
	var to: Node3D = self if on else _pivot
	if _loose.get_parent() != to:
		_loose.reparent(to, true)
		if on:
			_loose.position = Vector3(-HELD_X, HOOK_Y, 0)
			_loose.rotation = Vector3.ZERO


## Hit from the front: back it goes over `stuck` seconds with her on it, swings, and then the
## chain lets go.
func smack(stuck: float) -> void:
	var tw := create_tween()
	tw.tween_property(_pivot, "rotation:x", 0.27, stuck).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_pivot, "rotation:x", -0.2, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		_let_go(true)
		SceneSound.play(get_parent(), &"bonk", -12.0)
		var snap := create_tween()
		snap.tween_property(_pivot, "rotation:z", CROOKED * 1.45, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		for k: float in [0.72, 1.16, 0.93, 1.0]:
			snap.tween_property(_pivot, "rotation:z", CROOKED * k, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		# The empty chain whips and settles.
		var chain := create_tween()
		for a: float in [0.7, -0.5, 0.3, -0.15, 0.0]:
			chain.tween_property(_loose, "rotation:z", a, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))
	for a: float in [0.13, -0.07, 0.03, 0.0]:
		tw.tween_property(_pivot, "rotation:x", a, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
