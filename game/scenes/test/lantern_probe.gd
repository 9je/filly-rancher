extends SceneTree
## THE LANTERN (world/job_lantern.gd), played with the real keys, or on hoof with Derpy sent. With --headless
## it only plays; with a screen it takes pictures too.
##   -- --out=<abs> [--sent=derpyhooves]   LNP_DONE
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
	for f: String in ["has_scoop", "first_sight", "heist_seen", "heist_jar", "heist_key", "heist_hole", "cab_intro", "cab_broken"]:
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
		job = (ranch.call("heist_board") as Node3D).get("lantern_job")
	if job == null or int(job.get("state")) != 1:
		var hb: Node = ranch.call("heist_board")
		print("LNP no job, phase=%s board=%s up=%s on=%s day=%s cine=%s state=%s" % [ranch.get("_world").call("phase"), hb, hb.get("up"), hb.call("on"), ranch.get("_world").call("cycle_index"), Cinematic.is_playing(), job])
		quit()
		return
	print("LNP state=%s at=%s goal=%s guards=%d" % [job.get("state"), job.call("spot"), ranch.call("guide_goal"), (job.get("guards") as Array).size()])
	player.global_position = (job.call("spot") as Vector3) + Vector3(1.6, 0.3, 1.0)
	_look(job.call("spot"))
	await create_timer(1.0).timeout
	await _snap("spot")
	print("LNP offer='%s' alone=%s" % [job.call("offer", player.global_position), job.get("alone")])
	job.call("use")
	t0 = Time.get_ticks_msec()
	if job.get("alone"):
		await _on_hoof()
	else:
		await _until(3, 12.0, "hello")
		await _by_air()
	await _until(5, 25.0, "end")
	print("LNP done=%s state=%s falls=%s at %s goal=%s" % [story.call("has_flag", "heist_lantern"), job.get("state"), job.get("falls"), player.global_position, ranch.call("guide_goal")])
	await create_timer(0.8).timeout
	await _snap("z_after")
	print("LNP_DONE")
	quit()


## Steers for whoever comes next, and drops when the mark goes green.
func _by_air() -> void:
	var guards: Array = job.get("guards")
	var had := 0
	var next := 0.0
	var dropped := 0
	while int(job.get("state")) == 3 and Time.get_ticks_msec() - t0 < 100000:
		var a: float = job.get("_a")
		var best: Variant = null
		var gap := 99.0
		var h: Node3D = job.call("_house")
		for g: Dictionary in guards:
			if g.stamped:
				continue
			var d: Vector3 = (job.call("ahead", g, 1.0) as Vector3) - h.global_position
			var at := Vector2(d.dot(h.global_basis.x.normalized()), d.dot(h.global_basis.z.normalized()))
			var k := fposmod(atan2(at.y / 12.2, at.x / 14.0) - a - 0.5, TAU)
			if k < gap:
				gap = k
				best = at
		Input.action_release(&"move_left")
		Input.action_release(&"move_right")
		if best != null:
			# How far out he is, on her scale.
			var off := -6.0
			while off < 5.2 and Vector2((best as Vector2).x / (14.0 + off), (best as Vector2).y / (12.2 + off)).length() > 1.0:
				off += 0.2
			var err: float = off - float(job.get("_off"))
			if absf(err) > 0.25:
				Input.action_press(&"move_right" if err * float(job.get("side")) > 0.0 else &"move_left", clampf(absf(err), 0.3, 1.0))
		if job.get("under") >= 0 and float(job.get("_cool")) <= 0.0 and Time.get_ticks_msec() > next:
			next = Time.get_ticks_msec() + 500.0
			dropped += 1
			await _snap("drop_%d" % dropped)
			Input.action_press(&"interact")
			await process_frame
			await process_frame
			Input.action_release(&"interact")
		await process_frame
		if int(job.call("stamped")) != had:
			had = job.call("stamped")
			print("LNP %d stamped, %.0f s, %d dropped" % [had, (Time.get_ticks_msec() - t0) / 1000.0, dropped])
			await _snap("stamped_%d" % had)


## In front of the first one, once; then up behind each.
func _on_hoof() -> void:
	var guards: Array = job.get("guards")
	while Cinematic.is_playing():
		Cinematic.shared(self).skip()
		await process_frame
	var first: Node3D = guards[0].node
	player.global_position = first.global_position - first.global_basis.z.normalized() * 2.5 + Vector3(0, 0.1, 0)
	await create_timer(0.4).timeout
	await _snap("seen")
	print("LNP you %s him %s facing %s state=%s up=%s cine=%s" % [player.global_position, first.global_position, -first.global_basis.z, job.get("state"), guards[0].up, Cinematic.is_playing()])
	print("LNP in front of him: falls=%s" % job.get("falls"))
	await _until(4, 6.0, "out")
	print("LNP back at %.1f m from the sack" % player.global_position.distance_to(job.call("spot")))
	for i in guards.size():
		var n: Node3D = guards[i].node
		var t := 0.0
		while t < 12.0 and int(job.get("state")) == 4 and not guards[i].stamped:
			player.global_position = n.global_position + n.global_basis.z.normalized() * 1.1 + Vector3(0, 0.05, 0)
			player.velocity = Vector3.ZERO
			_look(n.global_position)
			await physics_frame
			t += root.get_physics_process_delta_time()
			if t > 0.5 and str(job.call("offer", player.global_position)) != "":
				await _snap("behind_%d" % i)
				job.call("use")
				await create_timer(0.6).timeout
		print("LNP %d stamped=%s falls=%s" % [i, guards[i].stamped, job.get("falls")])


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
		print("LNP waited too long: %s state=%s" % [called, job.get("state")])


func _snap(called: String) -> void:
	if out == "":
		return
	await preload("res://scenes/test/shot_image.gd").drawn()
	var img := preload("res://scenes/test/shot_image.gd").of(root)
	img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	img.save_jpg(out.path_join("%03d_%s.jpg" % [shot, called]), 0.9)
	shot += 1
