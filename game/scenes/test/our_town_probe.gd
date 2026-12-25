extends SceneTree
## A STRAIGHTER ROAD (world/our_town.gd), with the real keys, the way somepony plays it who has not read anything: she
## goes before she toots, she brakes for no reason, she steers a thing that does not steer.
##   -- [--quit_it] climb up, drive, hold Esc: nothing happened    [--after] only what stays, and one of the row's days
##   -- [--free] no vsync: what a frame really costs (not under --fixed-fps)
##   -- [--turn] with --after: turn her round     [--left] with --after: the Mayor's side has been left
## Ends with ROAD_DONE; "BAD" is a failure.
const Boot := preload("res://scenes/test/ps_boot.gd")
var ranch: Node
var player: CharacterBody3D
var town: Node3D
var job: Node3D
var story: Object
var held := {}


func _initialize() -> void:
	_run.call_deferred()
	process_frame.connect(_tally)


func arg(key: String) -> bool:
	return OS.get_cmdline_user_args().has("--" + key)


func bad(what: String) -> void:
	print("BAD ", what)


# --cost: every 5 s, what a frame takes to draw (graphics card, processor) and to run, in ms.
var _cost := {"gpu": [], "cpu": [], "run": []}
var _cost_t := 0.0


func _tally() -> void:
	if town != null and job != null and is_instance_valid(job):
		preload("res://scenes/test/frame_book.gd").part = "road state %d part %d%s" % [job.get("state"), job.get("part"), " after" if arg("after") else ""]
	if not arg("cost"):
		return
	var rid := root.get_viewport_rid()
	if _cost_t == 0.0:
		RenderingServer.viewport_set_measure_render_time(rid, true)
	_cost.gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	_cost.cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
	_cost.run.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	_cost_t += root.get_process_delta_time()
	if _cost.gpu.size() < 300:
		return
	var line := "COST %5.0f s part %s" % [Time.get_ticks_msec() / 1000.0, job.get("part") if job != null and is_instance_valid(job) else "-"]
	for k: String in ["gpu", "cpu", "run"]:
		var a: Array = _cost[k]
		a.sort()
		line += "  %s %.1f/%.1f/%.1f" % [k, a[a.size() / 2], a[int(a.size() * 0.95)], a[-1]]
		a.clear()
	print(line, "  draws %d tris %dk" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)) / 1000])


func wait(secs: float) -> void:
	var w := 0.0
	while w < secs:
		await process_frame
		w += root.get_process_delta_time()


func until(f: Callable, most: float, what: String) -> bool:
	var w := 0.0
	while not f.call():
		await process_frame
		w += root.get_process_delta_time()
		if w > most:
			bad("waited %d s for %s" % [int(most), what])
			return false
	return true


func hold(a: StringName, on: bool) -> void:
	if bool(held.get(a, false)) == on:
		return
	held[a] = on
	if on:
		Input.action_press(a)
	else:
		Input.action_release(a)


func tap(a: StringName) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = true
	Input.parse_input_event(e)
	await wait(0.08)
	e = InputEventAction.new()
	e.action = a
	e.pressed = false
	Input.parse_input_event(e)
	await process_frame


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	(load("res://scenes/test/voice_watch.gd") as Script).call("on", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	story = ranch.call("get_story")
	player = ranch.get("player")
	for f: String in ["has_scoop", "first_sight", "sight_done", "cab_intro", "cab_broken", "stray_met", "stray_told", "stray_down", "dash_met", "dash_raced", "dash_done", "permit_lake", "tour_done", "imp_seen", "imp_ball", "imp_water"]:
		story.call("set_flag", f)
	story.call("set_var", "stray_got", 7)
	story.call("set_var", "stray_day", 6)
	story.call("set_var", "reveal_route", "steward")
	story.call("set_var", "imp_from", 8)
	story.call("set_var", "imp_day", 9)
	story.call("set_var", "delivered_ids", ["pinkiepie", "lyra", "carrottop"])
	(ranch.get("_world") as Object).call("set_elapsed", 10.0 * 1200.0 + 300.0)
	if arg("after"):
		story.call("set_flag", "road_done")
		story.call("set_var", "road_n", 1)
		story.call("set_var", "road_day", 9)
		if arg("left"):
			story.call("set_var", "reveal_route", "heist")
	await wait(2.0)
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	town = ranch.call("our_town")
	job = town.get("job")
	if arg("after"):
		await _after()
	else:
		await _play()
	print("ROAD_DONE")
	quit()


func _free() -> void:
	var w := 0.0
	while w < 25.0 and (Cinematic.is_playing() or not bool(ranch.call("scene_free"))):
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await wait(0.3)
		w += 0.3


func _play() -> void:
	player.global_position = Vector3(-70, 3.4, -10)
	await _free()
	if not await until(func() -> bool: return town.get("_machine") != null, 30.0, "the roller"):
		print("  comes: sent=%s jobs=%s day=%s phase=%s quiet=%s" % [story.call("get_var", "gray_sent", 0), town.call("_jobs_done"), town.get("day"), town.get("phase"), town.call("quiet")])
		return
	var t := Time.get_ticks_usec()
	town.call("things")
	print("ROAD lead=%s things in %.1f ms" % [town.call("lead") != null, (Time.get_ticks_usec() - t) / 1000.0])
	for e: Dictionary in town.call("things"):
		print("ROAD on the line: %s s %.1f..%.1f u %.1f..%.1f high %.1f %s" % [e.called, e.s0, e.s1, e.u0, e.u1, e.high, "HOUSE" if e.house else ""])
	await wait(1.5)
	var cam := Vector3.ZERO
	player.global_position = (town.get("_spot") as Node3D).global_position + Vector3(-4, 0.4, 3)
	await wait(1.5)
	await _free()
	player.global_position = (town.get("_spot") as Node3D).global_position + Vector3(0, 0.3, 0)
	await wait(0.8)
	print("ROAD offer='%s'" % town.call("offer", player.global_position))
	await tap(&"interact")
	if not await until(func() -> bool: return int(job.get("state")) == 2, 25.0, "the start"):
		return
	var tt := 0.0
	var worst := 0.0
	var worst_at := 0.0
	var slow := 0
	var n := 0
	var over := [0, 0]
	if arg("free"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var bonks := 0
	var was_v := 0.0
	while int(job.get("state")) == 2 and not bool(job.get("done_")) and tt < 170.0:
		await process_frame
		var dt := root.get_process_delta_time()
		tt += dt
		n += 1
		if dt > worst and n > 5:
			worst = dt
			worst_at = tt
		slow += int(dt > 0.0247)
		over[0] += int(dt > 0.0168)
		over[1] += int(dt > 0.034)
		var v := float(job.get("v"))
		if v < -1.0 and was_v >= -1.0:
			bonks += 1
		was_v = v
		_bot(tt, bonks)
		if arg("quit_it") and tt > 22.0:
			for a: StringName in held.keys():
				hold(a, false)
			Cinematic.shared(self).skip()
			await until(func() -> bool: return not bool(town.get("busy")), 12.0, "walking away")
			var gone := 0
			for e: Dictionary in town.call("things"):
				var x: Transform3D = preload("res://systems/placed.gd").at((e.m as MultiMeshInstance3D).multimesh, e.i)
				gone += int(x.origin.y < -20.0)
			if town.get("_ropes_were") != null:
				bad("the ropes did not come back")
			print("ROAD walked away: done=%s gone=%d at=%s" % [town.call("has", "road_done"), gone, player.global_position])
			if bool(town.call("has", "road_done")) or gone > 0:
				bad("something of it stayed")
			await wait(3.0)
			return
	for a: StringName in held.keys():
		hold(a, false)
	print("ROAD played %.1f s, bonks=%d well=%.2f, frame worst %.1f ms at %.1f s, %d slow of %d" % [tt, bonks, job.get("well"), worst * 1000.0, worst_at, slow, n])
	print("ROAD frames: mean %.1f ms, %d over 16.8, %d over 34, of %d" % [tt * 1000.0 / maxi(n, 1), over[0], over[1], n])
	if tt >= 170.0:
		bad("never done: part=%s s=%s v=%s" % [job.get("part"), job.get("s"), job.get("v")])
	await until(func() -> bool: return not bool(town.get("busy")), 40.0, "the end")
	print("ROAD ropes gone=%s" % [town.get("_ropes_were") != null])
	print("ROAD done=%s n=%s gray=%s imp_day=%s" % [town.call("has", "road_done"), town.call("num", "road_n", -1), town.call("num", "gray_sent", 0), town.call("num", "imp_day", -1)])
	if not bool(town.call("has", "road_done")):
		bad("not done")
	await wait(6.0)
	await _views()


var _late := 0.0
func _bot(tt: float, bonks: int) -> void:
	var part := int(job.get("part"))
	# She holds the key, lets go of it now and then, and tries the others.
	hold(&"move_forward", fmod(tt, 9.0) > 0.7)
	hold(&"move_left", tt > 5.0 and tt < 6.5)
	hold(&"move_back", tt > 7.0 and tt < 7.6)
	if part == 2 and fmod(tt, 1.6) < 0.02:
		tap(&"interact")
	if part != 0:
		return
	var h: Dictionary = job.call("_next_house")
	if h.is_empty() or h.toot:
		return
	# The first house she drives into without a toot; after that she has read it.
	_late += root.get_process_delta_time()
	if (bonks > 0 or not (job.get("_houses") as Array)[0].toot == false) and float(h.s0) - float(job.get("s")) < 11.0 and _late > 1.0:
		_late = 0.0
		tap(&"interact")


## From where you stand.
func _views() -> void:
	for v: Array in [[18.0, 0.6, 36.0], [55.0, 0.0, 30.0], [48.0, 6.0, 30.0]]:
		player.global_position = town.call("at", v[0], v[1], 0.3)
		await _look(town.call("at", v[2], 0.0, 1.0))
		await wait(2.5)
	var cam := Camera3D.new()
	cam.fov = 62.0
	root.add_child(cam)
	for v: Array in [[8.0, -4.0, 14.0, 40.0], [66.0, 2.0, 9.0, 30.0], [40.0, 14.0, 22.0, 41.0]]:
		cam.global_position = town.call("at", v[0], v[1], v[2])
		cam.look_at(town.call("at", v[3], 0.0, 0.5))
		var w := 0.0
		while w < 1.6:
			cam.current = true
			await process_frame
			w += root.get_process_delta_time()
	cam.queue_free()
	await wait(0.3)


func _look(p: Vector3) -> void:
	var d := p - player.global_position
	var rig: Node = player.get_node_or_null(^"CameraRig")
	if rig != null and rig.has_method("set_yaw"):
		rig.call("set_yaw", atan2(-d.x, -d.z))
	else:
		player.rotation.y = atan2(-d.x, -d.z)
	await process_frame


func _after() -> void:
	player.global_position = town.call("at", 48.0, 0.5, 0.4)
	await _free()
	await _look(town.call("at", 30.0))
	if arg("left"):
		await wait(4.0)
		if town.get("_row") != null:
			bad("the row is still there")
		await _views()
		return
	if not await until(func() -> bool: return bool(town.call("walking")), 40.0, "her day"):
		print("  phase=%s day=%s folk=%s free=%s mid=%s" % [town.get("phase"), town.get("day"), town.get("_folk"), ranch.call("scene_free"), ranch.call("mid_story")])
		return
	var her := town.get("_walker") as Node3D
	var bits := int((ranch.get("_economy") as Object).get("bits")) if (ranch.get("_economy") as Object).get("bits") != null else -1
	print("ROAD her day: n=%s bits=%d" % [town.call("num", "road_n", -1), bits])
	var w := 0.0
	while is_instance_valid(her) and bool(town.call("walking")) and w < 70.0:
		await wait(0.25)
		w += 0.25
		if not is_instance_valid(her):
			break
		player.global_position = her.global_position + Vector3(2.2, 0.3, 0.8)
		if w < 1.0:
			await _look(her.global_position)
		if arg("turn") and w > 5.0 and not bool(town.get("_turned")):
			print("ROAD offer='%s'" % town.call("offer", player.global_position))
			await tap(&"interact")
	print("ROAD she was %.1f s on the way, turned=%s stray=%s bits=%s" % [w, town.get("_turned"), town.call("num", "road_stray", 0), (ranch.get("_economy") as Object).get("bits")])
	if w >= 70.0:
		bad("she never got there")
	await wait(3.0)
	await _views()
