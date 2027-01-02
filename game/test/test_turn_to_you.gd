extends GutTest
## WON, AND YOU WALK OFF PAST HER: she turns to you the short way and that is all. With you stood in the short way she set out on the long
## one, and her game snapped her back every 20 degrees: nearly every pony shook as you won her (the soak, 2027-01-02).

const PonyScene := preload("res://actors/pony/pony.tscn")


func _pony(id: String, at: Vector3) -> Pony:
	var p: Pony = PonyScene.instantiate()
	p.setup(load("res://data/ponies/%s.tres" % id))
	add_child_autofree(p)
	p.global_position = at
	p.set_physics_process(false)
	return p


func test_she_turns_to_you_with_somepony_in_the_short_way() -> void:
	var her := _pony("carrottop", Vector3.ZERO)
	# (Close by on both sides of her nose: no room for the turn by BodySpace's rule.)
	var others := [_pony("minuette", Vector3(-0.9, 0, -0.7)), _pony("redheart", Vector3(0.9, 0, -0.7))]
	assert_eq(others.size(), 2)
	await wait_physics_frames(2)
	her.face(Vector3(0, 0, -1))
	var you := Vector3(-3.0, 0, 0.3)
	var back := 0
	var most := 0.0
	var was := her.visuals.rotation.y
	for i in 60:
		her.turn_to(you)
		her._update_facing(Vector3.ZERO, 1.0 / 60.0)
		var by := angle_difference(was, her.visuals.rotation.y)
		was = her.visuals.rotation.y
		if by < -0.001:
			back += 1
		most = maxf(most, absf(by))
		await wait_physics_frames(1)
	assert_eq(back, 0, "never the other way")
	assert_lt(most, 0.3, "nor in one jerk")
	assert_almost_eq(angle_difference(was, atan2(3.0, -0.3)), 0.0, 0.05, "and there she is")


## Said no more, she minds her neighbors again, and what turns her next has its say.
func test_it_lasts_only_while_it_is_said() -> void:
	var her := _pony("carrottop", Vector3.ZERO)
	her.turn_to(Vector3(-3, 0, 0))
	await wait_physics_frames(4)
	assert_gt(Engine.get_physics_frames() - her._turns_free, 2)
	assert_gt(Engine.get_physics_frames() - her._turned_at, her.TURNED_TICKS)


func test_her_thank_you_does_not_snap_her() -> void:
	var src := FileAccess.get_file_as_string("res://char_games/char_game.gd")
	var at := src.find("func outro_step")
	assert_between(src.find("turn_to", at), at, src.find("func _beside_spot", at))
