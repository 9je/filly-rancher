extends SceneTree
## THE CELLO (world/job_cello.gd), played with the real keys, by somepony with fair rhythm. With --headless
## it only plays; with a screen it takes pictures too.
##   -- --out=<abs> [--sent=octavia]   CLP_DONE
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
	for f: String in ["has_scoop", "first_sight", "heist_seen", "heist_jar", "heist_key", "heist_cake", "rec_met", "rec_done", "cab_intro", "cab_broken"]:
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
		job = (ranch.call("heist_board") as Node3D).get("cello_job")
	if job == null or int(job.get("state")) != 1:
		var hb: Node = ranch.call("heist_board")
		print("CLP no job, phase=%s board=%s up=%s on=%s day=%s cine=%s state=%s" % [ranch.get("_world").call("phase"), hb, hb.get("up"), hb.call("on"), ranch.get("_world").call("cycle_index"), Cinematic.is_playing(), job])
		quit()
		return
	print("CLP wall is %.2f further out than guessed" % job.call("_further"))
	print("CLP state=%s at=%s goal=%s" % [job.get("state"), job.call("spot"), ranch.call("guide_goal")])
	player.global_position = (job.call("_g", Vector3(0.5, 0, 6.0)) as Vector3) + Vector3(0, 0.3, 0)
	_look(job.call("spot"))
	await create_timer(1.0).timeout
	await _snap("spot")
	player.global_position = (job.call("_g", Vector3(0.2, 0, 3.4)) as Vector3) + Vector3(0, 0.3, 0)
	await create_timer(0.3).timeout
	print("CLP offer='%s' alone=%s" % [job.call("offer", player.global_position), job.get("alone")])
	job.call("use")
	t0 = Time.get_ticks_msec()
	await _until(3, 12.0, "hello")
	var notes: Array = (load("res://world/job_cello.gd") as Script).get("NOTES")
	var i := 0
	var said := 0
	while int(job.get("state")) == 3 and Time.get_ticks_msec() - t0 < 100000:
		var t: float = job.get("_t")
		if t < 1.0:
			i = 0
		while i < notes.size() and float(notes[i][0]) + 0.2 < t:
			i += 1
		if i < notes.size():
			var want: int = notes[i][1]
			var at: int = job.get("lane")
			if want != at:
				var key := &"move_left" if want < at else &"move_right"
				Input.action_press(key)
				await process_frame
				await process_frame
				Input.action_release(key)
			# Every fourth one is a hair late, and every ninth is much too early.
			var off: float = 0.12 if i % 4 == 3 else 0.0
			if i % 9 == 8:
				off = -0.4
			if t >= float(notes[i][0]) + off:
				if i % 3 == 0:
					await _snap("note_%d" % i)
				Input.action_press(&"interact")
				await process_frame
				await process_frame
				Input.action_release(&"interact")
				i += 1
		if int(job.get("hits")) / 6 > said:
			said = int(job.get("hits")) / 6
			print("CLP hits=%s loud=%s again=%s t=%.1f" % [job.get("hits"), job.get("loud"), job.get("falls"), t])
		await process_frame
	await _until(4, 40.0, "end")
	print("CLP done=%s state=%s hits=%s loud=%s again=%s goal=%s, %.0f s" % [story.call("has_flag", "heist_cello"), job.get("state"), job.get("hits"), job.get("loud"), job.get("falls"), ranch.call("guide_goal"), (Time.get_ticks_msec() - t0) / 1000.0])
	await create_timer(0.8).timeout
	await _snap("z_after")
	print("CLP_DONE")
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
		print("CLP waited too long: %s state=%s" % [called, job.get("state")])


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
