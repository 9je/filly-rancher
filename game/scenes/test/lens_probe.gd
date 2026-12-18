extends "res://scenes/test/playtest_shots.gd"
## LENS PROBE (headless, docs/MAP_AUDIT.md M14): pose the player as map_audit.gd does, then
## report where the third-person lens ended up and what mesh boxes contain it.
##   tools/bin/godot --headless --path game -s res://scenes/test/lens_probe.gd -- --stand=x,z --look=x,z

var stand := Vector2.ZERO
var look := Vector2(0, -10)


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--stand="):
			var p := a.substr(8).split(",")
			stand = Vector2(float(p[0]), float(p[1]))
		if a.begins_with("--look="):
			var p := a.substr(7).split(",")
			look = Vector2(float(p[0]), float(p[1]))
	super()


func _run() -> void:
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	for i in 900:
		await process_frame
		ranch = current_scene
		if ranch != null and ranch.get("people") != null and i > 30:
			break
	await _frames(60)
	var player: CharacterBody3D = ranch.get("player")
	var rig := player.get_node_or_null(^"CameraPivot/CameraRig") as Node3D
	player.global_position = Vector3(stand.x, _h(stand.x, stand.y) + 0.3, stand.y)
	var heading := atan2(-(look.x - stand.x), -(look.y - stand.y))
	rig.call("reset_look", heading)
	await _frames(40)
	var cam := root.get_viewport().get_camera_3d()
	var lens := cam.global_position
	print("LENS player=%s lens=%s arm=%s" % [player.global_position, lens, rig.call("get_arm_distance")])
	for mi: MeshInstance3D in ranch.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var box := (mi.global_transform * mi.get_aabb()).grow(0.5)
		if box.has_point(lens) and box.size.length() < 3000.0:
			print("  LENS_IN %s size %s" % [ranch.get_path_to(mi), box.size])
	var space := (ranch as Node3D).get_world_3d().direct_space_state
	var fwd := -cam.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(lens, lens + fwd * 30.0, 0xFFFFFFFF)
	q.hit_back_faces = true
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		print("  RAY_FWD hits %s at %.2f m layer=%d" % [(hit.collider as Node).get_path(),
			lens.distance_to(hit.position), (hit.collider as CollisionObject3D).collision_layer])
	print("LENS_PROBE_OK")
	quit(0)
