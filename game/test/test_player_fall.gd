extends GutTest
## Through a hole in the world she is set back on her hooves; a long drop with ground under it is only a long drop.
var player: CharacterBody3D


func _slab(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = CollisionLayers.TERRAIN
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	(c.shape as BoxShape3D).size = size
	b.add_child(c)
	add_child_autofree(b)
	b.global_position = at
	return b


func before_each() -> void:
	_slab(Vector3(0, -0.5, 0), Vector3(30, 1, 30))
	player = (load("res://actors/player/player.tscn") as PackedScene).instantiate()
	add_child_autofree(player)
	for x: float in [0.0, 4.0, 8.0]:
		player.global_position = Vector3(x, 0.05, 0)
		await wait_physics_frames(45)


func test_through_a_hole_and_back() -> void:
	assert_gt((player.get("_stood") as Array).size(), 1, "noted where she stood")
	player.global_position = Vector3(60, -50, 0)
	await wait_physics_frames(60)
	assert_almost_eq(player.global_position.y, 0.1, 0.5)
	assert_lt(absf(player.global_position.x), 12.0)


func test_a_long_drop_with_ground_under_it_is_let_be() -> void:
	_slab(Vector3(60, -200, 0), Vector3(30, 1, 30))
	player.global_position = Vector3(60, -50, 0)
	await wait_physics_frames(60)
	assert_lt(player.global_position.y, -50.0)
