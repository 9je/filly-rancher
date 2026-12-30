extends SceneTree
const CalendarScript := preload("res://systems/story_calendar.gd")
## DERPY'S ROUND, FILMED IN THE REAL GAME (world/mail_round.gd). A bot at the keys: it walks up,
## holds on, steers for the boxes and drops, posts her letters.
##   -- --out=<abs dir> --part=hello|round|slot|last|after|none|alone|alone_last|alone_after|see|cost [--every=0.2]
##   (run with --fixed-fps 30)   MAIL <what>   MAIL_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const Paper := preload("res://world/mail_paper.gd")
const Baker := preload("res://world/stamp_baker.gd")
const Recital := preload("res://world/recital.gd")
var out := ""
var part := "hello"
var every := 0.2
var wide := 800
var n := 0
var next := 0.0
var ranch: Node3D
var player: CharacterBody3D
var rig: Node3D
var it: Node3D
var story: Object
var t0 := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--part="):
			part = a.substr(7)
		elif a.begins_with("--every="):
			every = float(a.substr(8))
		elif a.begins_with("--wide="):
			wide = int(a.substr(7))
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _now() -> float:
	return (Engine.get_process_frames() - t0) / 30.0


func _frame() -> void:
	await process_frame
	if _now() >= next:
		next = _now() + every
		await preload("res://scenes/test/shot_image.gd").drawn()
		var img := preload("res://scenes/test/shot_image.gd").of(root)
		img.resize(wide, wide * 9 / 16)
		img.save_jpg(out.path_join("%04d.jpg" % n), 0.88)
		n += 1


func _look(p: Vector3, k := 0.2) -> void:
	var d := p - player.global_position
	rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-d.x, -d.z), k)


func _to(p: Vector3, near: float, secs: float) -> void:
	var end := _now() + secs
	while _now() < end and not Cinematic.is_playing():
		var d := p - player.global_position
		d.y = 0.0
		if d.length() < near:
			break
		_look(p)
		Input.action_press(&"move_forward")
		await _frame()
	Input.action_release(&"move_forward")


func _wait(secs: float) -> void:
	var end := _now() + secs
	while _now() < end:
		await _frame()


func _until(f: Callable, secs: float) -> bool:
	var end := _now() + secs
	while _now() < end:
		if f.call():
			return true
		await _frame()
	return false


func _say(what: String) -> void:
	print("MAIL %.1f f%d %s state=%s drops=%s posted=%s done=%s" % [_now(), n, what, it.get("state"), it.get("drops"), it.call("posted"), it.call("done")])


func _bad(why: String) -> void:
	print("WHY free %s room %s (%.1f) nothing on %s mid %s game %s goal %s" % [ranch.call("scene_free"), ranch.call("room_since"), ranch.get("_room"), ranch.call("_nothing_on"), ranch.call("mid_story"), ranch.call("at_a_game"), ranch.get("_guide_goal")])
	for k in ranch.call("kept_stories"):
		if int(k.get("state")) in [2, 3]:
			print("WHY busy ", k.get_script().resource_path)
	var enc: Object = (ranch.get("hunt") as Object).get("encounters")
	for g: Variant in (enc.get("_games") as Dictionary).values():
		if g != null and is_instance_valid(g) and is_instance_valid(g.get("pony")):
			print("WHY game ", g.get("pony").get_data().id, " phase ", g.get("phase"), " at ", (g.get("pony") as Node3D).global_position, " left ", g.get_meta(&"left_t", 0.0), " took part ", g.get("took_part"))
	for st: Dictionary in (enc.get("_state") as Dictionary).values():
		var p: Variant = st.get("node")
		if p != null and is_instance_valid(p) and StringName(st["phase"]) != &"":
			print("WHY game of ", p.get_data().id, " ", st["phase"], " ", (p as Node3D).global_position, " meta ", p.get_meta_list(), " open ", CalendarScript.is_open(story, &"mail_round"), " ground ", ranch.call("_story_ground"))
	print("WHY you ", player.global_position, " passing ", (ranch.get("_passing") as Object).get("now") if ranch.get("_passing") != null else "-", " talking ", (ranch.get("people") as Object).call("is_talking"))
	_say(why)
	print(Boot.why(ranch))
	print("WHY day %s phase %s alone %s open %s laid %s" % [it.get("_day"), it.get("_phase"), it.get("_alone"), it.call("_open"), it.get("_laid")])
	print("WHY from the slot ", it.call("_w", Vector3(0, 0, 1.0)) - player.global_position)
	print("MAIL_FAIL ", why)
	quit(1)


func _end() -> void:
	_say("end")
	print("MAIL_DONE %d frames" % n)
	quit()


func _press(a: StringName) -> void:
	Input.action_press(a)
	await _wait(0.1)
	Input.action_release(a)


func _put(p: Vector2, toward: Vector3) -> void:
	player.global_position = Vector3(p.x, float(ranch.get("rnl_world").call("height_at", p.x, p.y)) + 0.4, p.y)
	var d := toward - player.global_position
	rig.call("reset_look", atan2(-d.x, -d.z))


func _run() -> void:
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	player = ranch.get("player")
	rig = (ranch.get("hunt").get("encounters") as Node).get("rig")
	story = ranch.get("_game_state").get("story")
	# (Its turn has come: systems/story_calendar.gd.)
	story.call("set_var", "cal_mail_round", 0)
	for f in ["has_scoop", "met_fennel", "cine_octavia", "cine_fluttershy", "cine_trixie", "cine_pinkiepie", "stray_met", "stray_told", "stray_down", "rec_met", "rec_done", "cab_intro", "cab_broken"]:
		story.call("set_flag", f)
	story.call("set_var", "stray_got", 7)
	story.call("set_var", "stray_day", 1)
	story.call("set_var", "cab_items", 3)
	story.call("set_var", "cab_day", 2)
	story.call("set_var", "rec_pages", 15)
	story.call("set_var", "rec_hens", 7)
	var alone := part.begins_with("alone")
	var gone := ["pinkiepie", "rainbowdash", "berrypunch", "lyra", "applejack"]
	if part == "none":
		gone = []
	if alone:
		gone.append("derpyhooves")
	story.call("set_var", ranch.get("DELIVERED_IDS_VAR"), gone)
	if part in ["round", "slot", "last", "after", "alone_last", "alone_after"]:
		story.call("set_flag", "mail_met")
	if part in ["slot", "last", "after"]:
		story.call("set_flag", "mail_flown")
		story.call("set_flag", "mail_dent")
	if part in ["last", "after", "alone_last", "alone_after"]:
		story.call("set_var", "mail_posted", 3)
	if part in ["after", "alone_after"]:
		story.call("set_flag", "mail_done")
		story.call("set_var", "mail_pin_day", 4)
		story.call("set_var", "mail_pins", 0 if alone else 4)
	ranch.get("_world").call("set_elapsed", 1200.0 * (5 if part in ["after", "alone_after"] else 4) + 330.0)
	ranch.get("_world").call("pin", 1, 0)
	it = ranch.call("mail_round")
	if part in ["hello", "round", "none", "see", "cost"]:
		_put(Vector2(-65, -22), it.call("spot_at"))
	else:
		# (Clear of the pump, which stands north of that wall.)
		_put(Vector2(-81.0, -13.0), it.call("wall_at"))
	t0 = Engine.get_process_frames()
	await call("_" + ({"none": "hello", "alone_last": "last", "alone_after": "after", "alone": "sack"}.get(part, part)))


## What the pictures on the letters cost in the running game: every frame over 45 ms, with nothing being
## taken, then while six more are, and what was being done.
func _cost() -> void:
	var laps := [["first", func() -> bool: return Baker.idle()], ["quiet", func() -> bool: return false], ["six more", func() -> bool: return Baker.idle()], ["quiet", func() -> bool: return false]]
	for i in 600:
		if Baker._shared != null:
			break
		await process_frame
	for lap: Array in laps:
		if lap[0] == "six more":
			Paper.ahead(["fluttershy", "trixie", "octavia", "rarity", "scootaloo", "twilight"].map(func(id: String) -> Array: return Recital.COLORS[id]), false)
			await process_frame
		var n_ := 0
		var sum := 0.0
		var worst := 0.0
		var from := Time.get_ticks_msec()
		var was := Time.get_ticks_usec()
		while Time.get_ticks_msec() < from + (25000 if lap[0] != "quiet" else 6000) and not (lap[1] as Callable).call():
			await process_frame
			var ms := (Time.get_ticks_usec() - was) / 1000.0
			was = Time.get_ticks_usec()
			n_ += 1
			sum += ms
			worst = maxf(worst, ms)
			if ms > 45.0:
				print("COST   %.1f ms after %s" % [ms, Baker._shared.get("cost")])
		print("COST %s: %d frames, mean %.2f, worst %.1f" % [lap[0], n_, sum / maxi(n_, 1), worst])
	FileAccess.open(out.path_join("never"), FileAccess.WRITE).store_string("done")
	print("COST_DONE")
	quit()


func _see() -> void:
	await _wait(3.0)
	for e: Array in [[Vector2(-64, -22), it.call("spot_at")], [Vector2(-30, -22), Vector3(-26, 0, -25)], [Vector2(-8, -29), Vector3(-3.5, 0, -33.2)], [Vector2(-1, -16), Vector3(-5.5, 0, -20)],
			[Vector2(-25, -20), Vector3(-21, 0, -16.2)], [Vector2(-88.8, -11), it.call("wall_at")]]:
		_put(e[0], e[1])
		await _wait(1.0)
	_end()


func _hello() -> void:
	await _wait(2.0)
	# (From near by: on the long road somepony's own game begins, and this film can not play it.)
	_put(Vector2(-38, -21), it.call("spot_at"))
	await _to(it.call("spot_at"), 1.0, 12.0)
	if not await _until(func() -> bool: return story.call("has_flag", "mail_met"), 75.0):
		return _bad("no hello")
	await _until(func() -> bool: return not Cinematic.is_playing(), 60.0)
	_say("met")
	await _round()


func _round() -> void:
	await _wait(1.5)
	await _to(it.call("spot_at"), 1.0, 12.0)
	await _wait(1.0)
	print("MAIL offer '%s'" % it.call("offer", player.global_position))
	await _press(&"interact")
	if not await _until(func() -> bool: return bool(it.get("flying")), 30.0):
		return _bad("would not fly")
	var from := _now()
	while bool(it.get("flying")) and _now() < from + 110.0:
		# For the next box: which way, and now?
		var mark := it.get("_mark") as Node3D
		var best := INF
		var way := 0.0
		for b: Dictionary in it.get("_boxes"):
			if not (b.ring as Node3D).visible:
				continue
			var d := (b.at as Vector3) - mark.global_position
			var f: Vector3 = (it.call("_along", it.get("_s")) as Array)[1]
			if d.dot(f) > -1.0 and d.length() < best:
				best = d.length()
				way = d.dot(f.cross(Vector3.UP))
		Input.action_release(&"move_left")
		Input.action_release(&"move_right")
		if best < 16.0 and absf(way) > 0.5:
			Input.action_press(&"move_right" if way > 0.0 else &"move_left")
		if best < 1.6:
			Input.action_press(&"interact")
		else:
			Input.action_release(&"interact")
		await _frame()
	for a: StringName in [&"move_left", &"move_right", &"interact"]:
		Input.action_release(a)
	_say("flew %.1f s" % (_now() - from))
	if not await _until(func() -> bool: return not Cinematic.is_playing(), 40.0):
		return _bad("still up there")
	_say("found the slot")
	await _wait(2.0)
	if part == "none":
		await _slot()
		return
	_end()


func _sack() -> void:
	if not await _until(func() -> bool: return Cinematic.is_playing(), 8.0):
		await _to(it.call("here"), 2.0, 8.0)
	await _until(func() -> bool: return not Cinematic.is_playing(), 40.0)
	await _slot()


func _slot() -> void:
	await _wait(1.5)
	await _to(it.call("_w", Vector3(-1.5, 0, 3.2)), 0.6, 8.0)
	_look(it.call("_w", Vector3(-0.5, 0, 0)), 1.0)
	while int(it.call("posted")) < 3:
		var was := int(it.call("posted"))
		if not await _until(func() -> bool: return it.call("offer", player.global_position) != "", 30.0):
			return _bad("no letter")
		await _press(&"interact")
		if not await _until(func() -> bool: return int(it.call("posted")) > was, 30.0):
			return _bad("not posted")
		_say("posted")
	if part in ["none", "alone"]:
		await _last()
		return
	await _wait(3.0)
	_end()


func _last() -> void:
	await _wait(1.0)
	await _to(it.call("_w", Vector3(-1.5, 0, 3.2)), 0.6, 8.0)
	if not await _until(func() -> bool: return it.call("offer", player.global_position) != "", 30.0):
		return _bad("no last letter")
	await _press(&"interact")
	if not await _until(func() -> bool: return Cinematic.is_playing(), 30.0):
		return _bad("no end")
	await _until(func() -> bool: return not Cinematic.is_playing(), 90.0)
	_say("over")
	await _wait(3.0)
	_end()


func _after() -> void:
	await _wait(2.0)
	await _to(it.call("_w", Vector3(-1.2, 0, 4.2)), 0.6, 8.0)
	_look(it.call("wall_at"), 1.0)
	await _wait(12.0)
	_end()
