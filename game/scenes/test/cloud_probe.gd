extends SceneTree
## THE CLOUD (world/job_cloud.gd), played with the real key: careful, then not, then careful. With --headless
## it only plays; with a screen it takes pictures too.
##   -- --out=<abs> [--sent=rainbowdash]   CDP_DONE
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
	(ranch.get("_world") as Object).call("set_elapsed", 7.0 * 1200.0 + 665.0)
	for i in 120:
		await process_frame
	Cinematic.shared(self).skip()
	var w := 0.0
	while w < 15.0 and (job == null or int(job.get("state")) != 1):
		await process_frame
		w += root.get_process_delta_time()
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		job = (ranch.call("heist_board") as Node3D).get("cloud_job")
	if job == null or int(job.get("state")) != 1:
		var hb: Node = ranch.call("heist_board")
		print("CDP no job, phase=%s board=%s up=%s on=%s day=%s cine=%s state=%s" % [ranch.get("_world").call("phase"), hb, hb.get("up"), hb.call("on"), ranch.get("_world").call("cycle_index"), Cinematic.is_playing(), job])
		quit()
		return
	print("CDP state=%s at=%s goal=%s roof=%.1f over the grass" % [job.get("state"), job.call("spot"), ranch.call("guide_goal"), (job.call("roof") as Vector3).y - (job.call("spot") as Vector3).y])
	player.global_position = (job.call("spot") as Vector3) + Vector3(1.0, 0.3, 2.2)
	_look(job.call("spot"))
	await create_timer(1.0).timeout
	await _snap("spot")
	print("CDP offer='%s' alone=%s" % [job.call("offer", player.global_position), job.get("alone")])
	job.call("use")
	t0 = Time.get_ticks_msec()
	await _until(3, 12.0, "hello")
	var was := 0
	var strikes := 0
	var n := 0
	while int(job.get("state")) == 3 and Time.get_ticks_msec() - t0 < 110000:
		var k: float = job.get("along")
		var he: int = job.get("guard_is")
		# Past half way, and until he has got his fan out once, nopony has told this one the rules.
		var fool: bool = k > 0.4 and int(job.get("falls")) == 0
		if he == 0 or fool:
			Input.action_press(&"move_forward")
		elif float(job.get("_guard_t")) < 0.3 or he == 2:
			Input.action_release(&"move_forward")
		if he != was:
			was = he
			n += 1
			if n % 3 == 0:
				await _snap("he_%d_%d" % [n, he])
		if int(job.get("strikes")) != strikes:
			strikes = job.get("strikes")
			print("CDP strikes=%d fans=%s along=%.2f, %.0f s" % [strikes, job.get("falls"), k, (Time.get_ticks_msec() - t0) / 1000.0])
			await _snap("strike_%d" % strikes)
		await process_frame
	Input.action_release(&"move_forward")
	print("CDP there, %.0f s, fans=%s" % [(Time.get_ticks_msec() - t0) / 1000.0, job.get("falls")])
	await _until(4, 40.0, "end")
	print("CDP done=%s state=%s goal=%s, %.0f s" % [story.call("has_flag", "heist_cloud"), job.get("state"), ranch.call("guide_goal"), (Time.get_ticks_msec() - t0) / 1000.0])
	await create_timer(0.8).timeout
	await _snap("z_after")
	print("CDP_DONE")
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
		print("CDP waited too long: %s state=%s" % [called, job.get("state")])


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
