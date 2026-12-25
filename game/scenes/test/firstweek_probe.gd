extends "res://scenes/test/pinkies_probe.gd"
## THE TWO BIG ONES OF THE FIRST WEEK on the real ranch with the real keys, by somepony whose hooves are late: the doll
## everypony wants (world/want_it.gd) and the see-saw (world/see_saw.gd).
##   -- --which=want|saw [--frames=<abs dir> --every=0.5] [--idle] [--skip=S] [--sent=id,id] [--evening] [--pace=1]
## FIRSTWEEK .. lines, then FIRSTWEEK_DONE; "BAD" is a failure.

var saw := false
var _flip := 0.0


func _run() -> void:
	seed(7)
	saw = arg("which", "want") == "saw"
	if arg("frames") != "":
		DirAccess.make_dir_recursive_absolute(arg("frames"))
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	story = ranch.call("get_story")
	player = ranch.get("player")
	for f: String in ["has_scoop", "first_sight", "sight_done", "cab_intro", "cab_broken", "stray_met", "stray_told", "stray_down", "tour_done", "imp_seen"]:
		story.call("set_flag", f)
	if saw:
		for f: String in ["lz_met", "lz_done", "rec_met", "rec_done", "beach_open", "beach_met", "beach_done"]:
			story.call("set_flag", f)
	story.call("set_var", "pump_day", 2)
	for id: String in arg("sent").split(",", false):
		_send(id)
	s = ranch.call("see_saw" if saw else "want_it")
	p = s if saw else s.get("play")
	var day := 6 if saw else 3
	(ranch.get("_world") as Object).call("set_elapsed", day * 1200.0 + 330.0)
	var spot: Vector2 = s.MID if saw else s.SPOT
	go_to(spot, Vector2(18, 24) if saw else Vector2(6, 34))
	var slow := 0
	var t := 0.0
	while t < 45.0:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await frame()
		var c := Time.get_ticks_usec()
		s.call("tick", s.get("_phase"), s.get("_day"))
		var took := Time.get_ticks_usec() - c
		slow = maxi(slow, took)
		if took > 6000:
			print("FIRSTWEEK a turn of %.1f ms at %.1f s" % [took / 1000.0, t])
		t += root.get_process_delta_time()
		if s.get("state") == s.WAIT and (s.get("dash") != null if saw else (s.get("_kids") as Array).size() >= (p.get("small") as Array).size() and p.get("doll") != null):
			break
	print("FIRSTWEEK laid after %.1f s, the longest turn %.1f ms, state %s, day %s, calendar %s" % [t, slow / 1000.0, s.get("state"), s.get("_day"), story.call("get_var", "cal_see_saw" if saw else "cal_want_it", -1)])
	if bool(s.call("sent_off")):
		if s.get("state") != s.CLOSED:
			bad("it came, and she was sent")
		print("FIRSTWEEK not today")
		print("FIRSTWEEK_DONE")
		quit(0)
		return
	if s.get("state") != s.WAIT:
		bad("not there: phase %s open %s" % [s.get("_phase"), s.call("_open")])
		quit(1)
		return
	await wait(3.0)
	go_to(spot, Vector2(5, 9) if saw else Vector2(3, 9))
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
	print("FIRSTWEEK out: state %s, done %s, you at %s, visuals %s, visible %s" % [s.get("state"), s.call("done"), player.global_position, (player.get_node(^"Visuals") as Node3D).position, player.visible])
	if not bool(s.call("done")) or not player.visible:
		bad("not over")
	Input.action_press(&"move_forward")
	var from := player.global_position
	await wait(1.6)
	Input.action_release(&"move_forward")
	if from.distance_to(player.global_position) < 1.0:
		bad("your legs are not your own again")
	if p.is_processing():
		bad("something is left running")
	if saw:
		var sun := ranch.get_node(^"Buildings/Depot/AcresSun")
		if sun.get_node_or_null(^"Plaster") == null:
			bad("no plaster")
	elif int(story.call("get_var", "odd_gnome_day", -1)) != 4:
		bad("the doll stays where she is: %s" % story.call("get_var", "odd_gnome_day", -1))
	if arg("evening") != "":
		await evening()
	print("FIRSTWEEK_DONE")
	quit(0)


func big_film() -> void:
	var cin := Cinematic.shared(self)
	var began := _t
	var idle := arg("idle") != ""
	var part := -1.0
	var said := ""
	while Cinematic.is_playing() and _t - began < 300.0:
		await frame()
		if arg("skip") != "" and _t - began > float(arg("skip")):
			Input.action_press(&"ui_cancel")
			cin.skip()
			await frame()
			Input.action_release(&"ui_cancel")
			break
		var words: String = (cin.get("_caption") as Label).text if cin.get("_caption") is Label else ""
		if words != said:
			said = words
			print("FIRSTWEEK %5.1f  %s" % [_t - began, words])
		var playing: bool = p.get("mode") != 0
		if playing:
			if part < 0.0:
				part = _t
				_us.clear()
				print("FIRSTWEEK %5.1f  you play" % [_t - began])
			_us.append(int(p.get("us")))
			if not idle:
				if saw:
					play_saw()
				else:
					play_want()
		elif part >= 0.0:
			let_go()
			_us.sort()
			print("FIRSTWEEK played %.1f s, a turn %.2f ms, the longest %.2f" % [_t - part, _us[_us.size() / 2] / 1000.0, _us[-1] / 1000.0])
			if saw:
				print("FIRSTWEEK hits %s misses %s tries %s" % [p.get("hits"), p.get("misses"), p.get("tries")])
			else:
				print("FIRSTWEEK held %s rolled %s misses %s showed %s spells %s r %.1f" % [p.get("held"), p.get("rolled"), p.get("misses"), p.get("showed"), p.get("spells"), p.get("r")])
			part = -1.0
	let_go()
	print("FIRSTWEEK the film took %.1f s" % (_t - began))
	var late := 0.0
	while Cinematic.is_playing() and late < 3.0:
		await frame()
		late += root.get_process_delta_time()
	if Cinematic.is_playing():
		bad("it does not end")


## Away from it, round and round; when there is a ring, so that the ring is between you and it.
func play_want() -> void:
	var you: Vector2 = p.get("_p")
	var ball: Vector2 = p.get("b")
	var to: Vector2
	if float(p.get("_ring_t")) >= 0.0:
		var ring: Vector2 = p.get("_ring_p")
		to = ring + (ring - ball).normalized() * 3.4
	else:
		var a := (you - (p.MID as Vector2)).angle() + 0.7
		to = (p.MID as Vector2) + Vector2(cos(a) * 7.5, sin(a) * 8.5)
	var d := to - you
	steer(Vector2(d.x, -d.y) if d.length() > 0.7 else Vector2.ZERO)
	_flip += root.get_process_delta_time()
	hold(&"interact", fposmod(_flip, 6.0) < 0.12)
	hold(&"jump", fposmod(_flip, 3.7) < 0.12)


func play_saw() -> void:
	if int(p.get("mode")) not in [p.AIM, p.DOWN]:
		steer(Vector2.ZERO)
		return
	# (Right is to the tower. She looks at the mark, not at the number.)
	var d: float = float(p.get("saw")) - p.ARM - (((p.get("_mark") as Node3D).global_position - p.call("on", 0.0)) as Vector3).dot(Vector3(p.LANE.x, 0, p.LANE.y))
	steer(Vector2(signf(d) if absf(d) > 0.3 else 0.0, 0))


func evening() -> void:
	(ranch.get("_world") as Object).call("set_elapsed", 4 * 1200.0 + float(arg("at", "690")))
	go_to(s.ROWS, Vector2(6, 24))
	var t := 0.0
	while s.get("state") != s.DUSK and t < 25.0:
		await frame()
		t += root.get_process_delta_time()
	print("FIRSTWEEK evening: state %s phase %s after %.1f" % [s.get("state"), s.get("_phase"), t])
	if s.get("state") != s.DUSK:
		bad("nopony stands there")
		return
	look_to(s.EVENING[1])
	await wait(3.0)
	go_to(s.ROWS, Vector2(8.5, 5))
	look_to(s.EVENING[1])
	await wait(2.0)
	go_to(s.ROWS, Vector2(3.5, 3))
	look_to(s.EVENING[1])
	t = 0.0
	while s.get("state") == s.DUSK and t < 15.0:
		await frame()
		t += root.get_process_delta_time()
	print("FIRSTWEEK they went after %.1f" % t)
	if s.get("state") != s.CLOSED:
		bad("they stay")


## The camera behind you looks there.
func look_to(at: Vector2) -> void:
	var d := at - Vector2(player.global_position.x, player.global_position.z)
	(player.get_node(^"CameraPivot/CameraRig") as Node).call("reset_look", atan2(-d.x, -d.y))
