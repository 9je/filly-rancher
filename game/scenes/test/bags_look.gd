extends SceneTree
## HER SADDLEBAGS, FITTED: each kind of pony with the first pair and the bigger, from the side, behind and at a run.
##   scratchpad/look.sh <tag> bags_look BAGS_DONE 9
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			dir = a.substr(9)
	root.msaa_3d = Viewport.MSAA_4X
	var stage := Node3D.new()
	root.add_child(stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.78, 0.6)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.9, 1.0)
	env.environment.ambient_light_energy = 0.45
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -30, 0)
	stage.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 38.0
	stage.add_child(cam)
	cam.make_current()
	var n := 0
	for race in 3:
		for many: int in [1, 2]:
			var p: CharacterBody3D = (load("res://actors/player/player.tscn") as PackedScene).instantiate()
			stage.add_child(p)
			p.set_physics_process(false)
			var look := PlayerLook.new()
			look.race = race
			p.call("apply_look", look)
			p.call("wear_bags", many)
			await process_frame
			cam.make_current()
			for view: Array in [[Vector3(-3.6, 1.7, 0.6), &"idle"], [Vector3(1.2, 2.2, 3.6), &"idle"], [Vector3(-3.4, 1.8, -1.6), &"gallop"]]:
				var ap: AnimationPlayer = p.get("_anim")
				for clip: String in ap.get_animation_list():
					if clip.get_file() == String(view[1]):
						ap.play(clip)
				cam.look_at_from_position(view[0], Vector3(0, 1.0, 0))
				for i in 14:
					await process_frame
				await RenderingServer.frame_post_draw
				if dir != "":
					var img := root.get_texture().get_image()
					img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
					img.save_jpg("%s/f_%04d.jpg" % [dir, n], 0.92)
				n += 1
			p.queue_free()
			await process_frame
	print("BAGS_DONE %d" % n)
	quit()
