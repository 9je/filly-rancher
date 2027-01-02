extends GutTest
## A wall at her back lifts the lens instead of pushing it into her (camera_rig.gd, _ease_lift).
var rig: Node3D


func _wall(at: Vector3, size: Vector3) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = CollisionLayers.PROPS
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	(c.shape as BoxShape3D).size = size
	b.add_child(c)
	add_child_autofree(b)
	b.global_position = at


func before_each() -> void:
	rig = (load("res://actors/player/camera_rig.tscn") as PackedScene).instantiate()
	add_child_autofree(rig)
	rig.global_position = Vector3(0, 1.45, 0)


func _settle() -> void:
	for i in 90:
		await get_tree().physics_frame


func test_nothing_behind_her_and_it_stays() -> void:
	await _settle()
	assert_almost_eq(float(rig.get("_lift")), 0.0, 0.01)


func test_a_low_wall_lifts_it_and_her_own_pitch_is_hers() -> void:
	var pitch := float(rig.call("get_look_pitch_degrees"))
	_wall(Vector3(0, 1.0, 1.4), Vector3(6, 2.4, 0.4))
	await _settle()
	assert_gt(float(rig.get("_lift")), 5.0)
	assert_gt(float(rig.call("get_arm_distance")), 1.6, "she is not faded out")
	assert_almost_eq(float(rig.call("get_look_pitch_degrees")), pitch, 0.01)


## The caves' light goes where she looks: with the gem at her back the lens looked at the floor (2027-01-02).
func test_while_she_aims_by_looking_it_stays_on_what_she_looks_at() -> void:
	rig.set("keep_level", true)
	_wall(Vector3(0, 1.0, 1.4), Vector3(6, 2.4, 0.4))
	await _settle()
	assert_almost_eq(float(rig.get("_lift")), 0.0, 0.01)
	rig.set("keep_level", false)
	await _settle()
	assert_gt(float(rig.get("_lift")), 5.0, "and after that it is as it was")
