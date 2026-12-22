extends GutTest
## "FOLLOW ME!" MEANS SHE GOES FIRST (2026-12-22). On the tour Tumble said it and stood still.

const NpcScript := preload("res://actors/npc/npc.gd")
const LayersScript := preload("res://world/collision_layers.gd")


func _pair() -> Array:
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = LayersScript.TERRAIN
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(120, 1, 120)
	shape.shape = box
	shape.position.y = -0.5
	floor_body.add_child(shape)
	add_child_autofree(floor_body)
	var target := Node3D.new()
	add_child_autofree(target)
	var npc: CharacterBody3D = NpcScript.new()
	npc.position = Vector3(1.5, 0.1, 1.5)
	add_child_autofree(npc)
	npc.set_mode_follow(target)
	return [target, npc]


func test_she_runs_ahead_and_waits() -> void:
	var pair := _pair()
	var target: Node3D = pair[0]
	var npc: CharacterBody3D = pair[1]
	npc.lead_to = Vector3(0, 0, -40)
	await wait_physics_frames(60 * 4)
	assert_between(npc.global_position.z, -7.0, -4.0, "ahead of him, toward the place")
	target.position = Vector3(0, 0, -20)
	await wait_physics_frames(60 * 6)
	assert_between(npc.global_position.z, -27.0, -23.5, "and ahead again when he has come")


func test_she_comes_back_for_him_and_stops_at_the_place() -> void:
	var pair := _pair()
	var target: Node3D = pair[0]
	var npc: CharacterBody3D = pair[1]
	npc.lead_to = Vector3(0, 0, -40)
	await wait_physics_frames(60 * 3)
	target.position = Vector3(0, 0, 9)
	await wait_physics_frames(60 * 2)
	assert_gt(npc.global_position.z, -3.0, "left behind, she turns back for him")
	assert_eq(npc.lead_spot(Vector3(0, 0, -37)), Vector3.INF, "at the place she only follows")
	npc.lead_to = Vector3.INF
	assert_eq(npc.lead_spot(Vector3.ZERO), Vector3.INF)


func test_she_never_leads_into_a_place_she_shuns() -> void:
	var npc: CharacterBody3D = _pair()[1]
	npc.shun_at = Vector3(0, 0, -20)
	npc.shun_radius = 8.0
	npc.lead_to = Vector3(0, 0, -20)
	var spot: Vector3 = npc.lead_spot(Vector3(0, 0, -9))
	assert_true(spot == Vector3.INF or spot.distance_to(npc.shun_at) >= 8.0)
	spot = npc.lead_spot(Vector3(0, 0, 0))
	assert_gte(spot.distance_to(npc.shun_at), 8.0)
