extends SceneTree
## The Sonic Rainboom as it plays in the valley (N15): a frame every 0.35 s of the cutaway.
## Run: -s res://scenes/test/rainboom_shot.gd -- --out=<abs dir>   Prints RAINBOOM_DONE.
const BootIntentScript := preload("res://world/boot_intent.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	root.get_window().size = Vector2i(1280, 720)
	BootIntentScript.driven = true
	change_scene_to_file("res://world/ranch.tscn")
	var ranch: Node = null
	for i in 3000:
		await process_frame
		ranch = current_scene
		if ranch != null and bool(ranch.get("boot_done")):
			break
	for i in 40:
		await process_frame
	var sky: Node = null
	for n in ranch.get_children():
		if n.has_method("sonic_rainboom"):
			sky = n
	if sky == null:
		print("RAINBOOM_FAIL no sky events")
		quit(1)
		return
	# Unfocused under the headless compositor, the game pauses itself: the scene's camera runs on
	# and everything it films stands still (2026-12-21, an empty sky with a caption).
	var cfg: Object = ranch.get("_settings")
	if cfg != null:
		cfg.set("pause_on_focus_loss", false)
	paused = false
	sky.call("sonic_rainboom")
	var t := 0.0
	var next := 0.15
	var k := 0
	while bool(sky.get("_busy")) and t < 12.0:
		await process_frame
		t += root.get_process_delta_time()
		if t >= next:
			next += 0.35
			var dash: Node3D = null
			for c in sky.get_children():
				if c is StageActor:
					dash = c
			print("RAINBOOM t %.2f paused %s can %s dash %s kids %d" % [t, paused, sky.can_process(),
				dash.global_position.snapped(Vector3.ONE * 0.1) if dash != null else "-", sky.get_child_count()])
			k += 1
			if DisplayServer.get_name() == "headless":
				continue
			k -= 1
			root.get_texture().get_image().save_jpg(out.path_join("%02d.jpg" % k), 0.9)
			k += 1
	# And the second one, from play (no cutaway).
	sky.call("sonic_rainboom")
	t = 0.0
	next = 0.7
	while bool(sky.get("_busy")) and t < 8.0:
		await process_frame
		t += root.get_process_delta_time()
		if t >= next:
			next += 0.7
			if DisplayServer.get_name() != "headless":
				root.get_texture().get_image().save_jpg(out.path_join("%02d.jpg" % k), 0.9)
			k += 1
	print("RAINBOOM_DONE %d frames %.1f s" % [k, t])
	quit(0)
