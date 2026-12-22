extends SceneTree
## The player running, from her own camera and from the side: a run, a turn, a sprint, a stop.
##   -s res://scenes/test/run_shot.gd -- --out=<dir>    RUN_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0].trim_prefix("--out=")
	var ranch: Node3D = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	await Boot.frames(self, 60)
	paused = false
	var player := ranch.get("player") as CharacterBody3D
	player.global_position = Vector3(-20, 5, -96)
	await Boot.frames(self, 40)
	var side := Camera3D.new()
	side.fov = 45.0
	ranch.add_child(side)
	var rig_cam := ranch.get_viewport().get_camera_3d()
	Input.action_press(&"move_forward")
	var n := 0
	for part in 2:
		if part == 1:
			Input.action_press(&"sprint")
		await create_timer(0.7).timeout
		for k in 8:
			await create_timer(0.085).timeout
			if k % 4 == 3:
				rig_cam.make_current()
			else:
				var v := player.velocity
				v.y = 0
				var d := v.normalized()
				var at := player.global_position + Vector3(0, 0.8, 0)
				side.global_position = at + d.cross(Vector3.UP) * 4.5 + Vector3(0, 0.3, 0) + d * 0.3
				side.look_at(at + d * 0.3)
				side.make_current()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(out.path_join("%02d.jpg" % n))
			n += 1
		print("RUN speed %.1f" % player.velocity.length())
	print("RUN_DONE")
	quit(0)
