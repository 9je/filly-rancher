extends SceneTree
## SPIKE'S HICCUPS, FILMED IN THE REAL GAME (world/spike_hoard.gd). A bot at the keys: it walks up,
## runs under what he burps, takes hold of the cord and pulls.
##   -- --out=<abs dir> --part=hello|stuck|pull|after|none [--every=0.2]
##   (run with --fixed-fps 30)   HOARD <what>   HOARD_DONE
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
	print("HOARD %.1f f%d %s state=%s got=%s out=%.1f tugs=%s done=%s" % [_now(), n, what, it.get("state"), it.call("got"), float(it.get("out")), it.get("tugs"), it.call("done")])


func _bad(why: String) -> void:
	_say(why)
	print(Boot.why(ranch), " day ", it.get("_day"), " phase ", it.get("_phase"))
	print("HOARD_FAIL ", why)
	quit(1)


func _end() -> void:
	_say("end")
	print("HOARD_DONE %d frames" % n)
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
	# (Its turn has come: systems/story_calendar.gd.)
	story.call("set_var", "cal_spike_hoard", 0)
	for f in ["has_scoop", "met_fennel", "cine_octavia", "cine_fluttershy", "cine_trixie", "cine_pinkiepie", "stray_met", "stray_told", "stray_down", "rec_met", "rec_done", "cab_intro", "cab_broken", "mail_met", "mail_flown", "mail_dent", "mail_done"]:
		story.call("set_flag", f)
	for v: Array in [["stray_got", 7], ["stray_day", 1], ["cab_items", 3], ["cab_day", 2], ["rec_pages", 15], ["rec_hens", 7], ["mail_posted", 3], ["mail_pin_day", 5]]:
		story.call("set_var", v[0], v[1])
	story.call("set_var", ranch.get("DELIVERED_IDS_VAR"), [] if part == "none" else ["pinkiepie", "rainbowdash", "trixie", "lyra", "applejack"])
	if part in ["stuck", "pull", "after"]:
		story.call("set_flag", "burp_met")
		story.call("set_var", "burp_got", 5 if part == "stuck" else 6)
	if part in ["pull", "after"]:
		story.call("set_flag", "burp_caught")
	if part == "after":
		story.call("set_flag", "burp_done")
		story.call("set_var", "burp_day", 6)
		story.call("set_var", "burp_more", 6)
	ranch.get("_world").call("set_elapsed", 1200.0 * (7 if part == "after" else 5) + 330.0)
	ranch.get("_world").call("pin", 1, 0)
	it = ranch.call("spike_hoard")
	_put(it.call("_s", Vector3(3.0, 0, 13.0)), it.call("here"))
	t0 = Engine.get_process_frames()
	await call("_" + ({"none": "hello"}.get(part, part)))


func _hello() -> void:
	await _wait(5.0)
	await _to(it.call("here"), 4.0, 12.0)
	if not await _until(func() -> bool: return story.call("has_flag", "burp_met"), 6.0):
		return _bad("no hello")
	await _until(func() -> bool: return not Cinematic.is_playing(), 60.0)
	_say("met")
	await _stuck()


func _stuck() -> void:
	var from := _now()
	while not story.call("has_flag", "burp_caught") and _now() < from + 60.0:
		var goal := Vector3.INF
		for d: Dictionary in it.get("_air"):
			if d.yours and goal == Vector3.INF:
				goal = d.b
		if goal != Vector3.INF and Vector2(goal.x - player.global_position.x, goal.z - player.global_position.z).length() > 0.7:
			_look(goal, 0.35)
			Input.action_press(&"move_forward")
		else:
			Input.action_release(&"move_forward")
			_look(it.call("here"), 0.08)
		await _frame()
	Input.action_release(&"move_forward")
	_say("caught in %.1f" % (_now() - from))
	if not await _until(func() -> bool: return Cinematic.is_playing(), 4.0):
		return _bad("not stuck")
	await _until(func() -> bool: return not Cinematic.is_playing(), 60.0)
	_say("stuck")
	await _pull()


func _pull() -> void:
	await _wait(1.0)
	await _to(it.call("_s", Vector3(0, 0, 1.6)), 0.8, 8.0)
	if not await _until(func() -> bool: return it.call("offer", player.global_position) != "", 6.0):
		return _bad("nothing to grab")
	await _wait(0.6)
	await _press(&"interact")
	if not await _until(func() -> bool: return bool(it.get("pulling")), 4.0):
		return _bad("would not pull")
	var from := _now()
	while bool(it.get("pulling")) and _now() < from + 90.0:
		if float(it.get("_stuck_t")) > 1.6 or float(it.get("_stuck_t")) < 0.0 and float(it.get("_full")) > 0.86:
			await _press(&"interact")
		await _frame()
	_say("pulled %.1f s" % (_now() - from))
	await _until(func() -> bool: return not Cinematic.is_playing(), 90.0)
	_say("over")
	await _wait(4.0)
	_end()


func _after() -> void:
	await _wait(2.0)
	await _to(it.call("_s", Vector3(0.6, 0, 3.6)), 0.7, 8.0)
	_look(it.call("_s", Vector3(-1.2, 0, 0)), 1.0)
	await _wait(14.0)
	_end()
