extends SceneTree
## THE BOARD IN THE BARN (world/heist_board.gd): walk up, the first look, put the jar down, some jobs done.
##   -- --out=<abs> [--sent=octavia,maudpie] [--fps=2]   HBP_DONE


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var sent := ["octavia"]
	var fps := 1.5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--sent="):
			sent = Array(a.substr(7).split(",", false))
		elif a.begins_with("--fps="):
			fps = float(a.substr(6))
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var story: Object = ranch.get("_game_state").get("story")
	var player := ranch.get("player") as CharacterBody3D
	story.call("set_var", "reveal_route", "heist")
	story.call("set_flag", "first_sight")
	story.call("set_var", "fs_her", "lyra")
	story.call("set_var", "her_jar", "lyra")
	story.call("set_var", "heist_day", 6)
	story.call("set_var", "delivered_ids", sent)
	(ranch.get("_world") as Object).call("set_elapsed", 7.0 * 1200.0 + 200.0)
	var h: Node3D = ranch.call("heist_board")
	for i in 240:
		await process_frame
	print("HBP up=%s calling=%s goal=%s" % [h.get("up"), h.call("calling"), ranch.call("guide_goal")])
	var stand: Vector3 = (h.call("spot") as Node3D).global_position
	player.global_position = stand + Vector3(1.0, 0.2, 6.4)
	Cinematic.shared(self).skip()
	for i in 90:
		await process_frame
	await _snap(out, "a_door")
	# In at the door on her own four hooves.
	var way := (stand + Vector3(1.0, 0, 1.0) - player.global_position).slide(Vector3.UP).normalized()
	for i in 200:
		player.velocity = Vector3(way.x * 4.0, player.velocity.y, way.z * 4.0)
		player.move_and_slide()
		await physics_frame
		if Cinematic.is_playing() or player.global_position.z < stand.z + 1.6:
			break
	print("HBP walked in to %s (board spot %s)" % [player.global_position, stand])
	var t := 0.0
	var n := 0
	if bool(ranch.call("scene_free")) == false:
		print("HBP not free")
	while t < 40.0:
		await process_frame
		t += root.get_process_delta_time()
		if t * fps > n and Cinematic.is_playing():
			await _snap(out, "b_%03d" % n)
			n += 1
		if bool(story.call("has_flag", "heist_seen")) and not Cinematic.is_playing():
			break
	player.global_position = stand + Vector3(0, 0.1, 0.4)
	for i in 50:
		await process_frame
	await _snap(out, "c_before")
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	cam.fov = 55.0
	cam.look_at_from_position(stand + Vector3(1.6, 1.5, 0), stand + Vector3(-2.7, 1.3, 0))
	print("HBP offer '%s'" % h.call("offer", player.global_position))
	await _snap(out, "c_z")
	h.call("use")
	player.global_position += Vector3(0, 0, 1.6)
	for j: StringName in [&"key", &"hole", &"cello", &"cloud", &"cake", &"lantern"]:
		h.call("finish", j)
	cam.make_current()
	for i in 60:
		await process_frame
	cam.make_current()
	await _snap(out, "d_after")
	print("HBP jobs=%d jar=%s at=%s" % [h.call("jobs_done"), story.call("has_flag", "heist_jar"), player.global_position])
	print("HBP_DONE")
	quit()


func _snap(out: String, called: String) -> void:
	await preload("res://scenes/test/shot_image.gd").drawn()
	var img := preload("res://scenes/test/shot_image.gd").of(root)
	img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	img.save_jpg(out.path_join(called + ".jpg"), 0.9)
