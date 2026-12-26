extends GutTest
## What you must run to in a pony's game is in the picture, says when it lands, and E is only offered for what it does
## (2026-12-25: camera_rig.gd stand_back(), ground_cue.gd drop(), char_game.gd can_ask()).
const GroundCue := preload("res://world/ground_cue.gd")
const Derpy := preload("res://char_games/derpyhooves.gd")
const Berry := preload("res://char_games/berrypunch.gd")


class You extends CharacterBody3D:
	pass


func _rig() -> Node3D:
	var rig: Node3D = (load("res://actors/player/camera_rig.tscn") as PackedScene).instantiate()
	add_child_autofree(rig)
	rig.global_position = Vector3(0, 1.45, 0)
	return rig


func _run(rig: Node3D, secs: float) -> void:
	for i in int(secs * 30.0):
		rig._process(1.0 / 30.0)


func _behind_in_picture(rig: Node3D) -> float:
	var cam: Camera3D = rig.get_camera()
	var far := 0.0
	for i in 80:
		if cam.is_position_in_frustum(Vector3(0, 0.02, i * 0.1)):
			far = i * 0.1
	return far


func test_it_stands_back_and_comes_home_and_the_look_is_hers() -> void:
	var rig := _rig()
	_run(rig, 0.5)
	var own: float = rig.get_zoom_distance()
	var pitch: float = rig.get_look_pitch_degrees()
	var was := _behind_in_picture(rig)
	rig.stand_back(7.5)
	_run(rig, 4.0)
	assert_almost_eq(float(rig.get_zoom_distance()), 7.5, 0.05)
	assert_almost_eq(float(rig.get_look_pitch_degrees()), pitch, 0.01)
	assert_gt(_behind_in_picture(rig), 3.0, "the grass three metres behind you is in the picture")
	assert_lt(was, 2.0, "(it was not)")
	rig.stand_back(0.0)
	_run(rig, 4.0)
	assert_almost_eq(float(rig.get_zoom_distance()), own, 0.05)
	assert_almost_eq(float(rig.get(&"_down")), 0.0, 0.01)


func test_the_wheel_is_hers_in_a_game_too() -> void:
	var rig := _rig()
	_run(rig, 0.2)
	rig.stand_back(7.5)
	_run(rig, 4.0)
	rig.add_zoom_delta(-3.0)
	var at: float = rig.get_zoom_distance()
	_run(rig, 1.0)
	assert_almost_eq(float(rig.get_zoom_distance()), at, 0.01)
	rig.stand_back(0.0)
	_run(rig, 2.0)
	assert_almost_eq(float(rig.get_zoom_distance()), at, 0.01, "and is not taken back from her afterwards")


func test_two_games_one_after_the_other_do_not_ratchet() -> void:
	var rig := _rig()
	_run(rig, 0.2)
	var own: float = rig.get_zoom_distance()
	for i in 3:
		rig.stand_back(7.0)
		_run(rig, 1.0)
		rig.stand_back(0.0)
		_run(rig, 0.2)
	_run(rig, 4.0)
	assert_almost_eq(float(rig.get_zoom_distance()), own, 0.05)


func test_a_drop_cue_is_full_size_from_the_first() -> void:
	var n := GroundCue.drop(false, 1.0)
	add_child_autofree(n)
	assert_eq((n.get_child(0) as Node3D).scale, Vector3.ONE)
	assert_lt((n.get_child(1) as Node3D).scale.x, 0.2)
	GroundCue.drop_at(n, 1.0)
	assert_almost_eq((n.get_child(1) as Node3D).scale.x, 1.0, 0.001)


func test_e_is_offered_only_to_whoever_stands_by_her_with_nothing_on() -> void:
	var her := Node3D.new()
	add_child_autofree(her)
	var you := You.new()
	add_child_autofree(you)
	you.global_position = Vector3(0, 0, 1.5)
	var g := Derpy.new()
	g.pony = her
	g.player = you
	add_child_autofree(g)
	g.phase = &"play"
	g._idle_by_her(0.1)
	assert_false(g.can_ask(), "not in passing")
	you.velocity = Vector3(3, 0, 0)
	g._idle_by_her(5.0)
	assert_false(g.can_ask(), "nor on the run")
	you.velocity = Vector3.ZERO
	g._idle_by_her(2.0)
	assert_true(g.can_ask())


func test_the_beat_ends_on_the_rim() -> void:
	assert_almost_eq(Berry.RIM_R, 0.95, 0.1, "the tub is 0.88 across the middle")
