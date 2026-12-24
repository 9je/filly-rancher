extends GutTest
## Owner 2026-12-24, off Mane Allgood's beast: "it glitched out somehow and we got stuck in the air".
## A ride that goes quiet lets her down; one that goes on does not.


func _her() -> CharacterBody3D:
	var p: CharacterBody3D = (load("res://actors/player/player.tscn") as PackedScene).instantiate()
	add_child_autofree(p)
	return p


func test_a_ride_that_stops_talking_lets_her_down() -> void:
	var p := _her()
	await wait_physics_frames(2)
	p.call("carry_to", Vector3(0, 6, 0), true)
	await wait_physics_frames(30)
	assert_almost_eq(p.global_position.y, 6.0, 0.05, "a short silence is nothing")
	await wait_physics_frames(110)
	assert_eq(p.get("carried"), Vector3.INF, "let go")
	assert_lt(p.global_position.y, 5.5, "and coming down")


func test_a_ride_that_goes_on_holds_her() -> void:
	var p := _her()
	await wait_physics_frames(2)
	for i in 150:
		p.call("carry_to", Vector3(0, 6, 0), true)
		await wait_physics_frames(1)
	assert_almost_eq(p.global_position.y, 6.0, 0.05)


## (On the timberwolf she stood crosswise: the stick that leans her also turned her.)
func test_on_its_back_she_looks_where_it_goes() -> void:
	var p := _her()
	await wait_physics_frames(2)
	Input.action_press(&"move_left")
	for i in 40:
		p.call("carry_to", Vector3(0, 6, 0), true)
		p.call("carried_facing", 1.0, 0.2, &"sit")
		await wait_physics_frames(1)
	Input.action_release(&"move_left")
	var v := p.get("visuals") as Node3D
	assert_almost_eq(angle_difference(v.rotation.y, 1.0), 0.0, 0.05)
	assert_almost_eq(v.rotation.z, 0.2, 0.01)
	assert_eq((p.get("_anim") as AnimationPlayer).current_animation, "sit")
	p.call("let_go")
	await wait_physics_frames(20)
	assert_almost_eq(v.rotation.z, 0.0, 0.1, "upright again")
	assert_ne((p.get("_anim") as AnimationPlayer).current_animation, "sit")
