extends SceneTree
## Four sides of the barn, for where the heist board can hang.   -- --out=<abs>   BL_DONE


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 + 300.0)
	(ranch.get_node(^"HUD") as CanvasLayer).visible = false
	var b := ranch.get_node(^"Buildings/Barn") as Node3D
	print("BL barn at %s yaw %.2f" % [b.global_position, b.global_rotation.y])
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 60.0
	for i in 4:
		var d := Vector3(sin(i * PI / 2), 0, cos(i * PI / 2))
		cam.make_current()
		cam.look_at_from_position(b.global_position + d * 17.0 + Vector3.UP * 4.0, b.global_position + Vector3.UP * 3.0)
		for k in 40:
			await process_frame
		var hit := (ranch as Node3D).get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(b.global_position + d * 17.0 + Vector3.UP * 1.8, b.global_position + Vector3.UP * 1.8))
		print("BL side %d dir %s wall %s n %s %s" % [i, d, hit.get("position"), hit.get("normal"), (hit.get("collider") as Node).get_path() if hit.has("collider") else ""])
		var img := root.get_texture().get_image()
		img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		img.save_jpg(out.path_join("side%d.jpg" % i), 0.9)
	var o := b.global_position + Vector3.UP * 2.2
	for d: Vector3 in [Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT, Vector3.DOWN, Vector3.UP]:
		var h := (ranch as Node3D).get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * 14.0))
		print("BL inside %s -> %s" % [d, h.get("position", "nothing")])
	cam.look_at_from_position(b.global_position + Vector3(0, 2.4, 5.0), b.global_position + Vector3(0, 2.2, -5.0))
	for k in 40:
		await process_frame
	var im := root.get_texture().get_image()
	im.save_jpg(out.path_join("in.jpg"), 0.9)
	print("BL_DONE")
	quit()
