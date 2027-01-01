extends GutTest
## NO HEAD IN YOURS AS SHE TALKS (systems/watch/rule_overlap.gd, 2026-12-31: Tumble's and Bramble's, 0.14 to 0.2 m in it).

const NpcScript := preload("res://actors/npc/npc.gd")
const LayersScript := preload("res://world/collision_layers.gd")


func _body(size: Vector3, at: Vector3, layer: int) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	b.add_child(cs)
	add_child_autofree(b)
	b.position = at


func _talks(off: Vector3) -> Array:
	_body(Vector3(40, 1, 40), Vector3(0, -0.5, 0), LayersScript.TERRAIN)
	var you := Node3D.new()
	add_child_autofree(you)
	you.position.y = off.y
	var n: CharacterBody3D = NpcScript.new()
	n.position = off
	add_child_autofree(n)
	n.watch = you
	n.set_mode_stand(off)
	n.hold_still = true
	await wait_physics_frames(75)
	var at := n.global_position
	await wait_physics_frames(60)
	return [n, at]


func test_a_step_back_and_then_still() -> void:
	var got: Array = await _talks(Vector3(1.0, 0.02, 0.2))
	var n: CharacterBody3D = got[0]
	assert_between(Vector2(n.position.x, n.position.z).length(), 1.7, 2.0)
	assert_lt(n.position.distance_to(got[1]), 0.02, "and there she holds still")


func test_along_the_wall_at_her_back() -> void:
	_body(Vector3(0.4, 3, 12), Vector3(1.9, 1.5, 0), LayersScript.PROPS)
	var got: Array = await _talks(Vector3(1.0, 0.02, 0.0))
	var n: CharacterBody3D = got[0]
	assert_gt(Vector2(n.position.x, n.position.z).length(), 1.4)


func test_far_enough_she_does_not_stir() -> void:
	var got: Array = await _talks(Vector3(1.8, 0.02, 0.0))
	assert_almost_eq((got[0] as CharacterBody3D).position.x, 1.8, 0.02)


func test_not_off_the_edge_behind_her() -> void:
	_body(Vector3(3.0, 1, 40), Vector3(0, 1.5, 0), LayersScript.TERRAIN)
	var got: Array = await _talks(Vector3(1.0, 2.02, 0.0))
	assert_gt((got[0] as CharacterBody3D).position.y, 1.9)
