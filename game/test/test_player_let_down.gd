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
