extends SceneTree
## Flutterbat (world/show_finds.gd), standing still for her picture: hung up, wrapped, and hissing.  --frames=<abs dir>   POSE_DONE
const Finds := preload("res://world/show_finds.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			dir = a.substr(9)
	var stage := Node3D.new()
	root.add_child(stage)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("6b7fb8")
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.7
	stage.add_child(we)
	var sun := DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation = Vector3(-0.8, 0.4, 0)
	var cam := Camera3D.new()
	cam.fov = 40
	stage.add_child(cam)
	cam.position = Vector3(1.8, 1.7, 7.6)
	cam.look_at(Vector3(1.8, 1.4, 0))
	for i in 3:
		var her := StageActor.spawn(stage, &"fluttershy", Vector3(i * 1.9, 0, 0))
		Finds.batty(her)
		if i == 2:
			Finds.hiss(her)
			her.position = Vector3(3.9, 0.3, 0)
			her.rotation = Vector3(0, PI, 0)
		else:
			her.position = Vector3(i * 1.9, 2.9, 0)
			her.rotation = Vector3(0, PI + 0.7 * i, PI)
		if i == 0:
			for mi: MeshInstance3D in her.body.find_children("*", "MeshInstance3D", true, false):
				print("POSE %s %s" % [mi.name, mi.is_visible_in_tree()])
			for s: Skeleton3D in her.body.find_children("*", "Skeleton3D", true, false):
				for b in s.get_bone_count():
					print("BONE ", s.get_bone_name(b), " ", (s.global_transform * s.get_bone_global_pose(b)).origin - her.global_position)
	for i in 50:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(dir.path_join("f_0000.jpg"), 0.9)
	print("POSE_DONE")
	quit(0)
