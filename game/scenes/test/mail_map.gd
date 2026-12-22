extends SceneTree
## WHERE DERPY CAN FLY AND WHAT SHE CAN HIT (headless; world/mail_round.gd): heights over the town on
## a 3 m grid, and the north end of Sunny Acres by rays.   MAILMAP_DONE
const BootIntentScript := preload("res://world/boot_intent.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	var ranch: Node = null
	for i in 3000:
		await process_frame
		ranch = current_scene
		if ranch != null and bool(ranch.get("boot_done")):
			break
	var w: Node3D = ranch.get("rnl_world")
	var sp := w.get_world_3d().direct_space_state
	for z in range(-75, 22, 3):
		var row := "%4d " % z
		for x in range(-104, 40, 3):
			var g := float(w.call("height_at", x, z))
			var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 60, z), Vector3(x, g - 1, z), 1 | 2 | 4 | 8 | 16 | 32))
			var h := (float(hit["position"].y) - g) if not hit.is_empty() else 0.0
			row += "." if h < 0.6 else ("%x" % clampi(int(ceil(h)), 1, 15))
		print("MAP ", row)
	for y: float in [0.3, 0.8, 1.2, 1.6, 2.0, 2.4, 2.8, 3.4, 4.0]:
		var row := "%.1f " % y
		for i in 13:
			var x := -92.5 + 0.6 * i
			var g := float(w.call("height_at", x, -14.0))
			var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, g + y, -16), Vector3(x, g + y, 0)))
			row += " %.2f" % (float(hit["position"].z) if not hit.is_empty() else 99.0)
		print("WALL ", row)
	print("G ", w.call("height_at", -88.7, -12.0), " ", w.call("height_at", -88.7, -25.0), " ", w.call("height_at", -20.0, -25.0))
	for n: Node in ranch.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		var b := m.global_transform * m.get_aabb()
		if b.get_center().distance_to(Vector3(-88.7, 4, -8)) < 14.0 and b.get_longest_axis_size() < 40.0:
			print("NEAR ", m.get_path(), " ", b.position, " ", b.end)
	print("MAILMAP_DONE")
	quit()
