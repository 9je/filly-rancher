extends SceneTree
## TOO MANY PINKIES (world/pinkie_day.gd) on the real ranch with the real keys, by somepony whose hooves are late and not
## quite straight.
##   -- [--frames=<abs dir> --every=0.5] [--idle (never touches a key)] [--skip=S (holds Esc S seconds into the film)]
##      [--pinkie_gone] [--sent=N (the Steward's route)] [--end=sell|go|night] [--hide] [--no_after]
##      [--resume (a save from when you had them on their strings)]
## PINKIES .. lines, then PINKIES_DONE; "BAD" is a failure.
const Boot := preload("res://scenes/test/ps_boot.gd")
const LATE := 0.22
var ranch: Node
var player: CharacterBody3D
var s: Node3D
var p: Node3D
var story: Object
var _shot := 0
var _shot_t := 0.0
var _seen: Array = []
var _held := {}
var _us := PackedInt32Array()
var _t := 0.0
var _press := -1.0
var _turn := 0.0


func _initialize() -> void:
	_run.call_deferred()


func arg(key: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a == "--" + key:
			return "1"
		if a.begins_with("--%s=" % key):
			return a.substr(key.length() + 3)
	return d


func frame() -> void:
	await process_frame
	_tally()
	_t += root.get_process_delta_time()
	var dir := arg("frames")
	if dir != "":
		_shot_t += root.get_process_delta_time()
		if _shot_t >= float(arg("every", "0.5")):
			_shot_t = 0.0
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % _shot), 0.85)
			_shot += 1

# --cost: every 5 s, what a frame takes to draw (graphics card, processor) and to run, in ms.
var _cost := {"gpu": [], "cpu": [], "run": []}
var _cost_t := 0.0


func _tally() -> void:
	preload("res://scenes/test/frame_book.gd").part = "pinkies %d mode %d%s" % [s.get("state"), p.get("mode"), " the day after" if _after else ""] if s != null else ""
	if arg("cost") == "":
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
	var line := "COST %5.0f s state %s" % [_t, s.get("state") if s != null else "-"]
	for k: String in ["gpu", "cpu", "run"]:
		var a: Array = _cost[k]
		a.sort()
		line += "  %s %.1f/%.1f/%.1f" % [k, a[a.size() / 2], a[int(a.size() * 0.95)], a[-1]]
		a.clear()
	print(line, "  draws %d tris %dk" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)) / 1000])


func wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await frame()
		t += root.get_process_delta_time()


func hold(a: StringName, on: bool) -> void:
	if bool(_held.get(a, false)) == on:
		return
	_held[a] = on
	if on:
		Input.action_press(a)
	else:
		Input.action_release(a)


func let_go() -> void:
	for a: StringName in _held:
		hold(a, false)
	_seen.clear()


func tap(a: StringName) -> void:
	Input.action_press(a)
	for i in 2:
		await frame()
	Input.action_release(a)


## `d` as the picture has it: right, up. What was so a fifth of a second ago.
func steer(d: Vector2, near := 0.5) -> void:
	_seen.append([_t, d])
	while _seen.size() > 1 and _t - float(_seen[1][0]) >= LATE:
		_seen.pop_front()
	var q: Vector2 = _seen[0][1]
	hold(&"move_right", q.x > near)
	hold(&"move_left", q.x < -near)
	hold(&"move_forward", q.y > near)
	hold(&"move_back", q.y < -near)


## Get behind the nearest of them, as seen from the tent, and run at her. A stall about to go comes first.
func play_round() -> void:
	var you: Vector2 = p.get("_p")
	var best: Variant = null
	var worth := INF
	for c in p.get("_all"):
		if c.is_ != p.HOP and c.is_ != p.PILE or c.h > 2.4:
			continue
		var d: float = c.p.distance_to(you) + (6.0 if c.p.x > you.x else 0.0)
		if d < worth:
			worth = d
			best = c
	for st in p.get("_stalls"):
		if not st.down and st.load > 24.0 and int(st.on) > 0:
			steer(Vector2(-(st.p.y - you.y), -(st.p.x - you.x)))
			return
	if best == null:
		steer(Vector2.ZERO)
		return
	var to: Vector2 = best.p
	var behind := to + (to - (p.MOUTH as Vector2)).normalized() * 2.0
	if (you - to).normalized().dot((to - (p.MOUTH as Vector2)).normalized()) < 0.4 and you.distance_to(behind) > 1.0:
		to = behind
	else:
		to += (to - you).normalized() * 1.5
	steer(Vector2(-(to.y - you.y), -(to.x - you.x)))
	if _press < 0.0 and randf() < 0.004:
		_press = 0.0
	if _press >= 0.0:
		_press += root.get_process_delta_time()
		hold(&"interact", _press < 0.12)
		if _press > 6.0:
			_press = -1.0


## To the first she sees who isn't looking, a seat at a time.
func play_watch() -> void:
	var all: Array = p.get("_all")
	var at: Variant = all[p.get("_at")]
	var want: Variant = null
	for c in all:
		if c.bad > 0.5 and (want == null or c.bad > want.bad):
			want = c
	_turn -= root.get_process_delta_time()
	if _press >= 0.0:
		_press += root.get_process_delta_time()
		hold(&"interact", _press < 0.1)
		if _press > 0.35:
			_press = -1.0
		return
	if want == null:
		steer(Vector2.ZERO)
		return
	if want == at:
		let_go()
		if _turn < -0.15:
			_press = 0.0
		return
	_turn = 0.0
	steer(Vector2(-(want.seat.x - at.seat.x), (want.row - at.row) * 1.6))


func _send(id: String) -> void:
	var l: Array = story.call("get_var", ranch.DELIVERED_IDS_VAR, [])
	l.append(id)
	story.call("set_var", ranch.DELIVERED_IDS_VAR, l)


func go_to(at: Vector2, off := Vector2.ZERO) -> void:
	player.global_position = ranch.call("_ground_point", Vector3(at.x + off.x, 0, at.y + off.y)) + Vector3(0, 0.2, 0)
	player.velocity = Vector3.ZERO


func bad(text: String) -> void:
	print("BAD ", text)


func _run() -> void:
	seed(7)
	if arg("frames") != "":
		DirAccess.make_dir_recursive_absolute(arg("frames"))
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	story = ranch.call("get_story")
	player = ranch.get("player")
	for f: String in ["has_scoop", "first_sight", "sight_done", "cab_intro", "cab_broken", "stray_met", "stray_told", "stray_down", "dash_met", "dash_raced", "dash_done",
			"permit_lake", "tour_done", "imp_seen", "rec_met", "rec_done", "lz_done", "saw_done", "beach_open", "beach_met", "beach_done", "mail_met", "mail_done", "wood_met", "wood_found",
			"burp_met", "burp_done", "apple_met", "apple_done", "caves_met", "caves_found", "cloud_met", "cloud_done", "cloud_hers", "ursa_boast", "ursa_done", "swarm_met",
			"swarm_done", "gala_met", "gala_done", "wind_met", "wind_done", "boom_met", "boom_done"]:
		story.call("set_flag", f)
	if arg("sent") != "":
		story.call("set_var", "reveal_route", "steward")
		story.call("set_var", "gray_sent", int(arg("sent")))
	story.call("set_var", "pump_day", 5)
	if arg("pinkie_gone") != "":
		_send("pinkiepie")
	if arg("resume") != "":
		story.call("set_flag", "pk_met")
		story.call("set_flag", "pk_in")
		story.call("set_flag", "pk_held")
	s = ranch.call("pinkie_day")
	p = s.get("play")
	(ranch.get("_world") as Object).call("set_elapsed", 19 * 1200.0 + 330.0)
	# Every step of standing it up, a frame each.
	var t := 0.0
	var step := 0
	while t < 40.0:
		var c0 := Time.get_ticks_usec()
		var ready: bool = p.call("ready_green")
		var ms := (Time.get_ticks_usec() - c0) / 1000.0
		if ms > 4.0:
			print("PINKIES step %d: %.1f ms, now %d things" % [step, ms, (p.get("_set") as Node).get_child_count()])
		step += 1
		if ready:
			break
		await frame()
		t += root.get_process_delta_time()
	go_to(s.SPOT, Vector2(14, 22))
	var slow := 0
	t = 0.0
	while s.get("state") == s.CLOSED and t < 40.0:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await frame()
		var had := [p.get("crowd") != null, p.get("tent") != null, (p.get("_stalls") as Array).size(), p.get("_cart") != null, p.get("_cannon") != null, p.get("_smash") != null]
		var c := Time.get_ticks_usec()
		s.call("tick", s.get("_phase"), s.get("_day"))
		var took := Time.get_ticks_usec() - c
		slow = maxi(slow, took)
		if took > 6000:
			print("PINKIES a turn of %.1f ms from %s (crowd %s tent %s stalls %d cart %s smash %s)" % [took / 1000.0, had, p.get("crowd") != null, p.get("tent") != null, (p.get("_stalls") as Array).size(), p.get("_cart") != null, p.get("_smash") != null])
		t += root.get_process_delta_time()
	print("PINKIES laid after %.1f s, the longest turn %.1f ms" % [t, slow / 1000.0])
	if s.get("state") == s.CLOSED:
		bad("not there: day %s phase %s" % [s.get("_day"), s.get("_phase")])
		quit(1)
		return
	await wait(3.0)
	var bits := int((ranch.get("_economy") as Object).get("bits")) if (ranch.get("_economy") as Object).get("bits") != null else 0
	go_to(s.SPOT, Vector2(8, 2))
	t = 0.0
	while not Cinematic.is_playing() and t < 25.0 and arg("resume") == "":
		await frame()
		t += root.get_process_delta_time()
	if arg("resume") != "":
		print("PINKIES resumed: state %s, her %s, balloons %d" % [s.get("state"), s.get("her") != null, (s.get("_bunch") as Array).size()])
	elif not Cinematic.is_playing():
		bad("no film: far %.1f open %s day %s phase %s state %s shown %s cast %s free %s" % [s.call("_flat", s.SPOT), s.call("_open"), s.get("_day"), s.get("_phase"), s.get("state"), p.get("shown"), s.call("_cast_ready"), s.call("_free")])
		quit(1)
		return
	await film()
	t = 0.0
	while s.get("state") == s.BUSY and t < 5.0:
		await frame()
		t += root.get_process_delta_time()
	print("PINKIES out: state %s, you at %s, visuals %s, visible %s" % [s.get("state"), player.global_position, (player.get_node(^"Visuals") as Node3D).position, player.visible])
	if s.get("state") != s.HOLDING or not bool(story.call("has_flag", "pk_held")) or not player.visible:
		bad("you do not have them")
	await wait(2.0)
	Input.action_press(&"move_forward")
	var from := player.global_position
	await wait(1.6)
	Input.action_release(&"move_forward")
	if from.distance_to(player.global_position) < 1.0:
		bad("your legs are not your own again")
	await wait(1.0)
	if arg("hide") != "":
		go_to(s.PEEK, Vector2(1.6, 1.4))
		await wait(1.5)
		print("PINKIES at the hem: '%s'" % s.call("offer", player.global_position))
		await tap(&"interact")
		await wait(0.5)
		if not bool(story.call("has_flag", "pk_hid")):
			bad("she is not hidden")
	var end := arg("end", "sell")
	if end == "night":
		(ranch.get("_world") as Object).call("set_elapsed", 19 * 1200.0 + 1100.0)
		await wait(3.0)
	else:
		go_to(s.RAIL if end == "sell" else s.LET_GO, Vector2(0.4, -1.8) if end == "sell" else Vector2(0.4, 0.3))
		await wait(1.5)
		print("PINKIES offered '%s'" % s.call("offer", player.global_position))
		await tap(&"interact")
		await wait(0.5)
		t = 0.0
		while Cinematic.is_playing() and t < 40.0:
			await frame()
			t += root.get_process_delta_time()
	await wait(1.0)
	print("PINKIES ended: done %s sold %s hid %s state %s gray %s bits +%d" % [story.call("has_flag", "pk_done"), story.call("has_flag", "pk_sold"), story.call("has_flag", "pk_hid"), s.get("state"),
		story.call("get_var", "gray_sent", 0), (int((ranch.get("_economy") as Object).get("bits")) if (ranch.get("_economy") as Object).get("bits") != null else 0) - bits])
	if not bool(story.call("has_flag", "pk_done")) or s.get("state") != s.CLOSED:
		bad("not over")
	if p.get("_set") != null or p.is_processing():
		bad("something is left running")
	if arg("no_after") == "":
		await after()
	print("PINKIES_DONE")
	quit(0)


func film() -> void:
	var cin := Cinematic.shared(self)
	var began := _t
	var idle := arg("idle") != ""
	var last := -1
	var part := _t
	while Cinematic.is_playing() and _t - began < 300.0:
		await frame()
		if arg("skip") != "" and _t - began > float(arg("skip")):
			cin.skip()
			while Cinematic.is_playing():
				await frame()
			let_go()
			print("PINKIES skipped at %s s" % arg("skip"))
			return
		var mode: int = p.get("mode") if p.is_processing() else 0
		if mode != last:
			let_go()
			_press = -1.0
			print("PINKIES %s %.1f s (in %d, standing %d, bonks %d, best %d, picked %d, burst %d, wrong %d)" % [["film", "round", "watch"][maxi(last, 0)], _t - part, p.MANY - int(p.get("left")),
				p.get("standing"), p.get("bonks"), p.get("best"), p.get("picked"), p.get("burst"), p.get("wrong")])
			part = _t
			last = mode
		if mode != 0:
			_us.append(p.get("us"))
		if idle:
			continue
		if mode == 1:
			play_round()
		elif mode == 2:
			play_watch()
	let_go()
	if Cinematic.is_playing():
		bad("the film does not end")
	_us.sort()
	if not _us.is_empty():
		print("PINKIES a frame of play: median %d us, 99th %d us, worst %d us" % [_us[_us.size() / 2], _us[_us.size() * 99 / 100], _us[-1]])


var _after := false


func after() -> void:
	_after = true
	(ranch.get("_world") as Object).call("set_elapsed", 20 * 1200.0 + 330.0)
	go_to(s.WINDOW, Vector2(-1, 9))
	s.call("_stand_player", player.global_position, s.call("_g", s.WINDOW))
	var t := 0.0
	while s.get("state") != s.HOME and t < 20.0:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await frame()
		t += root.get_process_delta_time()
	print("PINKIES next day: state %s after %.1f s" % [s.get("state"), t])
	if s.get("state") != s.HOME:
		bad("nothing came of it")
	await wait(5.0)
	go_to(s.WALL, Vector2(8, 1))
	t = 0.0
	while not Cinematic.is_playing() and t < 6.0:
		await frame()
		t += root.get_process_delta_time()
	if not Cinematic.is_playing():
		bad("the wall is not seen: " + str((load("res://scenes/test/ps_boot.gd") as GDScript).call("why", ranch)))
	while Cinematic.is_playing():
		await frame()
	go_to(s.WALL, Vector2(4, 0.5))
	await wait(4.0)
	var us := 0
	for i in 30:
		var c := Time.get_ticks_usec()
		s.call("_live", 0.033)
		us = maxi(us, Time.get_ticks_usec() - c)
		await frame()
	print("PINKIES what came of it costs %d us a frame at worst; seen %s" % [us, story.call("has_flag", "pk_seen")])
	go_to(Vector2(80, 60))
	await wait(2.0)
	if s.get("state") != s.CLOSED or s.get("_root") != null:
		bad("what came of it stays up when you are far")
