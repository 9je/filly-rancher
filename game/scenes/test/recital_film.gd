extends SceneTree
## OCTAVIA'S CANCELED RECITAL, FILMED IN THE REAL GAME (world/recital.gd). A bot at the keys: it
## runs down her pages, shoos the chickens, sits.
##   -- --out=<abs dir> --part=see|hello|pages|hens|show|few|none|after|alone|alone_after [--every=0.2]
##   (run with --fixed-fps 30)   RECITAL <what>   RECITAL_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
var out := ""
var part := "hello"
var every := 0.2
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
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _now() -> float:
	return (Engine.get_process_frames() - t0) / 30.0


## A frame of play, filmed when it is due.
func _frame() -> void:
	await process_frame
	if _now() >= next:
		next = _now() + every
		await preload("res://scenes/test/shot_image.gd").drawn()
		var img := preload("res://scenes/test/shot_image.gd").of(root)
		img.resize(800, 450)
		img.save_jpg(out.path_join("%04d.jpg" % n), 0.88)
		n += 1


func _look(p: Vector3, k := 0.2) -> void:
	var d := p - player.global_position
	rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-d.x, -d.z), k)


func _to(p: Vector3, near: float, secs: float, soft := false, until := Callable()) -> bool:
	var end := _now() + secs
	var ok := false
	if soft:
		Input.action_press(&"sneak")
	while _now() < end and not Cinematic.is_playing():
		var d := p - player.global_position
		d.y = 0.0
		if d.length() < near or until.is_valid() and until.call():
			ok = true
			break
		_look(p)
		Input.action_press(&"move_forward")
		await _frame()
	Input.action_release(&"move_forward")
	Input.action_release(&"sneak")
	return ok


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
	print("RECITAL %.1f f%d %s state=%s pages=%d hens=%d done=%s" % [_now(), n, what, it.get("state"), it.call("got"), it.call("hens_in"), it.call("done")])


func _fail(why: String) -> void:
	print("WHY free %s room %s (%.1f) nothing on %s mid %s game %s goal %s" % [ranch.call("scene_free"), ranch.call("room_since"), ranch.get("_room"), ranch.call("_nothing_on"), ranch.call("mid_story"), ranch.call("at_a_game"), ranch.get("_guide_goal")])
	for k in ranch.call("kept_stories"):
		if int(k.get("state")) in [2, 3]:
			print("WHY busy ", k.get_script().resource_path)
	print("WHY it state ", it.get("state"), " day ", it.get("_day"), " phase ", it.get("_phase"), " alone ", it.get("_alone"), " open ", it.call("_open"), " free ", it.call("_free"), " end ", ranch.call("_free_for_the_end"), " far ", it.call("_flat", player.global_position, it.call("stage_at")), " floor ", player.is_on_floor(), " cal ", OS.get_environment("FILLY_OPEN"))
	print("WHY you ", player.global_position, " passing ", (ranch.get("_passing") as Object).get("now") if ranch.get("_passing") != null else "-", " talking ", (ranch.get("people") as Object).call("is_talking"))
	_say(why)
	print("RECITAL_FAIL ", why)
	quit(1)


func _end() -> void:
	_say("end")
	print("RECITAL_DONE %d frames" % n)
	quit()


func _press(a: StringName) -> void:
	Input.action_press(a)
	await _wait(0.1)
	Input.action_release(a)


func _at(p: Vector2) -> Vector3:
	return Vector3(p.x, float(ranch.get("rnl_world").call("height_at", p.x, p.y)) + 0.4, p.y)


func _put(p: Vector2, toward: Vector3) -> void:
	player.global_position = _at(p)
	var d := toward - player.global_position
	rig.call("reset_look", atan2(-d.x, -d.z))


func _run() -> void:
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	# (Without a screen the valley's stories are off, and the hens never came: 2026-12-27.)
	ranch.set("_interactive", true)
	player = ranch.get("player")
	rig = (ranch.get("hunt").get("encounters") as Node).get("rig")
	story = ranch.get("_game_state").get("story")
	# (Its turn has come: systems/story_calendar.gd.)
	story.call("set_var", "cal_recital", 0)
	for f in ["has_scoop", "met_fennel", "cine_octavia", "cine_fluttershy", "stray_met", "stray_told", "stray_down"]:
		story.call("set_flag", f)
	story.call("set_var", "stray_got", 7)
	story.call("set_var", "stray_day", 1)
	var gone := ["derpyhooves", "pinkiepie", "rainbowdash", "berrypunch", "lyra", "applejack"]
	if part == "few":
		gone = ["pinkiepie"]
	elif part == "none":
		gone = []
	if part in ["alone", "alone_after"]:
		gone.append("octavia")
	story.call("set_var", ranch.get("DELIVERED_IDS_VAR"), gone)
	if part not in ["see", "hello"]:
		story.call("set_flag", "rec_met")
	if part in ["hens", "show", "few", "none", "after", "alone", "alone_after"]:
		story.call("set_var", "rec_pages", 15)
	if part in ["show", "few", "none", "alone"]:
		story.call("set_var", "rec_hens", 7)
	if part in ["after", "alone_after"]:
		story.call("set_flag", "rec_done")
	var dusk := part in ["after", "alone_after"]
	ranch.get("_world").call("set_elapsed", 1200.0 * (int(preload("res://world/recital.gd").FIRST_DAY) + (1 if dusk else 0)) + (690.0 if dusk else 330.0))
	ranch.get("_world").call("pin", 2 if dusk else 1, 0)
	it = ranch.call("recital")
	_put(Vector2(-84, -14) if part in ["see", "hello"] else Vector2(-82, 9), it.call("stage_at"))
	t0 = Engine.get_process_frames()
	await call("_" + ({"few": "show", "none": "show", "alone": "show", "alone_after": "after"}.get(part, part)))


func _s(p: Vector3) -> Vector3:
	return it.call("_s", p)


func _see() -> void:
	await _wait(3.0)
	for e: Array in [[Vector2(-80, -24), Vector3(-79, 0, 23)], [Vector2(-76, 2), Vector3(-79, 0, 23)], [Vector2(-95, 14), Vector3(-79, 0, 23)], [Vector2(-70, 34), Vector3(-79, 0, 23)],
			[Vector2(-82, 9), Vector3(-79, 0, 23)], [Vector2(-79, 21), Vector3(-88, 0, 0)], [Vector2(-64, 16), Vector3(-79, 0, 20)]]:
		_put(e[0], e[1])
		await _wait(1.4)
	_end()


func _hello() -> void:
	await _wait(3.0)
	await _to(it.call("_s", Vector3(0, 0, 8)), 1.0, 12.0)
	if not await _until(func() -> bool: return story.call("has_flag", "rec_met"), 30.0):
		return _fail("no hello")
	await _until(func() -> bool: return not Cinematic.is_playing(), 60.0)
	_say("met")
	await _wait(2.0)
	_end()


func _pages() -> void:
	await _until(func() -> bool: return int(it.get("state")) == 1, 5.0)
	for i in 4:
		var h: Vector2 = (it.get("PAGE_FROM") as Array)[i]
		_put(h + Vector2(8, 0), _at(h))
		await _wait(0.8)
		var from := _now()
		while _now() < from + 45.0 and (it.get("pages") as Dictionary).has(i):
			var p: Object = (it.get("pages") as Dictionary)[i]
			var at: Vector3 = p.get("at")
			_look(at)
			Input.action_press(&"move_forward")
			var close := Vector2(at.x - player.global_position.x, at.z - player.global_position.z).length() < 1.6
			if close and float(p.get("high")) > 1.6:
				Input.action_press(&"jump")
			else:
				Input.action_release(&"jump")
			await _frame()
		Input.action_release(&"move_forward")
		Input.action_release(&"jump")
		_say("page %d after %.1f s" % [i, _now() - from])
		if (it.get("pages") as Dictionary).has(i):
			return _fail("never caught")
		await _wait(1.5)
	_put(Vector2(-82, 9), it.call("stage_at"))
	if not await _until(func() -> bool: return Cinematic.is_playing(), 30.0):
		return _fail("no audience")
	await _hens()


func _hens() -> void:
	await _until(func() -> bool: return not (it.get("hens") as Array).is_empty() and not Cinematic.is_playing(), 16.0)
	var from := _now()
	while _now() < from + 90.0 and not (it.get("hens") as Array).is_empty() and not Cinematic.is_playing():
		var h: Object = (it.get("hens") as Array)[0]
		var node: Node3D = h.get("node")
		var seat: Vector3 = _s((it.get("HEN_SEATS") as Array)[h.get("i")])
		# From behind her.
		var behind := node.global_position + ((node.global_position - seat) * Vector3(1, 0, 1)).normalized() * 1.4
		_look(behind if behind.distance_to(player.global_position) > 1.4 else node.global_position)
		Input.action_press(&"move_forward")
		await _frame()
	Input.action_release(&"move_forward")
	_say("hens after %.1f s" % (_now() - from))
	if int(it.call("hens_in")) < 3:
		return _fail("hens loose")
	await _show()


func _show() -> void:
	if not await _until(func() -> bool: return int(it.get("state")) == 3 and not Cinematic.is_playing(), 30.0):
		return _fail("no seat")
	await _to(it.call("seat_mark"), 0.9, 8.0)
	_look(it.call("stage_at"), 1.0)
	await _wait(1.0)
	print("RECITAL offer '%s' %.1f m from the seat, %.1f from its mark, you %s seat %s stage %s" % [it.call("offer", player.global_position), player.global_position.distance_to(_s(it.get("YOURS"))), player.global_position.distance_to(it.call("seat_mark")), player.global_position, _s(it.get("YOURS")), it.call("stage_at")])
	await _press(&"interact")
	if not await _until(func() -> bool: return Cinematic.is_playing(), 30.0):
		return _fail("would not sit")
	await _until(func() -> bool: return not Cinematic.is_playing(), 90.0)
	_say("over")
	await _wait(3.0)
	_look(it.call("_wall"), 1.0)
	await _wait(2.0)
	_end()


func _after() -> void:
	await _wait(5.0)
	await _to(_s(Vector3(0.6, 0, 7.6)), 0.8, 8.0)
	await _to(_s(Vector3(0.6, 0, 4.0)), 0.8, 5.0)
	_look(it.call("stage_at"), 1.0)
	await _until(func() -> bool: return bool(it.get("_clapped")) and it.get("_call") < 14.0, 50.0)
	_say("claps")
	_look(it.call("_wall"), 1.0)
	await _wait(1.5)
	_look(it.call("stage_at"), 1.0)
	await _wait(7.0)
	_end()
