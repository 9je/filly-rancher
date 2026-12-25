extends SceneTree
## Every pose of the copies, on the town green.   -- --frames=<abs dir>      LOOK_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const Crowd := preload("res://world/pinkie_crowd.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			dir = a.trim_prefix("--frames=")
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(ranch.get("_world") as Object).call("set_elapsed", 19 * 1200.0 + 300.0)
	var g := func(x: float, z: float) -> Vector3: return ranch.call("_ground_point", Vector3(x, 0, z))
	while not Crowd.ready_up(ranch):
		await process_frame
	var c := Crowd.new()
	ranch.add_child(c)
	var real := StageActor.spawn(ranch, &"pinkiepie", g.call(-72.0, -14.5))
	real.set_yaw(180.0)
	c.begin()
	for i in Crowd.POSES.size():
		c.put(Crowd.POSES[i], Crowd.stand(g.call(-80.0 + (i % 8) * 2.2, -21.0 + 3.4 * (i / 8)), PI))
	c.done()
	var cam := Camera3D.new()
	ranch.add_child(cam)
	cam.current = true
	var n := 0
	for v: Array in [[Vector3(-73, 4.4, -9.5), Vector3(-72.5, 3.2, -20), 60.0], [Vector3(-78.5, 3.6, -12.0), Vector3(-77.5, 3.3, -20), 40.0], [Vector3(-70, 3.6, -12.0), Vector3(-70.0, 3.3, -20), 40.0],
			[Vector3(-74, 3.8, -13.0), Vector3(-74, 3.3, -18), 40.0],
			# the lane, from its foot; and back
			[Vector3(-52, 12, -21), Vector3(-72, 2, -21), 52.0], [Vector3(-55, 14, -20), Vector3(-76, 2, -20), 60.0], [Vector3(-94, 12, -19), Vector3(-74, 2, -20), 60.0], [Vector3(-70, 5, -4), Vector3(-88, 6, -6), 60.0]]:
		cam.global_position = v[0]
		cam.look_at(v[1])
		cam.fov = v[2]
		for k in 12:
			await process_frame
		if dir != "":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % n), 0.9)
		n += 1
	print("LOOK_DONE")
	quit(0)
