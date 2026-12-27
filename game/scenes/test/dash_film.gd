extends SceneTree
## RAINBOW DASH'S PRACTICE, FILMED IN THE REAL GAME (world/rainbow_run.gd). A bot at the keys: it
## walks up, hops round after her, bounces up the clouds (and misses one).
##   -- --out=<abs dir> --part=hello|race|climb|after|none|alone [--every=0.2]
##   (run with --fixed-fps 30)   DASH <what>   DASH_DONE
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
	print("DASH %.1f f%d %s state=%s gone=%.0f step=%s saves=%s done=%s v=%.1f" % [_now(), n, what, it.get("state"), float(it.get("gone")), it.get("step"), it.get("saves"), it.call("done"), Vector2(player.velocity.x, player.velocity.z).length()])


func _bad(why: String) -> void:
	_say(why)
	print("DASH_FAIL ", why)
	quit(1)


func _end() -> void:
	_say("end")
	print("DASH_DONE %d frames" % n)
	quit()


func _press(a: StringName) -> void:
	Input.action_press(a)
	await _wait(0.1)
	Input.action_release(a)


func _put(p: Vector3, toward: Vector3) -> void:
	player.global_position = p + Vector3(0, 0.3, 0)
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
	for f in ["has_scoop", "met_fennel", "cine_octavia", "cine_fluttershy", "cine_trixie", "cine_pinkiepie", "stray_met", "stray_told", "stray_down", "rec_met", "rec_done", "cab_intro", "cab_broken", "mail_met", "mail_flown", "mail_dent", "mail_done"]:
		story.call("set_flag", f)
	for v: Array in [["stray_got", 7], ["stray_day", 1], ["cab_items", 3], ["cab_day", 2], ["rec_pages", 15], ["rec_hens", 7], ["mail_posted", 3], ["mail_pin_day", 5]]:
		story.call("set_var", v[0], v[1])
	story.call("set_var", ranch.get("DELIVERED_IDS_VAR"), [] if part == "none" else ["pinkiepie", "rainbowdash", "trixie", "lyra", "applejack"])
	for f in ["burp_met", "burp_caught", "burp_done"]:
		story.call("set_flag", f)
	if part == "alone":
		story.call("set_var", ranch.get("DELIVERED_IDS_VAR"), ["pinkiepie", "rainbowdash"])
	elif part != "none":
		story.call("set_var", ranch.get("DELIVERED_IDS_VAR"), ["pinkiepie", "trixie", "lyra", "applejack"])
	for f in {"race": ["dash_met"], "climb": ["dash_met", "dash_raced"], "after": ["dash_met", "dash_raced", "dash_done"]}.get(part, []):
		story.call("set_flag", f)
	ranch.get("_world").call("set_elapsed", 1200.0 * 6 + 330.0)
	ranch.get("_world").call("pin", 1, 0)
	it = ranch.call("rainbow_run")
	_put(it.call("_g", -87.5, -24.0), it.call("here"))
	t0 = Engine.get_process_frames()
	await call("_" + ({"none": "hello", "alone": "hello"}.get(part, part)))


func _hello() -> void:
	await _wait(4.0)
	await _to(it.call("_g", -88.0, -36.0), 1.5, 12.0)
	if not await _until(func() -> bool: return story.call("has_flag", "dash_met"), 30.0):
		return _bad("no hello")
	await _until(func() -> bool: return not Cinematic.is_playing(), 60.0)
	_say("met")
	await _race()


func _race() -> void:
	await _wait(1.0 if part != "race" else 3.0)
	if part == "race":
		await _to(it.call("_g", -85.5, -38.8), 1.0, 12.0)
	_say("at the line")
	var from := _now()
	var told := 0
	Input.action_press(&"move_forward")
	while not story.call("has_flag", "dash_raced") and int(it.get("state")) == 2 and _now() < from + 130.0:
		var q := float(it.call("_q_at", player.global_position))
		_look(it.call("_at", q + 0.2, 3.7), 0.3)
		# Stands still a moment, once somepony is there, to see what she does.
		var t := _now() - from
		if int(it.get("_shown")) > 0 and told == 0:
			told = 1
			_say("somepony")
			await _wait(2.5)
			Input.action_release(&"move_forward")
			await _wait(2.4)
			Input.action_press(&"move_forward")
		if player.is_on_floor() and t > 2.0:
			await _press(&"jump")
		await _frame()
	Input.action_release(&"move_forward")
	_say("raced %.1f" % (_now() - from))
	if not await _until(func() -> bool: return Cinematic.is_playing(), 30.0):
		return _bad("no tie")
	await _until(func() -> bool: return not Cinematic.is_playing(), 60.0)
	_say("tie")
	await _climb()


func _climb() -> void:
	await _wait(2.0)
	await _to(it.call("_foot"), 0.7, 12.0)
	if not await _until(func() -> bool: return bool(it.get("climbing")), 30.0):
		return _bad("no climb")
	var from := _now()
	while bool(it.get("climbing")) and _now() < from + 90.0:
		var s := int(it.get("step"))
		var d := (it.call("_step_now", mini(s, 16)) as Vector3).x - player.global_position.x
		if s == 5 and int(it.get("saves")) == 0:
			d = -d
		for e: Array in [[&"move_left", d < -0.4], [&"move_right", d > 0.4]]:
			if e[1]:
				Input.action_press(e[0])
			else:
				Input.action_release(e[0])
		if float(it.get("_hop")) > 0.86 and s in [8, 10, 13]:
			await _press(&"jump")
		await _frame()
	for a in [&"move_left", &"move_right"]:
		Input.action_release(a)
	_say("climbed %.1f" % (_now() - from))
	await _until(func() -> bool: return not Cinematic.is_playing(), 90.0)
	_say("over")
	await _wait(4.0)
	_end()


func _after() -> void:
	await _wait(3.0)
	await _to(it.call("_g", -85.5, -38.8), 1.0, 12.0)
	Input.action_press(&"move_forward")
	var from := _now()
	while _now() < from + 7.0:
		_look(it.call("_at", float(it.call("_q_at", player.global_position)) + 0.2, 3.7), 0.3)
		await _frame()
	Input.action_release(&"move_forward")
	await _wait(3.0)
	_look(it.call("_at", float(it.call("_q_at", player.global_position)), 1.0), 1.0)
	await _wait(3.0)
	_look(ranch.get("valley_frame").call("on_arc", 0.6), 1.0)
	await _wait(3.0)
	_end()
