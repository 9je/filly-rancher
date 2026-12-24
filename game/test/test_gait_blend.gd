extends GutTest
## STARTS, STOPS AND TURNS (FS4.2; gap list item 4: "animation is clips sped up, no transitions
## or reactions"). systems/gait_blend.gd stands between a body's ground speed and its clip: a
## stop from a run is a halt instead of a snap to idle, and
## a sharp turn leans her into it.

const GaitBlendScript := preload("res://systems/gait_blend.gd")
const GaitScript := preload("res://systems/gait.gd")
const DT := 1.0 / 60.0


func _at(g: GaitBlend, speed: float, frames: int, want := -1.0) -> Array[StringName]:
	var seen: Array[StringName] = []
	for i in frames:
		var c := g.clip(g.shown_speed(speed, DT), DT, want)
		if seen.is_empty() or seen[-1] != c:
			seen.append(c)
	return seen


func test_a_steady_speed_is_shown_as_it_is() -> void:
	var g := GaitBlendScript.new()
	assert_eq(_at(g, 1.2, 120)[-1], &"walk")
	assert_almost_eq(g.shown_speed(1.2, DT), 1.2, 0.001)


func test_a_stop_from_a_run_is_one_halt() -> void:
	for speed: float in [5.2, 7.8]:
		var g := GaitBlendScript.new()
		_at(g, speed, 60, speed)
		_at(g, 0.0, 3, 0.0)
		assert_eq(_at(g, 0.0, 60, 0.0), [&"halt", &"idle"] as Array[StringName],
			"she pulls up; her legs do not trot and walk on the spot (%.1f m/s)" % speed)


func test_a_stop_from_a_walk_just_stands() -> void:
	var g := GaitBlendScript.new()
	_at(g, 1.32, 60, 1.32)
	var seen := _at(g, 0.0, 30, 0.0)
	assert_eq(seen[-1], &"idle")
	assert_false(&"halt" in seen, "nothing to pull up from")


func test_off_again_out_of_a_halt_is_at_once() -> void:
	var g := GaitBlendScript.new()
	_at(g, 7.8, 60, 7.8)
	_at(g, 0.0, 8, 0.0)
	assert_eq(_at(g, 3.0, 3, 7.8)[-1], &"sprint", "the key is down again: she runs, whatever is left of the halt")


func test_a_dab_at_the_key_is_no_halt() -> void:
	var g := GaitBlendScript.new()
	_at(g, 5.0, 6, 7.8)
	assert_false(&"halt" in _at(g, 0.0, 40, 0.0))


func test_a_start_goes_straight_into_the_gait_she_is_asked_for() -> void:
	var g := GaitBlendScript.new()
	assert_eq(_at(g, 1.0, 1, 7.8), [&"sprint"] as Array[StringName], "not up through all of them")


func test_a_speed_she_never_gets_stops_counting() -> void:
	var g := GaitBlendScript.new()
	assert_eq(_at(g, 1.0, 60, 7.8)[-1], &"walk", "pushed along a wall at a walk, she walks")


func test_a_dip_in_speed_is_no_flicker() -> void:
	var g := GaitBlendScript.new()
	_at(g, 6.3, 60)
	var seen := _at(g, 5.0, 4)
	seen.append_array(_at(g, 6.3, 20))
	for c in seen:
		assert_eq(c, &"sprint", "a dip shorter than DWELL changes nothing")
	assert_eq(_at(g, 5.0, 30)[-1], &"fast_trot", "a real change does")


func test_a_hurried_pony_gallops_where_another_trots() -> void:
	var g := GaitBlendScript.new()
	assert_eq(_at(g, 3.0, 30)[-1], &"trot")
	g = GaitBlendScript.new()
	g.hurried = true
	assert_eq(_at(g, 3.0, 30)[-1], &"gallop")


## One gait takes over from another at the same place in the stride (they all land the left fore at 0).
func test_one_gait_takes_over_mid_stride() -> void:
	var anim := AnimationPlayer.new()
	add_child_autofree(anim)
	var lib := AnimationLibrary.new()
	for spec: Array in [[&"trot", 0.5], [&"sprint", 0.4]]:
		var a := Animation.new()
		a.length = spec[1]
		a.loop_mode = Animation.LOOP_LINEAR
		lib.add_animation(spec[0], a)
	anim.add_animation_library(&"", lib)
	anim.play(&"trot")
	anim.seek(0.375, true)
	GaitBlendScript.step_into(anim, &"sprint")
	assert_almost_eq(anim.current_animation_position, 0.3, 0.001, "three quarters through, both")


func test_a_sharp_turn_leans_her_into_it_and_a_gentle_one_does_not() -> void:
	var g := GaitBlendScript.new()
	var roll := 0.0
	for i in 30:
		roll = g.lean(deg_to_rad(60.0), 5.0, DT)
	assert_almost_eq(roll, 0.0, 0.001, "60 deg/s is no lean")
	for i in 30:
		roll = g.lean(deg_to_rad(240.0), 5.0, DT)
	# She faces -Z, so her right side is +X and a positive roll about Z lifts it: a lean left.
	assert_gt(roll, deg_to_rad(3.0), "a fast left turn rolls her into it")
	assert_lt(roll, GaitBlendScript.LEAN_MAX + 0.001, "within the cap")
	for i in 30:
		roll = g.lean(deg_to_rad(-240.0), 5.0, DT)
	assert_lt(roll, -deg_to_rad(3.0), "and a right turn the other way")
	for i in 60:
		roll = g.lean(0.0, 5.0, DT)
	assert_almost_eq(roll, 0.0, deg_to_rad(0.5), "straight again, upright again")


func test_standing_she_does_not_lean() -> void:
	var g := GaitBlendScript.new()
	var roll := 0.0
	for i in 30:
		roll = g.lean(deg_to_rad(400.0), 0.0, DT)
	assert_almost_eq(roll, 0.0, 0.001, "turning on the spot is no bank")


## Review 2026-11-06: lifted mid gallop and mid turn, she carried both into the drop.
func test_reset_forgets_the_stride_and_the_lean() -> void:
	var g := GaitBlendScript.new()
	_at(g, 7.8, 30, 7.8)
	for i in 30:
		g.lean(deg_to_rad(400.0), 7.8, DT)
	g.reset()
	assert_eq(_at(g, 0.0, 1, 0.0), [&"idle"] as Array[StringName], "standing at once")
	assert_almost_eq(g.lean(0.0, 0.0, DT), 0.0, 0.001, "and upright")
