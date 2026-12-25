extends GutTest
## C3, C4, M9 (owner playtest 2026-12-20): "the scenes in front of the Depot never showed the
## pony", and Fluttershy's walk-up read as talking to the air. A scene freezes the player, and
## the camera rig rides on her, so it stopped with its last frame's see-through tube and fades
## still applied. Cinematic.play() now has every rig hand the picture back first
## (CameraRig.release_lens). (Staging.make already stands the player on her mark, facing her.)

const CameraRigScene := preload("res://actors/player/camera_rig.tscn")


class RigFake extends Node:
	var released := 0

	func release_lens() -> void:
		released += 1


func test_a_scene_releases_every_rig_before_its_first_shot() -> void:
	var world := Node3D.new()
	add_child_autofree(world)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.current = true
	var fake := RigFake.new()
	world.add_child(fake)
	fake.add_to_group(CameraRig.LENS_GROUP)
	var c := Cinematic.shared(get_tree())
	var at_start := [-1]
	c.started.connect(func() -> void: at_start[0] = fake.released, CONNECT_ONE_SHOT)
	await c.play([{"from": Vector3(0, 2, 5), "look": Vector3.ZERO, "time": 0.1}], {"host": world})
	assert_eq(at_start[0], 1, "released before the scene's first frame")


func test_release_turns_the_tube_off_and_shows_a_faded_player() -> void:
	var rig: CameraRig = CameraRigScene.instantiate()
	add_child_autofree(rig)
	assert_true(rig.is_in_group(CameraRig.LENS_GROUP), "every rig joins the group")
	RenderingServer.global_shader_parameter_set(&"see_through", Vector4(1, 2, 3, 1))
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	rig.add_child(mesh)
	CameraRig._show_mesh(mesh, false)
	var teeth := MeshInstance3D.new()
	teeth.mesh = BoxMesh.new()
	rig.add_child(teeth)
	teeth.visible = false
	rig.set(&"_subject_meshes", [mesh, teeth] as Array[MeshInstance3D])
	rig.set(&"_subject_fade", 0.0)
	rig.release_lens()
	var st: Variant = RenderingServer.global_shader_parameter_get(&"see_through")
	if st != null:
		assert_eq(st, Vector4.ZERO, "no see-through tube in a scene")
	assert_true(mesh.visible, "a player the arm had faded out is drawn again")
	assert_false(teeth.visible, "what was hidden on her on purpose is not")
	assert_eq(float(rig.get(&"_subject_fade")), -1.0, "the next live frame recomputes the fade")

