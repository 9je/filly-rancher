extends GutTest
## OVERHAUL M6: at night from Day 5 the townsfolk face the Works, unless you come right up.

const NpcScript := preload("res://actors/npc/npc.gd")


func test_a_staring_npc_turns_to_the_works_and_back_to_you_up_close() -> void:
	# Something to stand on: without it she falls and is rescued, which warns.
	var floor_body := StaticBody3D.new()
	var slab := CollisionShape3D.new()
	slab.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(slab)
	add_child_autofree(floor_body)
	var n: Npc = NpcScript.new()
	add_child_autofree(n)
	var player := Node3D.new()
	add_child_autofree(player)
	n.global_position = Vector3.ZERO
	n.set_mode_stand(Vector3.ZERO)
	player.global_position = Vector3(4, 0, 0)
	n.watch = player
	n.staring = true
	n.stare_at = Vector3(0, 60, -200)
	for i in 120:
		await get_tree().physics_frame
	var yaw: float = n.get("_yaw")
	assert_almost_eq(wrapf(yaw, -PI, PI), 0.0, 0.2, "facing -Z, toward the Works")
	player.global_position = Vector3(1.5, 0, 0)
	for i in 120:
		await get_tree().physics_frame
	yaw = n.get("_yaw")
	assert_almost_eq(wrapf(yaw, -PI, PI), atan2(-1.5, 0.0), 0.3, "you are close: she looks at you")
