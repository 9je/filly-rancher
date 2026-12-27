extends SceneTree
## FLUTTERSHY'S STRAYS, FILMED IN THE REAL GAME (world/strays.gd). A bot at the keys: it walks
## softly up to one, jumps for another, turns its back on the third, brings them home, follows the
## smallest up the lawn and knocks.
##   -- --out=<abs dir> --part=see|find|three|told|lead|knock|walk|idle|alone|after|penned [--every=0.2]  (run with --fixed-fps 30)   STRAY <what>   STRAY_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
var out := ""
var part := "find"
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
		elif a.begins_with("--frames="):
			out = a.substr(9)
		elif a.begins_with("--part="):
			part = a.substr(7)
		elif a.begins_with("--every="):
			every = float(a.substr(8))
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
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
		img.save_jpg(out.path_join("f_%04d.jpg" % n), 0.88)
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
	print("STRAY %.1f f%d %s state=%s got=%d line=%d down=%s" % [_now(), n, what, it.get("state"), it.call("got"),
		(it.get("line") as Array).size(), it.call("down")])


func _fail(why: String) -> void:
	print("WHY free %s room %s (%.1f) nothing on %s mid %s game %s goal %s" % [ranch.call("scene_free"), ranch.call("room_since"), ranch.get("_room"), ranch.call("_nothing_on"), ranch.call("mid_story"), ranch.call("at_a_game"), ranch.get("_guide_goal")])
	for k in ranch.call("kept_stories"):
		if int(k.get("state")) in [2, 3]:
			print("WHY busy ", k.get_script().resource_path)
	print("WHY you ", player.global_position, " passing ", (ranch.get("_passing") as Object).get("now") if ranch.get("_passing") != null else "-", " talking ", (ranch.get("people") as Object).call("is_talking"))
	_say(why)
	print("STRAY_FAIL ", why)
	quit(1)


func _end() -> void:
	_say("end")
	print("STRAY_DONE %d frames" % n)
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
	player = ranch.get("player")
	rig = (ranch.get("hunt").get("encounters") as Node).get("rig")
	story = ranch.get("_game_state").get("story")
	# (Its turn has come: systems/story_calendar.gd.)
	story.call("set_var", "cal_strays", 0)
	for f in ["has_scoop", "met_fennel", "cine_fluttershy"]:
		story.call("set_flag", f)
	var day := 1
	if part == "penned":
		story.call("set_flag", "stray_met")
	if part in ["three", "told", "lead", "knock", "walk", "idle", "alone", "after"]:
		story.call("set_flag", "stray_met")
		story.call("set_var", "stray_got", {"told": 3, "three": 0}.get(part, 7))
	if part in ["lead", "knock", "walk", "idle", "after"]:
		story.call("set_flag", "stray_told")
	if part == "after":
		story.call("set_flag", "stray_down")
		story.call("set_var", "stray_day", 1)
		day = 3
	if part == "alone":
		story.call("set_flag", "stray_told")
		story.call("set_var", "delivered_named_ids", ["fluttershy"])
		story.call("set_var", ranch.get("DELIVERED_IDS_VAR"), ["fluttershy"])
	# (Applejack's third morning has been: her pigs live there.)
	if "--pigs" in OS.get_cmdline_user_args():
		story.call("set_var", "aj_n", 3)
	ranch.get("_world").call("set_elapsed", 1200.0 * day + (690.0 if part == "after" else 330.0))
	ranch.get("_world").call("pin", 2 if part == "after" else 1, 0)
	it = ranch.call("strays")
	# (The change of the hour the clock was set past: who stands on her ground goes home, spawner.gd refresh().)
	t0 = Engine.get_process_frames()
	await _until(func() -> bool: return bool(it.call("wants_the_lawn")), 10.0)
	ranch.get("spawner").call("refresh", 1, 0, day, player.global_position)
	await _wait(6.0)
	_put(Vector2(-84, -26) if part in ["see", "find"] else Vector2(-104, -2), it.call("camp_at"))
	t0 = Engine.get_process_frames()
	await call("_" + part)


## What there is to see from the farmhouse door, the yard, the mailbox and the pens; both sides of
## the house.
func _see() -> void:
	await _wait(1.0)
	var h: Vector3 = it.call("house_at")
	for e: Array in [[Vector2(-80, -24), Vector3(-109, 0, -9)], [Vector2(-88, -12), h], [Vector2(-104, 0), h], [Vector2(-108, -26), h],
			[Vector2(-104, -42), h], [Vector2(-78, -8), Vector3(-86, 0, -17)], [Vector2(-76, 9), Vector3(-72, 0, 3)], [Vector2(-80, 14), Vector3(-73, 0, 18)]]:
		_put(e[0], e[1])
		await _wait(1.4)
	_end()


func _find() -> void:
	await _wait(1.5)
	await _to(it.call("camp_at"), 7.0, 14.0)
	if not await _until(func() -> bool: return story.call("has_flag", "stray_met"), 30.0):
		return _fail("no hello")
	await _until(func() -> bool: return not Cinematic.is_playing(), 60.0)
	_say("met")
	await _others()


func _others() -> void:
	# The one on the balloon.
	_put(Vector2(-92, -14), Vector3(-86, 0, -17))
	await _wait(1.0)
	for i in 12:
		var s: Object = (it.get("strays") as Dictionary).get(1)
		if s == null or int(s.get("mode")) != 0:
			break
		await _to(s.get("at"), 0.7, 4.0)
		await _press(&"jump")
		await _wait(0.5)
	_say("lucky")
	if (it.get("line") as Array).is_empty():
		return _fail("no balloon")
	# The shy one: at a run, then softly.
	_put(Vector2(-79, 1), Vector3(-72, 0, 3.5))
	var shy: Object = (it.get("strays") as Dictionary).get(0)
	if shy == null:
		await _until(func() -> bool: return (it.get("strays") as Dictionary).has(0), 3.0)
		shy = (it.get("strays") as Dictionary).get(0)
	await _to(shy.get("at"), 0.8, 3.0, false, func() -> bool: return int(shy.get("bolts")) > 0)
	await _wait(1.5)
	_say("bolted")
	for i in 6:
		if int(shy.get("mode")) != 0:
			break
		await _to(shy.get("at"), 2.6, 8.0, true, func() -> bool: return int(shy.get("mode")) != 0)
		await _wait(1.5)
	_say("shy")
	if int(shy.get("mode")) == 0:
		return _fail("never calm")
	# The other one: look, turn away, look.
	_put(Vector2(-79, 12), Vector3(-73, 0, 18))
	var other: Object = (it.get("strays") as Dictionary).get(2)
	await _wait(1.5)
	for i in 8:
		if other == null or int(other.get("mode")) != 0:
			break
		var away: Vector3 = player.global_position * 2.0 - (other.get("at") as Vector3)
		var end := _now() + 0.9
		while _now() < end:
			_look(away, 0.3)
			await _frame()
		end = _now() + 0.8
		while _now() < end and int(other.get("mode")) == 0:
			_look(other.get("at"), 0.3)
			await _frame()
		print("STRAY other far=%.1f near=%.1f at=%s me=%s" % [player.global_position.distance_to(other.get("at")), other.get("near"), other.get("at"), player.global_position])
	_say("other")
	if other == null or int(other.get("mode")) == 0:
		return _fail("never came")
	await _to(_at(Vector2(-90, 6)), 1.5, 8.0)
	await _wait(3.0)
	await _to(it.call("camp_at"), 5.0, 9.0)
	await _until(func() -> bool: return story.call("has_flag", "stray_told"), 8.0)
	_say("home")
	if not bool(it.call("all_home")):
		return _fail("not all home")
	_end()


## The three of them, without the hello.
func _three() -> void:
	await _until(func() -> bool: return int(it.get("state")) == 1 and (it.get("_queue") as Array).is_empty(), 10.0)
	await _others()


func _told() -> void:
	var s: Object = null
	await _until(func() -> bool: return int(it.get("state")) == 1 and (it.get("_queue") as Array).is_empty(), 10.0)
	s = it.call("_loose", 2) if not (it.get("strays") as Dictionary).has(2) else (it.get("strays") as Dictionary).get(2)
	s.set("at", player.global_position + Vector3(1.5, 0, 0))
	it.call("_join", s)
	await _to(it.call("camp_at"), 5.0, 9.0)
	if not await _until(func() -> bool: return Cinematic.is_playing(), 30.0):
		return _fail("never told")
	await _until(func() -> bool: return not Cinematic.is_playing(), 40.0)
	_say("told")
	await _lead()


## How near a pig is to anypony on the way to the house.
func _pigs_by() -> void:
	var pigs: Array = ((ranch.call("kept_stories") as Array)[0] as Node).get("pigs")
	var least := 99.0
	for p: Dictionary in pigs:
		var at: Vector3 = (p["m"] as Node3D).global_position
		for w: Vector3 in [(it.get("_lead") as Object).get("at"), it.call("door_mark"), player.global_position]:
			least = minf(least, Vector2(at.x - w.x, at.z - w.z).length())
	print("STRAY pigs %d, nearest %.1f m" % [pigs.size(), least])


func _lead() -> void:
	if not await _until(func() -> bool: return int(it.get("state")) == 3, 14.0):
		var games: Dictionary = (ranch.get("hunt").get("encounters") as Node).get("_games")
		for g: Variant in games.values():
			if is_instance_valid(g) and is_instance_valid(g.get("pony")):
				print("STRAY game %s %s at %s, %.1f m" % [(g.get("pony") as Node).name, g.get("phase"), (g.get("pony") as Node3D).global_position.round(), (g.get("pony") as Node3D).global_position.distance_to(player.global_position)])
		print("STRAY why open %s free %s end %s mid %s far %.1f queue %d game %s taken %s" % [it.call("_open"), it.call("_free"), ranch.call("_free_for_the_end"), ranch.call("mid_story"),
			it.call("_flat", player.global_position, it.call("camp_at")), (it.get("_queue") as Array).size(), ranch.call("at_a_game"), it.get("_laid")])
		return _fail("no lead")
	_say("lead")
	await _wait(5.0)
	for i in 30:
		if int(it.get("state")) != 3:
			break
		if not (it.get("_astray") as Array).is_empty():
			await _herd()
			continue
		await _to((it.get("_lead") as Object).get("at"), 4.0, 2.5)
		_pigs_by()
		await _wait(0.4)
	if not await _until(func() -> bool: return int(it.get("state")) == 4, 30.0):
		return _fail("never there")
	_say("door")
	await _to(it.call("door_mark"), 1.2, 6.0)
	await _wait(1.2)
	print("STRAY offer '%s'" % it.call("offer", player.global_position))
	if part == "lead":
		return _end()
	await _press(&"interact")
	if not await _until(func() -> bool: return Cinematic.is_playing(), 30.0):
		return _fail("no knock")
	await _until(func() -> bool: return not Cinematic.is_playing(), 60.0)
	_say("over")
	await _wait(2.5)
	await _to(it.call("_h", Vector3(0, 0, 2.5)), 0.6, 5.0)
	await _to(it.call("_h", Vector3(-3.5, 0, 9.5)), 0.6, 5.0)
	_look(it.call("house_at"), 1.0)
	await _wait(2.0)
	_end()


## Round behind it, wide, then softly toward her.
func _herd() -> void:
	var t := _now()
	var tries := (it.get("_astray") as Array).size()
	while not (it.get("_astray") as Array).is_empty() and _now() - t < 60.0:
		var s: Object = (it.get("_astray") as Array)[0]
		var fold: Vector3 = it.call("_fold")
		var at: Vector3 = s.get("at")
		var out := ((at - fold) * Vector3(1, 0, 1)).normalized()
		var me := ((player.global_position - at) * Vector3(1, 0, 1))
		var goal := at + out * 2.4
		var behind := me.normalized().dot(out)
		if behind < 0.75:
			var turn := signf(out.cross(me).y)
			goal = at + me.normalized().rotated(Vector3.UP, -turn * 0.7 if turn != 0.0 else 0.7) * 4.6
		_look(goal if behind < 0.75 else at, 0.35)
		Input.action_press(&"move_forward")
		if behind >= 0.75 and me.length() < 3.4:
			Input.action_press(&"sneak")
		else:
			Input.action_release(&"sneak")
		await _frame()
	Input.action_release(&"move_forward")
	Input.action_release(&"sneak")
	print("STRAY herded %d in %.1f s" % [tries, _now() - t])


func _walk() -> void:
	part = "lead"
	await _lead()


## Goes along with them, and when one strays does nothing about it.
func _idle() -> void:
	if not await _until(func() -> bool: return int(it.get("state")) == 3, 30.0):
		return _fail("no lead")
	for i in 8:
		if (it.get("_astray") as Array).is_empty():
			await _to((it.get("_lead") as Object).get("at"), 4.0, 2.0)
			await _wait(0.4)
	if (it.get("_astray") as Array).is_empty():
		return _fail("none strayed")
	_say("one is off")
	# Stands with them, then by the clover's side of her, and waits.
	await _wait(25.0)
	await _to(it.call("_fold"), 1.5, 3.0)
	await _wait(25.0)
	print("STRAY idle: stop %d, %d astray, %.1f along" % [it.get("_stop"), (it.get("_astray") as Array).size(), it.get("_lead_s")])
	_end()


## Straight to the step.
func _knock() -> void:
	if not await _until(func() -> bool: return int(it.get("state")) == 3, 30.0):
		return _fail("no lead")
	it.set("_stop", 99)
	it.set("_lead_s", 99.0)
	_put(Vector2(-110, -26), it.call("house_at"))
	await _lead()


func _alone() -> void:
	await _until(func() -> bool: return int(it.get("state")) == 3, 14.0)
	await _wait(1.0)
	await _knock()


func _after() -> void:
	_put(Vector2(-106, -22), it.call("house_at"))
	await _wait(6.0)
	await _to(it.call("_h", Vector3(2.5, 0, 8.0)), 1.0, 8.0)
	await _wait(3.0)
	_end()


## Fluttershy lives in your pen: she is in it from far off, and out of it while she is at her
## picnic, and back when you have gone again.
func _penned() -> void:
	var setup: GDScript = load("res://encounters/visits/_pen_setup.gd")
	_put(Vector2(-100, 95), Vector3(-100, 0, 130))
	await setup.call("run", ranch, player, Vector3.ZERO, Vector3.ZERO)
	var pen: Node3D = null
	for s: Node in ranch.call("_plot_slots"):
		if s.call("get_built") != null:
			pen = s.call("get_built")
			break
	var gate: Vector3 = pen.call("gate_point")
	var mid := pen.global_position
	var out := ((gate - mid) * Vector3(1, 0, 1)).normalized()
	print("STRAY pen at %s, %.0f m from the picnic" % [mid, mid.distance_to(it.call("camp_at"))])
	for step: String in ["far", "near", "gone"]:
		# As the ranch asks it, from there.
		if step == "near":
			_put(Vector2(-105, 2), it.call("camp_at"))
			await _until(func() -> bool: return it.get("her") != null and is_instance_valid(it.get("her")), 10.0)
			await _wait(2.0)
		_put(Vector2(gate.x, gate.z) + Vector2(out.x, out.z) * 2.5, mid)
		if step == "far":
			it.call("_send_home")
		elif step == "gone":
			it.call("tick", 3, 1)
			it.call("_send_home")
			it.set_process(false)
			ranch.get("_world").call("pin", 3, 0)
		await _wait(1.6)
		for b: Node in get_nodes_in_group(&"pony_body"):
			if b is Pony and (b as Pony).get_data() != null and StringName((b as Pony).get_data().id) == &"fluttershy":
				print("STRAY %s: %s visible=%s at %s; at the picnic: %s" % [step, b.name, (b as Pony).is_visible_in_tree(), (b as Pony).global_position, it.get("her") != null])
	_end()
