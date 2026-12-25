extends SceneTree
## THE CAKE (world/job_cake.gd), played with the real key, by somepony who is not very good at it. With
## --headless it only plays; with a screen it takes pictures too.
##   -- --out=<abs> [--sent=pinkiepie]   CKP_DONE
var job: Node3D
var ranch: Node
var player: CharacterBody3D
var out := ""
var shot := 0
var t0 := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var sent: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--sent="):
			sent = Array(a.substr(7).split(",", false))
	if DisplayServer.get_name() == "headless":
		out = ""
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var story: Object = ranch.get("_game_state").get("story")
	player = ranch.get("player")

	story.call("set_var", "reveal_route", "heist")
	for f: String in ["has_scoop", "first_sight", "heist_seen", "heist_jar", "heist_key", "cab_intro", "cab_broken"]:
		story.call("set_flag", f)
	story.call("set_var", "heist_day", 6)
	story.call("set_var", "delivered_ids", sent)
	(ranch.get("_world") as Object).call("set_elapsed", 7.0 * 1200.0 + 300.0)
	for i in 120:
		await process_frame
	Cinematic.shared(self).skip()
	var w := 0.0
	while w < 15.0 and (job == null or int(job.get("state")) != 1):
		await process_frame
		w += root.get_process_delta_time()
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		job = (ranch.call("heist_board") as Node3D).get("cake_job")
	if job == null or int(job.get("state")) != 1:
		var hb: Node = ranch.call("heist_board")
		print("CKP no job, phase=%s board=%s up=%s on=%s day=%s cine=%s state=%s" % [ranch.get("_world").call("phase"), hb, hb.get("up"), hb.call("on"), ranch.get("_world").call("cycle_index"), Cinematic.is_playing(), job])
		quit()
		return
	print("CKP state=%s at=%s goal=%s" % [job.get("state"), job.call("spot"), ranch.call("guide_goal")])
	var set_: Node3D = job.get("_set")
	player.global_position = set_.to_global(Vector3(0.6, 0.3, 3.2))
	_look(job.call("spot"))
	await create_timer(1.0).timeout
	await _snap("spot")
	print("CKP offer='%s' alone=%s" % [job.call("offer", player.global_position), job.get("alone")])
	job.call("use")
	t0 = Time.get_ticks_msec()
	await _until(3, 12.0, "hello")
	var had := 0
	var drops := 0
	while int(job.get("state")) == 3 and Time.get_ticks_msec() - t0 < 90000 and not bool(job.get("_over")):
		# A hoof that is sometimes late; the third one misses the cake altogether.
		var aim: float = (float(job.get("top_from")) + float(job.get("top_wide")) * 0.5) * 0.2 + [0.0, 0.1, 0.45, -0.05, 0.3][drops % 5]
		if drops == 2:
			aim = 3.05
		if job.get("_hung") != null and absf(float(job.get("_x")) - aim) < 0.08:
			drops += 1
			await _snap("drop_%d" % drops)
			Input.action_press(&"interact")
			await process_frame
			await process_frame
			Input.action_release(&"interact")
			await create_timer(0.35).timeout
			print("CKP drop %d: layers=%s wide=%s slices=%s misses=%s" % [drops, job.get("layers"), job.get("top_wide"), job.get("slices"), job.get("falls")])
			await _snap("landed_%d" % drops)
		await process_frame
	await _until(4, 40.0, "end")
	print("CKP done=%s state=%s size=%s goal=%s, %.0f s" % [story.call("has_flag", "heist_cake"), job.get("state"), story.call("get_var", "heist_party", -1), ranch.call("guide_goal"), (Time.get_ticks_msec() - t0) / 1000.0])
	await create_timer(0.8).timeout
	await _snap("z_after")
	print("CKP_DONE")
	quit()


func _look(at: Vector3) -> void:
	var d := at - player.global_position
	(player.get_node(^"CameraPivot/CameraRig") as Node).call("reset_look", atan2(-d.x, -d.z))


func _until(state: int, most: float, called: String) -> void:
	var t := 0.0
	var n := 0
	while t < most and int(job.get("state")) != state:
		await process_frame
		t += root.get_process_delta_time()
		if t > n * 1.0:
			n += 1
			await _snap("%s_%02d" % [called, n])
	if t >= most:
		print("CKP waited too long: %s state=%s" % [called, job.get("state")])


func _snap(called: String) -> void:
	if out == "":
		return
	await preload("res://scenes/test/shot_image.gd").drawn()
	var img := preload("res://scenes/test/shot_image.gd").of(root)
	img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	img.save_jpg(out.path_join("%03d_%s.jpg" % [shot, called]), 0.9)
	shot += 1
	# Back into the frame: a key pressed after the drawing is nopony's "just pressed".
	await process_frame
