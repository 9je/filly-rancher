extends SceneTree
## THE HOLE (world/job_hole.gd), played with the real keys: every wall, one loud kick, one light dodged and
## one not. With --headless it only plays; with a screen it takes pictures too.
##   -- --out=<abs> [--sent=maudpie]   HOP_DONE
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
	(ranch.get("_world") as Object).call("set_elapsed", 7.0 * 1200.0 + 800.0)
	for i in 120:
		await process_frame
	Cinematic.shared(self).skip()
	var w := 0.0
	while w < 15.0 and (job == null or int(job.get("state")) != 1):
		await process_frame
		w += root.get_process_delta_time()
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		job = (ranch.call("heist_board") as Node3D).get("hole_job")
	if job == null or int(job.get("state")) != 1:
		var hb: Node = ranch.call("heist_board")
		print("HOP no job, phase=%s board=%s up=%s on=%s day=%s cine=%s state=%s" % [ranch.get("_world").call("phase"), hb, hb.get("up"), hb.call("on"), ranch.get("_world").call("cycle_index"), Cinematic.is_playing(), job])
		quit()
		return
	print("HOP state=%s at=%s goal=%s" % [job.get("state"), job.call("spot"), ranch.call("guide_goal")])
	player.global_position = ranch.call("_ground_point", (job.call("spot") as Vector3) + (job.call("_out") as Vector3) * 5.0) + Vector3(0, 0.2, 0)
	_look(job.call("spot"))
	await create_timer(1.0).timeout
	await _snap("lawn")
	player.global_position = ranch.call("_ground_point", (job.call("spot") as Vector3) + (job.call("_out") as Vector3) * 1.9) + Vector3(0, 0.2, 0)
	await create_timer(0.3).timeout
	print("HOP offer='%s'" % job.call("offer", player.global_position))
	job.call("use")
	await _until(3, 16.0, "hello")
	print("HOP down at %s, alone=%s" % [player.global_position, job.get("alone")])
	await _snap("in")
	t0 = Time.get_ticks_msec()
	var was := -1
	var loud := 0
	while int(job.get("state")) != 4 and Time.get_ticks_msec() - t0 < 150000:
		var i: int = job.get("through")
		if i != was:
			was = i
			print("HOP wall %d reached, %.0f s" % [i, (Time.get_ticks_msec() - t0) / 1000.0])
		if i >= 5:
			await _until(4, 25.0, "end")
			break
		if int(job.get("state")) != 3:
			await _until(3, 20.0, "scene%d" % i)
			continue
		if job.get("_beam") != null:
			await _dodge(loud == 1)
			continue
		var k: int = load("res://world/job_hole.gd").best(i)
		if not await _walk(job.call("_p", [-1.95, 0.0, 1.95][k], 0.0, 5.2 * (i + 1) - 1.25), 6.0):
			print("HOP can not get to wall %d stone %d, stuck at %s" % [i, k, player.global_position - Vector3(120, -160, 0)])
			await _snap("stuck")
			break
		var said := str(job.call("offer", player.global_position))
		if said == "knock":
			job.call("use")
			await create_timer(0.35).timeout
			await _snap("knock_%d" % i)
		elif said == "kick":
			# Wall 2 (the second) and wall 4 get one loud one first.
			var want_loud := (i == 1 and loud == 0) or (i == 3 and loud == 1)
			while bool(job.call("covered")) == want_loud:
				await process_frame
			loud += int(want_loud)
			job.call("use")
			await _snap("kick_%d" % i)
			await create_timer(0.5).timeout
		else:
			await process_frame
	print("HOP done=%s state=%s falls=%s through=%s back at %s inside=%s" % [story.call("has_flag", "heist_hole"), job.get("state"), job.get("falls"), job.get("through"), player.global_position, (ranch.get("rnl_world") as Node3D).visible == false])
	await create_timer(0.8).timeout
	await _snap("z_after")
	print("HOP_DONE")
	quit()


func _look(at: Vector3) -> void:
	var d := at - player.global_position
	(player.get_node(^"CameraPivot/CameraRig") as Node).call("reset_look", atan2(-d.x, -d.z))


func _walk(to: Vector3, most: float) -> bool:
	var t := 0.0
	while t < most and int(job.get("state")) == 3 and job.get("_beam") == null:
		var d := to - player.global_position
		if Vector2(d.x, d.z).length() < 0.35:
			Input.action_release(&"move_forward")
			_look(to + Vector3(0, 0, 3))
			return true
		_look(to)
		Input.action_press(&"move_forward")
		await physics_frame
		t += root.get_physics_process_delta_time()
	Input.action_release(&"move_forward")
	return t < most


## Keep to the far side of the light, or stand in it.
func _dodge(well: bool) -> void:
	var n := 0
	var t := 0.0
	while job.get("_beam") != null and int(job.get("state")) == 3:
		var b: Vector3 = (job.get("_beam") as Node3D).global_position
		var mid: Vector3 = job.call("_p", 0, 0, 5.2 * int(job.get("through")) + 2.6)
		var to := b
		if well:
			to = mid + (mid - b).normalized() * Vector3(1.9, 0, 1.6)
		var d := to - player.global_position
		if Vector2(d.x, d.z).length() > 0.3:
			_look(to)
			Input.action_press(&"move_forward")
		else:
			Input.action_release(&"move_forward")
		await physics_frame
		t += root.get_physics_process_delta_time()
		if t > 1.0 + n * 1.2:
			n += 1
			await _snap("light_%s_%d" % ["out" if well else "in", n])
	Input.action_release(&"move_forward")
	print("HOP light over, dodging=%s, falls=%s" % [well, job.get("falls")])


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
		print("HOP waited too long: %s state=%s" % [called, job.get("state")])


func _snap(called: String) -> void:
	if out == "":
		return
	await preload("res://scenes/test/shot_image.gd").drawn()
	var img := preload("res://scenes/test/shot_image.gd").of(root)
	img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	img.save_jpg(out.path_join("%03d_%s.jpg" % [shot, called]), 0.9)
	shot += 1
