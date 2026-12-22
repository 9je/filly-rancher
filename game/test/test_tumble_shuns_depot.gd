extends GutTest
## OVERHAUL M4: Tumble waits at the edge of the Depot yard instead of following you in.

const NpcScript := preload("res://actors/npc/npc.gd")


func test_the_wait_spot_is_on_the_edge_on_her_side() -> void:
	var at := Vector3(10, 0, 10)
	var edge: Vector3 = NpcScript.shun_edge(Vector3(10, 0, 30), at, 13.0)
	assert_almost_eq(edge.distance_to(at), 13.0, 0.01, "on the edge")
	assert_gt(edge.z, at.z, "on her side of the Depot")


func test_she_stays_out_when_the_player_walks_in() -> void:
	# Ground to stand on: without it she fell out of the world and was rescued beside the player.
	var ground := StaticBody3D.new()
	ground.collision_layer = preload("res://world/collision_layers.gd").TERRAIN
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(90, 1, 90)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	add_child_autofree(ground)
	var tumble: Npc = NpcScript.new()
	add_child_autofree(tumble)
	var player := Node3D.new()
	add_child_autofree(player)
	tumble.global_position = Vector3(0, 0.1, 30)
	player.global_position = Vector3(0, 0, 2)
	tumble.shun_at = Vector3.ZERO
	tumble.shun_radius = 13.0
	tumble.set_mode_follow(player)
	for i in 240:
		await get_tree().physics_frame
	var d := Vector2(tumble.global_position.x, tumble.global_position.z).length()
	assert_gt(d, 11.5, "she did not follow into the yard (%.1f m from the Depot)" % d)
