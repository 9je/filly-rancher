extends SceneTree
## THE KEY (world/job_key.gd): one run that is caught, one that tiptoes, with the real keys.
##   -- --out=<abs> [--sent=trixie]   KYP_DONE
const PATH: Array[Vector2] = [Vector2(0.5, 9.2), Vector2(-0.9, 7.3), Vector2(0.5, 6.4), Vector2(0.75, 5.45)]
var job: Node3D
var ranch: Node
var player: CharacterBody3D
var out := ""
var shot := 0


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
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	var story: Object = ranch.get("_game_state").get("story")
	player = ranch.get("player")
	story.call("set_var", "reveal_route", "heist")
	for f: String in ["has_scoop", "first_sight", "heist_seen", "heist_jar", "cab_intro", "cab_broken"]:
		story.call("set_flag", f)
	story.call("set_var", "cab_items", 3)
	story.call("set_var", "heist_day", 6)
	story.call("set_var", "delivered_ids", sent)
	(ranch.get("_world") as Object).call("set_elapsed", 7.0 * 1200.0 + 670.0)
	for i in 120:
		await process_frame
	Cinematic.shared(self).skip()
	var cab: Node3D = ranch.call("vanishing_cabinet")
	player.global_position = cab.call("_p", Vector2(2, 30), 0.3)
	var t := 0.0
	while t < 12.0 and (job == null or int(job.get("state")) != 1):
		await process_frame
		t += root.get_process_delta_time()
		job = (ranch.call("heist_board") as Node3D).get("key_job")
	for i in 60:
		await process_frame
	print("KYP state=%s goal=%s t=%.1f phase=%s" % [job.get("state") if job != null else "none", ranch.call("guide_goal"), t, ranch.get("_world").call("phase")])
	if job == null or int(job.get("state")) != 1:
		print("KYP_DONE")
		quit()
		return
	await _snap("wait")
	player.global_position = cab.call("_p", Vector2(0.6, 13.5), 0.3)
	await _film_out("open", 14.0)
	print("KYP open done state=%s" % job.get("state"))
	await _snap("back")
	# One: run at her.
	await _go(false, 12.0)
	print("KYP after running: falls=%d" % job.get("falls"))
	await _snap("caught")
	await create_timer(2.0).timeout
	# Two: tiptoe while the trick is on.
	await _go(true, 80.0)
	print("KYP at the ring: offer='%s' falls=%d" % [job.call("offer", player.global_position), job.get("falls")])
	await _snap("ring")
	(ranch.call("heist_board") as Node3D).call("use")
	await _film_out("end", 25.0)
	print("KYP done=%s state=%s cab=%s her pos=%s visible=%s" % [story.call("has_flag", "heist_key"), job.get("state"), cab.get("state"), player.global_position, player.visible])
	await _snap("z_after")
	print("KYP_DONE")
	quit()


func _go(tiptoe: bool, most: float) -> void:
	var t := 0.0
	var leg := 0
	var n := 0
	var falls: int = job.get("falls")
	var cab: Node3D = ranch.call("vanishing_cabinet")
	while t < most:
		await physics_frame
		t += root.get_physics_process_delta_time()
		var st: int = job.get("state")
		if st == 6 or int(job.get("falls")) > falls:
			if not tiptoe:
				break
			falls = job.get("falls")
			print("KYP asked to sit, at leg %d, t=%.1f" % [leg, t])
			leg = 0
			_press(false, false)
			continue
		if tiptoe and str(job.call("offer", player.global_position)) != "" and float(job.get("_t")) > 1.4 and st == 2:
			break
		var to: Vector3 = cab.call("_p", PATH[leg])
		var d := to - player.global_position
		if Vector2(d.x, d.z).length() < 0.35:
			leg = mini(leg + 1, PATH.size() - 1)
		(player.get_node(^"CameraPivot/CameraRig") as Node).call("reset_look", atan2(-d.x, -d.z))
		var go := not tiptoe or st == 2 and (float(job.get("_t")) > 0.35)
		# Past the hedge only with a whole trick ahead.
		if tiptoe and leg == 2 and bool(job.call("hidden")) and float(job.get("_t")) < 3.2:
			go = false
		_press(go, tiptoe)
		if t > n * 1.4 and n < 14:
			n += 1
			await _snap("%s_%02d_st%d" % ["tip" if tiptoe else "run", n, st])
	_press(false, false)


func _press(go: bool, soft: bool) -> void:
	for a: Array in [[&"move_forward", go], [&"sneak", go and soft]]:
		if a[1]:
			Input.action_press(a[0])
		else:
			Input.action_release(a[0])


func _film_out(called: String, most: float) -> void:
	var t := 0.0
	var n := 0
	var begun := false
	while t < most:
		await process_frame
		t += root.get_process_delta_time()
		if Cinematic.is_playing():
			begun = true
			if t > n * 0.9:
				n += 1
				await _snap("%s_%02d" % [called, n])
		elif begun:
			break


func _snap(called: String) -> void:
	if out == "":
		return
	await preload("res://scenes/test/shot_image.gd").drawn()
	var img := preload("res://scenes/test/shot_image.gd").of(root)
	img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	img.save_jpg(out.path_join("%03d_%s.jpg" % [shot, called]), 0.9)
	shot += 1
