extends "res://scenes/test/duel_probe.gd"
## DRAGONSHY (world/dragonshy.gd) on the real ranch with the real keys, by somepony whose hooves are late.
##   -- [--frames=<abs dir> --every=0.5] [--idle] [--skip=S] [--sent=id,id] [--from=S (goes over all before that shot at once)] [--after]
## DRAGON .. lines, then DRAGON_DONE; "BAD" is a failure.

const NAMES := ["", "way", "snore", "ledge", "climb", "stare"]


func _run() -> void:
	seed(7)
	if arg("frames") != "":
		DirAccess.make_dir_recursive_absolute(arg("frames"))
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	story = ranch.call("get_story")
	player = ranch.get("player")
	for row: Dictionary in (load("res://systems/story_calendar.gd") as Script).get("ORDER"):
		if row.id != &"dragonshy":
			for f: String in row.begun:
				story.call("set_flag", f)
			story.call("set_flag", row.done)
	for f: String in ["has_scoop", "first_sight", "sight_done", "cab_intro", "cab_broken", "stray_down", "tour_done", "imp_seen", "ursa_seen"]:
		story.call("set_flag", f)
	story.call("set_var", "pump_day", 2)
	for id: String in arg("sent").split(",", false):
		_send(id)
	s = ranch.call("dragonshy")
	p = s.get("dp")
	(ranch.get("_world") as Object).call("set_elapsed", 16 * 1200.0 + 330.0)
	var spot: Vector2 = s.STANDS
	go_to(spot, Vector2(3, 30))
	var t := 0.0
	var slow := 0
	while t < 60.0:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await frame()
		var c := Time.get_ticks_usec()
		s.call("tick", s.get("_phase"), s.get("_day"))
		var one := Time.get_ticks_usec() - c
		if one > slow:
			slow = one
			print("DRAGON a turn of %.1f ms at %.1f s: build %s made %s who %d" % [one / 1000.0, t, s.get("_build"), p.get("_made"), (s.get("_who") as Dictionary).size()])
		t += root.get_process_delta_time()
		if s.get("state") == s.WAIT and int(s.get("_build")) >= 3 or t > 8.0 and bool(s.call("sent_off")):
			break
	print("DRAGON laid after %.1f s, state %s, smoky %s" % [t, s.get("state"), s.call("smoky")])
	if bool(s.call("sent_off")):
		if s.get("state") != s.CLOSED:
			bad("it came, and nopony is left")
		await wait(3.0)
		print("DRAGON_DONE")
		quit(0)
		return
	if s.get("state") != s.WAIT or int(s.get("_build")) < 3:
		bad("not there: phase %s day %s made %s" % [s.get("_phase"), s.get("_day"), p.get("_made")])
		quit(1)
		return
	await wait(2.0)
	var sky: Object = ranch.get("sky_rig")
	print("DRAGON light: sun %.2f fill %.2f, he works %s, lid %s" % [sky.get("_sun").light_energy, sky.get("_environment").ambient_light_energy, s.is_processing(), s.get("_lid")])
	if arg("only") != "":
		s.call("_dim", 0.0)
		print("DRAGON light without: sun %.2f fill %.2f" % [sky.get("_sun").light_energy, sky.get("_environment").ambient_light_energy])
		quit(0)
		return
	if arg("stills") != "":
		await stills()
		quit(0)
		return
	go_to(spot, Vector2(3, 8))
	t = 0.0
	while not Cinematic.is_playing() and t < 25.0:
		await frame()
		t += root.get_process_delta_time()
	if not Cinematic.is_playing():
		bad("no film: free %s" % s.call("_free"))
		quit(1)
		return
	await big_film()
	t = 0.0
	while s.get("state") == s.BUSY and t < 5.0:
		await frame()
		t += root.get_process_delta_time()
	await wait(1.5)
	print("DRAGON out: state %s, done %s, you at %s" % [s.get("state"), s.call("done"), player.global_position])
	if not bool(s.call("done")) or not player.visible or player.global_position.length() > 200.0:
		bad("not over")
	if p.is_processing():
		bad("something is left running")
	if arg("after") != "":
		go_to(s.SCALE, Vector2(3.5, 6.5))
		look_to(s.SCALE)
		await wait(4.0)
		if not is_instance_valid(s.get("_mark")):
			bad("no scale")
		var top: Vector3 = s.call("roof")
		look_to(Vector2(top.x, top.z))
		await wait(3.0)
	print("DRAGON_DONE")
	quit(0)


## The edge, his sleep, his breath and the end; nothing between.
func stills() -> void:
	s.set("state", s.BUSY)
	s.set_process(true)
	var shots: Array = [p.shot_of(p.start_way, 48.0), p.shot_of(p.start_snore, 56.0), p.shot_of(p.start_fight, 66.0)]
	shots.append_array(s.call("_he_goes"))
	s.call("_film", shots)
	await frame()
	var before := -1
	var since := 0.0
	var t := 0.0
	print("DRAGON the line stands at %s" % s.call("roof"))
	while Cinematic.is_playing() and t < 90.0:
		await frame()
		t += root.get_process_delta_time()
		since += root.get_process_delta_time()
		var now: int = p.get("part") if not bool(p.get("over")) else 0
		if now != before:
			before = now
			since = 0.0
			print("DRAGON %5.1f  part %s" % [t, NAMES[now]])
		match now:
			1:
				if int(p.get("stage")) == 0:
					_to(Vector2(30, 0.2))
				else:
					let_go()
				if int(p.get("stage")) == 2:
					p.call("_over")
			2, 3:
				let_go()
				if since > (7.0 if now == 2 else 11.0):
					p.call("_over")
	print("DRAGON_DONE")


func big_film() -> void:
	var cin := Cinematic.shared(self)
	var began := _t
	var said := ""
	var which := 0
	var from := 0.0
	while Cinematic.is_playing() and _t - began < 420.0:
		await frame()
		if arg("skip") != "" and _t - began > float(arg("skip")):
			cin.skip()
			await frame()
			break
		var words: String = (cin.get("_caption") as Label).text if cin.get("_caption") is Label else ""
		if words != said:
			said = words
			print("DRAGON %5.1f  %s" % [_t - began, words])
		var now: int = p.get("part") if not bool(p.get("over")) else 0
		if now != which:
			let_go()
			if which != 0:
				_us.sort()
				print("DRAGON %5.1f  %s took %.1f s, a turn %.2f ms, the longest %.2f; leaves %s knocks %s saved %s blown %s slips %s" % [_t - began, NAMES[which], _t - from, _us[_us.size() / 2] / 1000.0, _us[-1] / 1000.0,
					p.get("leaves"), p.get("knocks"), p.get("saved"), p.get("blown"), p.get("slips")])
			which = now
			from = _t
			_us.clear()
			if now != 0:
				print("DRAGON %5.1f  you play %s" % [_t - began, NAMES[now]])
		if now != 0:
			_us.append(int(p.get("us")))
			if arg("idle") == "":
				call("_play_" + NAMES[now])
	let_go()
	print("DRAGON the film took %.1f s" % (_t - began))
	if Cinematic.is_playing():
		await wait(3.0)
		if Cinematic.is_playing():
			bad("it does not end")


func _play_way() -> void:
	var you: Vector2 = p.get("_p")
	match int(p.get("stage")):
		0:
			_to(Vector2(30, 0.2))
		2:
			hold(&"jump", float(p.get("_beat_t")) > 1.08 and float(p.get("_beat_t")) < 1.2)
		4:
			hold(&"jump", false)
			_to(p.get("_leaf_at") if (p.get("_leaf") as Node3D).visible else you, 0.5)
		5:
			var z := you.y
			for k: Dictionary in p.get("_rocks"):
				if k.t > 0.3 and k.t < 1.3 and absf((k.at as Vector2).y - z) < 1.5 and (k.at as Vector2).x > you.x - 1.0:
					z = (k.at as Vector2).y + (1.9 if (k.at as Vector2).y < -0.1 else -1.9)
			_to(Vector2(you.x + 6.0, z), 0.4)
		_:
			let_go()


func _play_snore() -> void:
	var you: Vector2 = p.get("_p")
	var t: float = fmod(p.get("_t"), p.DRAW + p.LETS)
	var best := Vector2(p.MID_X, -38)
	for c: Vector2 in p.COVERS:
		var at := Vector2(p.MID_X, 0) + c + Vector2(0, 2.4)
		if at.y < you.y + 1.0:
			best = at
			break
	_to(best if t > 0.9 else Vector2(best.x + (2.6 if t < 0.9 else 0.0), best.y - 3.0), 0.5)


func _play_ledge() -> void:
	var goes: Array = p.get("_goes")
	var i: int = p.get("stage")
	if i >= goes.size():
		let_go()
		return
	var go: Dictionary = goes[i]
	var you: Vector2 = p.get("_p")
	if is_instance_valid(go.who) and not go.safe and float(p.get("_s_t")) > 0.2 and float(p.get("_s_t")) < 1.7:
		_to(go.at, 0.5)
	elif you.distance_to(go.at) < 4.0:
		_to(you + (you - (go.at as Vector2) + Vector2(0.1, 0.1)).normalized() * 4.0)
	else:
		let_go()


func _play_climb() -> void:
	steer(Vector2(0, 1), 0.1)
	var d: float = float(p.get("_wave")) - float(p.get("_u"))
	hold(&"jump", d > 0.2 and d < 2.4)


func _play_stare() -> void:
	hold(&"interact", true)
