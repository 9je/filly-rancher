extends GutTest
## systems/steps.gd: no gait flickers, no clip ends half way.
const Steps := preload("res://systems/steps.gd")


func _changes(speeds: Callable, marks: Array, secs := 3.0) -> int:
	var s: RefCounted = Steps.new()
	var was: StringName = s.gait
	var n := 0
	for i in int(secs * 60.0):
		var g: StringName = s.pick(speeds.call(i / 60.0), 1.0 / 60.0, marks)
		n += int(g != was)
		was = g
	return n


func test_a_speed_on_the_edge_is_one_gait() -> void:
	assert_lte(_changes(func(t: float) -> float: return 4.0 + 0.6 * sin(t * 20.0), Steps.RUNS), 2)
	assert_lte(_changes(func(t: float) -> float: return 1.7 + 0.3 * sin(t * 25.0), Steps.WALKS), 2)
	assert_eq(_changes(func(t: float) -> float: return 6.0 if int(t * 60.0) % 30 == 7 else 0.0, Steps.RUNS), 0, "one frame's jerk")


func test_she_sets_off_and_stops_at_once() -> void:
	var s: RefCounted = Steps.new()
	for i in 4:
		s.pick(6.0, 1.0 / 60.0, Steps.RUNS)
	assert_eq(s.gait, &"gallop", "not up through all of them")
	for i in 4:
		s.pick(0.0, 1.0 / 60.0, Steps.RUNS)
	assert_eq(s.gait, &"idle", "and no running on the spot")


func test_the_same_speed_up_and_down() -> void:
	assert_eq(Steps.choose(&"trot", 3.6, Steps.RUNS), &"trot")
	assert_eq(Steps.choose(&"gallop", 3.6, Steps.RUNS), &"gallop")
	assert_eq(Steps.choose(&"gallop", 2.0, Steps.RUNS), &"trot")
	assert_eq(Steps.choose(&"jump", 3.6, Steps.RUNS), &"trot", "from something that is no gait")


class Doll extends Node:
	var anim: AnimationPlayer
	func clip(id: StringName) -> void: anim.play(id, 0.1)


func _doll() -> Doll:
	var d := Doll.new()
	add_child_autofree(d)
	d.anim = AnimationPlayer.new()
	d.add_child(d.anim)
	var lib := AnimationLibrary.new()
	for id: StringName in [&"idle", &"rear", &"lie"]:
		var a := Animation.new()
		a.length = 0.5
		lib.add_animation(id, a)
	d.anim.add_animation_library(&"", lib)
	return d


func test_a_clip_is_seen_to_its_end() -> void:
	var d := _doll()
	d.clip(&"rear")
	Steps.then(d)
	await wait_seconds(0.3)
	assert_eq(d.anim.current_animation, "rear")
	await wait_seconds(0.4)
	assert_true(d.anim.current_animation == "idle" or d.anim.assigned_animation == "idle")


func test_told_something_else_she_does_that() -> void:
	var d := _doll()
	d.clip(&"rear")
	Steps.then(d)
	await wait_seconds(0.2)
	d.clip(&"lie")
	await wait_seconds(0.35)
	assert_eq(d.anim.current_animation, "lie")


## Moved in the physics step, she stands still in every other picture of a fast screen: told nothing, her legs have to go all the same
## (the runaway round the bushes; review of this, 2027-01-01).
func test_her_legs_go_on_a_fast_screen() -> void:
	var fps := Engine.max_fps
	Engine.max_fps = 144
	var her := StageActor.spawn(add_child_autofree(Node3D.new()), &"applejack", Vector3.ZERO)
	await wait_seconds(0.5)
	her.clip(&"idle")
	var slid := 0.0
	for i in 120:
		await get_tree().physics_frame
		her.position.z += 1.6 / 60.0
		if StringName(her.anim.current_animation) == &"idle":
			slid += 1.0 / 60.0
	Engine.max_fps = fps
	assert_lt(slid, 0.4, "slid along standing")
