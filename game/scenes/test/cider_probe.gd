extends SceneTree
## THE CIDER RACE (world/cider_race.gd) on the real ranch with the real keys, by somepony whose hooves are late.
##   -- [--frames=<abs dir> --every=0.25] [--gone=applejack,applebloom] [--bad (tops it up)] [--idle (stands there)]
##      [--wild=S (straight to the finale at S seconds)] [--skip=S (holds Esc from S seconds in, whenever there is a scene)] [--stop=pull|wild (quits there)] [--morning]
## CIDER .. lines, then CIDER_DONE; "BAD" is a failure.
const Boot := preload("res://scenes/test/ps_boot.gd")
const LATE := 0.20
var ranch: Node
var player: CharacterBody3D
var s: Node3D
var story: Object
var _shot := 0
var _shot_t := 0.0
var _seen: Array = []
var _held := {}
var _t := 0.0
var _us := PackedInt32Array()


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
	var t0 := Time.get_ticks_usec()
	await process_frame
	_us.append(Time.get_ticks_usec() - t0)
	_t += root.get_process_delta_time()
	_tally()
	var dir := arg("frames")
	if dir != "":
		_shot_t += root.get_process_delta_time()
		if _shot_t >= float(arg("every", "0.25")):
			_shot_t = 0.0
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % _shot), 0.85)
			_shot += 1


# --cost: every 5 s, what a frame takes to draw (graphics card, processor) and to run, in ms.
var _cost := {"gpu": [], "cpu": [], "run": []}
var _cost_t := 0.0


func _tally() -> void:
	preload("res://scenes/test/frame_book.gd").part = "cider %d" % s.get("state") if s != null else ""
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


func hold(a: StringName, on: bool) -> void:
	if bool(_held.get(a, false)) == on:
		return
	_held[a] = on
	if on:
		Input.action_press(a)
	else:
		Input.action_release(a)


func tap(a: StringName) -> void:
	Input.action_press(a)
	for i in 2:
		await frame()
	Input.action_release(a)


## The stick, as a thumb does it: where it was a fifth of a second ago, by the way the picture looks.
func toward(to: Vector3, near := 0.5) -> float:
	_seen.append([_t, to - player.global_position])
	while _seen.size() > 1 and _t - float(_seen[1][0]) >= LATE:
		_seen.pop_front()
	var d: Vector3 = _seen[0][1]
	d.y = 0
	var cam := root.get_viewport().get_camera_3d()
	var f := (-cam.global_basis.z * Vector3(1, 0, 1)).normalized()
	var r := f.cross(Vector3.UP)
	var far := d.length()
	var u := d.normalized() if far > near else Vector3.ZERO
	hold(&"move_forward", u.dot(f) > 0.38)
	hold(&"move_back", u.dot(f) < -0.38)
	hold(&"move_right", u.dot(r) > 0.38)
	hold(&"move_left", u.dot(r) < -0.38)
	return far


func let_go() -> void:
	for a: StringName in _held:
		hold(a, false)
	_seen.clear()


func _run() -> void:
	if arg("frames") != "":
		DirAccess.make_dir_recursive_absolute(arg("frames"))
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	story = ranch.call("get_story")
	player = ranch.get("player")
	for d: Dictionary in load("res://systems/story_calendar.gd").ORDER:
		if d.id != &"cider_race":
			for f: String in d.begun:
				story.call("set_flag", f)
			story.call("set_flag", d.done)
	for f: String in ["has_scoop", "first_sight", "sight_done", "stray_told", "dash_raced", "permit_lake", "tour_done", "imp_seen", "cloud_hers"]:
		story.call("set_flag", f)
	story.call("set_var", "pump_day", 5)
	s = ranch.call("cider_race")
	for id in arg("gone").split(",", false):
		var l: Array = story.call("get_var", ranch.DELIVERED_IDS_VAR, [])
		l.append(id)
		story.call("set_var", ranch.DELIVERED_IDS_VAR, l)
		print("CIDER gone %s: %s" % [id, s.call("_is_sent", StringName(id))])
	if arg("morning") != "":
		story.call("set_flag", "cider_met")
		story.call("set_flag", "cider_done")
		story.call("set_flag", "cider_bad")
	(ranch.get("_world") as Object).call("set_elapsed", 20 * 1200.0 + 300.0)
	for i in 60:
		await process_frame
	player.global_position = s.call("at", Vector2(-4.0, -14.0), 0.3)
	player.velocity = Vector3.ZERO
	var t := 0.0
	while s.get("state") == s.CLOSED and t < 25.0:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await frame()
		t += root.get_process_delta_time()
	print("CIDER stands after %.1f s, state %s, partner %s" % [t, s.get("state"), s.call("partner")])
	if s.get("state") == s.CLOSED:
		print("BAD it is not there: day %s phase %s" % [s.get("_day"), s.get("_phase")])
		quit(1)
		return
	if arg("morning") != "":
		await _look(6.0)
		print("CIDER_DONE")
		quit()
		return
	_us.clear()
	var said := -1
	var pressed := 0.0
	var began := _t
	var since := 0.0
	while _t - began < float(arg("secs", "330")) and s.get("state") != s.HOME:
		await frame()
		var st: int = s.get("state")
		if st != said:
			_us.sort()
			print("CIDER %5.1f s  state %d  barrels %d theirs %d gulps %d swallowed %d bucks %d  worst frames %s us" % [_t - began, st, s.get("barrels"), s.get("_their_casks"), s.get("gulps"), s.get("eaten_you"), s.get("bucks"), _us.slice(-3)])
			_us.clear()
			said = st
			if arg("stop") == "pull" and st == s.WILD or arg("stop") == "race" and st == s.PULL:
				break
		if Cinematic.is_playing():
			let_go()
			if arg("skip") != "" and _t - began > float(arg("skip")):
				Cinematic.shared(self).skip()
			continue
		if arg("idle") != "" and st != s.CHOOSE and st != s.WAIT:
			if st == s.WILD and _t - began > 200.0:
				print("CIDER idle: swallowed %d and still going, as it should" % s.get("eaten_you"))
				break
			let_go()
			continue
		pressed -= root.get_process_delta_time()
		since += root.get_process_delta_time()
		var said_e: String = s.call("offer", player.global_position)
		match st:
			s.WAIT:
				toward(s.call("here"), 1.0)
			s.RACE, s.PULL:
				if arg("wild") != "" and _t - began > float(arg("wild")) and st == s.RACE:
					s.call("_loose_it")
					continue
				_race(said_e)
				if said_e != "" and pressed <= 0.0 and since > LATE and int(s.get("have")) < 9:
					pressed = 0.7
					let_go()
					await tap(&"interact")
			s.WILD:
				_wild()
				if arg("tell") != "" and int(_t * 60.0) % 90 == 0:
					print("CIDER wild %.0f: you %s it %s nose %s breath %.1f wait %.1f down %.1f carry %s ammo %d floor %s offer '%s'" % [_t, s.call("field_of", player.global_position), s.get("_at"), s.call("nose"), s.get("_breath"), s.get("_wait"), s.get("_down"), s.get("carrying") != null, (s.get("_ammo") as Array).size(), player.is_on_floor(), said_e])
				if said_e != "" and pressed <= 0.0:
					pressed = 0.5
					await tap(&"interact")
			s.CHOOSE:
				var to: Vector3 = s.call("_spoil_at") if arg("bad") != "" else s.call("_sell_at")
				if arg("tell") != "" and int(_t * 60.0) % 300 == 0:
					print("CIDER choose: you %s of %s, it %s, floor %s offer '%s' held %s hits %s" % [s.call("field_of", player.global_position), s.call("field_of", to), s.get("_at"), player.is_on_floor(), said_e, _held, range(player.get_slide_collision_count()).map(func(i: int) -> String: return str((player.get_slide_collision(i).get_collider() as Node).get_path()).right(60))])
				if toward(to, 0.8) < 1.3 and said_e != "" and pressed <= 0.0:
					pressed = 1.0
					print("CIDER offered '%s'" % said_e)
					await tap(&"interact")
		if player.global_position.y < float(ranch.get("rnl_world").call("height_at", player.global_position.x, player.global_position.z)) - 1.5:
			print("BAD under the ground at %s" % player.global_position)
			break
	let_go()
	if s.get("state") == s.CHOOSE:
		# Held, or only a bot that walks straight at it?
		print("CIDER ", (load("res://scenes/test/ps_boot.gd") as GDScript).call("why", ranch), " sell ", s.call("_sell_at"))
		for a: StringName in [&"move_left", &"move_right", &"move_back"]:
			var p0 := player.global_position
			Input.action_press(a)
			for i in 90:
				await physics_frame
			Input.action_release(a)
			print("CIDER   %s: %.1f m" % [a, p0.distance_to(player.global_position)])
	print("CIDER ends at %.1f s, state %s, done %s bad %s, carried %s, visuals %s" % [_t - began, s.get("state"), story.call("has_flag", "cider_done"), story.call("has_flag", "cider_bad"), player.get("carried"), player.get_node("Visuals").visible])
	if arg("stop") == "" and arg("idle") == "" and not story.call("has_flag", "cider_done"):
		print("BAD it never ended")
	await _look(2.0)
	print("CIDER_DONE")
	quit()


func _look(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await frame()
		t += root.get_process_delta_time()


## Apples near, then the press when the basket is heavy, then the next tree.
func _race(said: String) -> void:
	var have: int = s.get("have")
	var best := Vector3.INF
	var near := 5.0
	for a: Dictionary in s.get("loose"):
		var d: float = s.call("_flat", a.p, player.global_position)
		if not a.bad and a.s != 2 and a.t > 0.3 and d < near:
			near = d
			best = a.p
	if have >= 9 or have > 0 and best == Vector3.INF and s.call("_nearest_full") < 0:
		toward(s.get("_press").global_position, 2.4)
	elif best != Vector3.INF:
		toward(best, 0.2)
	else:
		var i: int = s.call("_nearest_full")
		if i >= 0:
			toward(s.get("trees")[i].at, 1.6)
		elif have > 0:
			toward(s.get("_press").global_position, 2.4)
		else:
			let_go()


## A barrel, then round to the front of it, and not too near.
func _wild() -> void:
	var m: Vector3 = s.get("_machine").global_position
	var you := player.global_position
	if s.get("carrying") == null:
		var best := Vector3.INF
		var near := INF
		for n: Node3D in s.get("_ammo"):
			var d: float = s.call("_flat", n.global_position, you)
			if d < near and not n.has_meta(&"rolls"):
				near = d
				best = n.global_position
		if best != Vector3.INF:
			toward(best, 0.8)
			return
	var away := (you - m) * Vector3(1, 0, 1)
	if away.length() < 6.5:
		var side := away.normalized().cross(Vector3.UP)
		var mid: Vector3 = s.call("at", Vector2.ZERO)
		if side.dot(mid - you) < 0.0:
			side = -side
		toward(you + away.normalized() * 2.0 + side * 3.0, 0.2)
	else:
		let_go()
