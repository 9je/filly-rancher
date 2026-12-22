extends GutTest
## The back of Sunny Acres (world/sunny_back.gd): flat on the lawn, solid, behind the front and out of its sight.

const BackScript := preload("res://world/sunny_back.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const LAWN := 3.0


func _stand() -> Node3D:
	var depot := Node3D.new()
	add_child_autofree(depot)
	depot.global_position = Vector3(-88.767, 2.335, -1.0)
	depot.rotation.y = PI / 2.0
	var back: Node3D = BackScript.new()
	add_child_autofree(back)
	back.call("setup", depot, func(_x: float, _z: float) -> float: return LAWN)
	return back


func test_it_stands_on_the_lawn_behind_the_house() -> void:
	var back := _stand()
	assert_almost_eq(back.global_position.y, LAWN, 0.001)
	# The house's front is +x in the world; the back looks the other way.
	assert_lt(back.global_position.x, -88.767 - 2.0)
	assert_lt(back.global_basis.z.x, -0.99)
	for part in ["sunny_back", "sunny_stack", "sunny_hill"]:
		assert_eq(back.find_children(part + "*", "", true, false).size() > 0, true, part)


func test_nopony_walks_through_it() -> void:
	var back := _stand()
	await wait_physics_frames(3)
	var space := back.get_world_3d().direct_space_state
	for x in [-4.5, -3.0, -1.5, 0.0, 1.7, 4.0]:
		var q := PhysicsRayQueryParameters3D.create(back.to_global(Vector3(x, 1.0, 6)), back.to_global(Vector3(x, 1.0, -0.3)), LayersScript.TERRAIN)
		assert_false(space.intersect_ray(q).is_empty(), "open at x %.1f" % x)


func test_the_cart_fits_the_door() -> void:
	# Nothing solid before the shutter, 2.4 wide and 2.4 high.
	var back := _stand()
	await wait_physics_frames(3)
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 2.0, 5.0)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.collision_mask = LayersScript.TERRAIN
	q.transform = back.global_transform * Transform3D(Basis.IDENTITY, Vector3(1.7, 1.4, 3.0))
	assert_eq(back.get_world_3d().direct_space_state.intersect_shape(q).size(), 0)
