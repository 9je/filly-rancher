extends SceneTree
## A pony game's prop burst (Berry Punch: 18 spheres, 10 cylinders) added in one frame, after
## the ranch settles: fresh primitive meshes vs shared ones. Prints BURST mode ms (frame time).
const Boot := preload("res://scenes/test/ps_boot.gd")
const GroundCue := preload("res://world/ground_cue.gd")


func _initialize() -> void:
	_run.call_deferred()


func _frame_ms() -> float:
	var a := Time.get_ticks_usec()
	await process_frame
	await process_frame
	return (Time.get_ticks_usec() - a) / 1000.0


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	ranch.get("_game_state").get("story").call("set_flag", "intro_mayor")
	while Cinematic.shared(self).playing:
		await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await Boot.frames(self, 120)
	var pl: Node3D = ranch.get("player")
	var cam := root.get_viewport().get_camera_3d()
	for round in 3:
		for mode in ["decal", "fresh", "none"]:
			var holder := Node3D.new()
			var shared_s := SphereMesh.new()
			var shared_c := CylinderMesh.new()
			var base := Time.get_ticks_usec()
			for k in 28:
				if mode == "none":
					break
				if mode == "decal":
					if k < 2:
						var d: Decal = GroundCue.make(Color(1.0, 0.85, 0.3), 0.95, 1.4)
						holder.add_child(d)
					continue
				var m := MeshInstance3D.new()
				if mode == "fresh":
					m.mesh = SphereMesh.new() if k < 18 else CylinderMesh.new()
				else:
					m.mesh = shared_s if k < 18 else shared_c
				var mat := StandardMaterial3D.new()
				mat.albedo_color = Color(0.5, 0.15, 0.6)
				m.material_override = mat
				holder.add_child(m)
				m.position = Vector3((k % 7) * 0.4, 0.3, (k / 7) * 0.4)
			root.add_child(holder)
			holder.global_position = cam.global_position - cam.global_basis.z * 4.0
			var add_ms := (Time.get_ticks_usec() - base) / 1000.0
			var ms: float = await _frame_ms()
			print("BURST round=%d mode=%s add=%.1f two_frames=%.1f ms" % [round, mode, add_ms, ms])
			await Boot.frames(self, 30)
			holder.queue_free()
			await Boot.frames(self, 30)
	print("BURST_DONE")
	quit(0)
