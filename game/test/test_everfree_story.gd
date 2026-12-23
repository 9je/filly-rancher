extends GutTest
## Where Fluttershy went (world/everfree_story.gd): what decides that she is there, and that a heap
## of sticks hears a gallop and not a soft step (world/timber_wolf.gd).

const WolfScript := preload("res://world/timber_wolf.gd")


class You:
	extends CharacterBody3D
	var soft := false
	func is_sneaking() -> bool: return soft
	func is_sprinting() -> bool: return not soft


func _pair(soft: bool) -> Array:
	var you := You.new()
	you.soft = soft
	add_child_autofree(you)
	you.global_position = Vector3(4, 0, 0)
	var w: Node3D = WolfScript.new()
	add_child_autofree(w)
	w.call("setup", you, func(_x: float, _z: float) -> float: return 0.0, Vector3.ZERO, 3)
	return [you, w]


func _hear(you: You, w: Node3D, speed: float, ticks: int) -> void:
	for i in ticks:
		you.velocity = Vector3(speed, 0, 0)
		w.call("_physics_process", 1.0 / 60.0)


func test_a_gallop_wakes_it() -> void:
	var p := _pair(false)
	watch_signals(p[1])
	_hear(p[0], p[1], 9.0, 160)
	assert_signal_emitted(p[1], "rose")


func test_a_soft_step_does_not() -> void:
	var p := _pair(true)
	_hear(p[0], p[1], 3.0, 600)
	assert_eq(float(p[1].get("wake")), 0.0)


func test_standing_still_loses_it() -> void:
	var p := _pair(false)
	watch_signals(p[1])
	p[1].set("wake", 1.0)
	p[1].set("state", WolfScript.UP)
	p[0].global_position = Vector3(14, 0, 0)
	_hear(p[0], p[1], 0.0, 400)
	assert_signal_not_emitted(p[1], "caught")
	assert_eq(int(p[1].get("state")), WolfScript.HEAP)


func test_it_catches_a_runner_beside_it() -> void:
	var p := _pair(false)
	watch_signals(p[1])
	p[1].set("wake", 1.0)
	p[1].set("state", WolfScript.UP)
	_hear(p[0], p[1], 9.0, 200)
	assert_signal_emitted(p[1], "caught")
