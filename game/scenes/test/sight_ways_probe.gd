extends SceneTree
## THE TWO OTHER WAYS IN (world/sight_invited.gd, world/sight_broke_in.gd), played with real input: she
## walks (the move actions, against the camera), presses E, leans in the chute, hides, waits and runs.
##   -- --way=invited|broke_in --out=<abs> [--shy] (she does not pull the lever) [--clumsy] (caught once a
##   room) [--sent-derpy] [--end=sit|out] [--from=coats|press|jars] [--fps=3, 0 for a film]   SWP_DONE
var out := ""
var way := "invited"
var fps := 3.0
var flags: Array[String] = []
var from := ""
var ending := "sit"
var ranch: Node
var player: CharacterBody3D
var fs: Node3D
var works: Node3D
var _part := ""
var _n := 0
var _clock := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--way="):
			way = a.substr(6)
		elif a.begins_with("--fps="):
			fps = float(a.substr(6))
		elif a.begins_with("--from="):
			from = a.substr(7)
		elif a.begins_with("--end="):
			ending = a.substr(6)
		else:
			flags.append(a)
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	else:
		fps = 0.0
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	fs = ranch.call("first_sight")
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	# A real save: eight sent for the ticket, two for the hole in the wall, the rest in the pens.
	var sent := ["carrottop", "lyra", "berrypunch", "bonbon", "minuette", "caramel", "cheerilee", "octavia"] if way == "invited" else ["bonbon", "lyra"]
	if "--sent-derpy" in flags:
		sent = ["derpyhooves", "lyra"]
	var story: Object = (load("res://scenes/test/true_save.gd") as Script).call("make", ranch, {"day": fs.Ways.EARLY,
		"at": 400.0 if way == "invited" else 1050.0, "sent": sent, "kept": ["fluttershy", "applejack", "pinkiepie", "rarity"]})
	_to("0_first")
	print("SWP kind '%s' sent %d" % [fs.call("kind"), fs.Ways.sent_in(story)])
	if from == "":
		await _wait(func() -> bool: return int(fs.get("step")) == 1 and not bool(fs.get("_busy")), 90.0)
	else:
		fs.call("run_mode", way)
		fs.call("begin_way", way)
	print("SWP way '%s' her '%s' lead %s" % [fs.get("way"), fs.get("who"), fs.call("lead")])
	if way == "invited":
		await _invited()
	else:
		await _broke_in()
	await _tea()
	print("SWP route=%s done=%s way=%s lever=%s tag=%s at=%s inside=%s" % [story.call("get_var", "reveal_route", ""), story.call("has_flag", "first_sight"),
		story.call("get_var", "reveal_way", ""), story.call("get_var", "fs_lever", null), story.call("get_var", "fs_tag", null), player.global_position, works.get("inside")])
	print("SWP_DONE")
	quit()


func _invited() -> void:
	_to("1_door")
	if from == "":
		var d: Transform3D = fs.call("_door")
		ranch.call("_place_player", ranch.call("_ground_point", d * Vector3(0.5, 0, 17.0)), atan2(d.basis.z.x, d.basis.z.z))
		await _film(1.2)
		await _go(d * Vector3(0, 0, 7.0), 1.0)
		await _film(3.0)
		await _go(d * Vector3(0, 0, 2.6), 1.0)
		await _press("go in")
	else:
		fs.call("enter_works")
	await _wait(func() -> bool: return int(fs.get("step")) == 2 and not bool(fs.get("_busy")), 10.0)
	works = fs.get("works")
	_to("2_tour")
	await _film(2.5)
	for p: Vector2 in [Vector2(2.5, 7.0), Vector2(3.0, 10.6), Vector2(4.4, 12.6)]:
		await _to_z(p)
	await _film(6.0)
	await _to_z(Vector2(4.6, 18.4))
	await _film(5.5)
	await _to_z(Vector2(4.4, 20.8))
	await _film(1.5)
	await _to_z(Vector2(2.6, 21.6))
	_to("3_honors")
	await _to_z(Vector2(2.5, 24.2), 0.4)
	await _wait(func() -> bool: return int(fs.get("mode").get("part")) == 3, 40.0)
	await _film(2.0 if not "--shy" in flags else 0.0)
	if not "--shy" in flags:
		await _press("pull")
	_to("4_press")
	await _wait(func() -> bool: return int(fs.get("step")) == 3, 60.0)
	await _film(1.0)
	await _down_the_walk()
	await _to_z(Vector2(9.0, 65.0))
	_to("5_jars")
	await _to_z(Vector2(9.0, 74.0))
	await _film(1.5)
	await _to_z(Vector2(9.0, 78.9), 0.4)
	await _press("take her")


func _down_the_walk() -> void:
	for p: Vector2 in [Vector2(6.0, 25.2), Vector2(9.4, 25.6), Vector2(9.4, 33.0)]:
		await _to_z(p, 0.6)


func _broke_in() -> void:
	var mode: Node = fs.get("mode")
	_to("1_wall")
	if from == "":
		var d: Transform3D = mode.call("door")
		ranch.call("_place_player", ranch.call("_ground_point", d * Vector3(-1.0, 0, 9.0)), atan2(d.basis.z.x, d.basis.z.z))
		await _film(3.0)
		await _go(d * Vector3(0, 0, 1.9), 0.5)
		await _press("knock" if "--sent-derpy" in flags else "push")
		for i in 2:
			await _film(1.3)
			await _tap()
		await _wait(func() -> bool: return not bool(fs.get("_busy")), 12.0)
		await _film(1.0)
		# (Skipped, she may be down there already: stage_watch.py skip.)
		if int(mode.get("part")) < 2:
			await _press("go in")
		_to("2_chute")
		await _wait(func() -> bool: return mode.get("chute") != null and bool((mode.get("chute") as Node).get_meta(&"go", false)) or int(mode.get("part")) >= 2, 10.0)
		var c: Node = mode.get("chute")
		while is_instance_valid(c) and not bool(c.get("done")):
			var want := 0.0
			for e: Dictionary in c.get("_stamps"):
				if not e.you:
					want = -signf(float(e.side)) * 0.75 if e.side != 0.0 else 0.8
					break
			if "--clumsy" in flags:
				want = -want
			var off := want - float(c.get("a"))
			_lean(clampf(off * 3.0, -1.0, 1.0))
			await _tick()
		_lean(0.0)
		if is_instance_valid(c):
			print("SWP chute hits %d" % c.get("hits"))
	else:
		fs.call("enter_works", Vector3(3.9, 2.85, 9.4))
		mode.set("part", 2)
	works = fs.get("works")
	await _wait(func() -> bool: return int(mode.get("part")) == 2 and not bool(fs.get("_busy")), 20.0)
	if from in ["", "coats"]:
		_to("3_coats")
		await _film(3.0)
		if "--clumsy" in flags:
			await _to_z(Vector2(4.6, 10.5))
			await _wait(func() -> bool: return int(mode.get("caught")) > 0, 30.0)
			await _wait(func() -> bool: return not bool(fs.get("_busy")), 10.0)
		await _wait(func() -> bool: return _pal_z() > 14.0 and _pal_yaw_away(), 40.0)
		await _to_z(Vector2(5.9, 11.4), 0.3)
		await _wait(func() -> bool: return bool(mode.get("_tagged")), 40.0)
		await _film(3.2)
		await _wait(func() -> bool: return _pal_z() > 15.0 and _pal().global_position.x > 3.5 or _pal_x() < 1.0 and _pal_z() < 19.0, 40.0)
		# On up behind her, or on the other side.
		if _pal_x() < 1.0:
			await _to_z(Vector2(4.9, 21.2))
		else:
			await _to_z(Vector2(0.2, 12.0))
			await _to_z(Vector2(-0.9, 16.0), 0.3)
			await _wait(func() -> bool: return _pal_x() < 1.0 and _pal_z() < 14.0, 40.0)
			await _to_z(Vector2(0.4, 21.0))
		await _to_z(Vector2(2.5, 22.0), 0.5)
	_to("4_turn")
	if from in ["", "coats", "show"]:
		await _to_z(Vector2(2.6, 24.8), 0.6)
		await _down_the_walk()
		await _wait(func() -> bool: return int(mode.get("part")) == 4 and not bool(fs.get("_busy")), 60.0)
	else:
		fs.get("her").call("queue_free")
		fs.set("her", null)
		fs.call("_fill_jar")
		fs.set("step", 3)
		mode.set("part", 4)
		ranch.call("_place_player", works.call("at", 8.8, 0.05, 32.6), PI)
	_to("5_lamps")
	await _film(1.5)
	if from != "jars":
		var fell := "--clumsy" in flags
		var i := 0
		while i < 5:
			var z: float = works.get("PRESS_Z")[i]
			await _to_z(Vector2(8.7, z - 2.1), 0.9)
			if fell and i == 1:
				fell = false
				await _wait(func() -> bool: return mode.call("_lamp_lit", 1), 9.0)
				await _to_z(Vector2(8.7, z), 0.3, 4.0)
				await _wait(func() -> bool: return bool(fs.get("_busy")), 6.0)
				await _wait(func() -> bool: return not bool(fs.get("_busy")), 6.0)
				i = 0
				continue
			await _wait(func() -> bool: return mode.call("_lamp_lit", i), 9.0)
			await _wait(func() -> bool: return not mode.call("_lamp_lit", i), 9.0)
			var was: int = mode.get("caught")
			await _to_z(Vector2(8.7, z + 1.9), 0.6)
			if int(mode.get("caught")) > was:
				print("SWP caught at lamp %d" % i)
				await _wait(func() -> bool: return not bool(fs.get("_busy")), 6.0)
				i = 0
				continue
			i += 1
	else:
		ranch.call("_place_player", works.call("at", 9.0, 0.05, 64.0), PI)
	await _to_z(Vector2(9.0, 67.2), 0.5)
	_to("6_jars")
	await _film(1.0)
	if "--clumsy" in flags:
		var was: int = mode.get("caught")
		await _to_z(Vector2(9.2, 70.0), 0.4)
		await _wait(func() -> bool: return int(mode.get("caught")) > was, 20.0)
		await _wait(func() -> bool: return not bool(fs.get("_busy")), 6.0)
		await _to_z(Vector2(9.0, 67.2), 0.5)
	for p: Vector2 in [Vector2(6.9, 70.5), Vector2(11.1, 72.9), Vector2(7.3, 75.3)]:
		await _hum_starts(mode)
		await _to_z(p, 0.3)
		await _film(0.6)
	await _hum_starts(mode)
	await _to_z(Vector2(9.4, 77.4), 0.4)
	await _film(2.6)
	await _to_z(Vector2(9.0, 78.9), 0.4)
	await _press("take her")
	print("SWP caught %d times, tagged %s" % [mode.get("caught"), mode.get("_tagged")])


func _hum_starts(mode: Node) -> void:
	await _wait(func() -> bool: return int(mode.get("_turned")) == 2, 9.0)
	await _wait(func() -> bool: return int(mode.get("_turned")) == 0, 9.0)


func _tea() -> void:
	_to("7_tea")
	for p: Vector2 in [Vector2(6.9, 81.6), Vector2(5.6, 82.4), Vector2(5.2, 85.4), Vector2(6.6, 85.4), Vector2(12.9, 85.4), Vector2(12.9, 87.8), Vector2(5.3, 87.8), Vector2(5.3, 78.0)]:
		await _to_z(p, 0.3, 8.0)
	if (player.global_position - (works.get("ORIGIN") as Vector3)).y < 6.0:
		print("SWP missed the stairs")
		ranch.call("_place_player", works.call("at", 5.3, 8.3, 77.0), 0.0)
	print("SWP up the stairs: %s" % (player.global_position - works.get("ORIGIN")))
	await _to_z(Vector2(5.2, 75.8), 0.3)
	await _wait(func() -> bool: return int(fs.get("step")) == 5 and not bool(fs.get("_busy")), 60.0)
	await _film(1.0)
	_to("8_last")
	if ending == "sit":
		await _to_z(Vector2(1.9, 71.6), 0.4)
		await _to_z(Vector2(0.4, 70.1), 0.4)
		await _press("sit down")
	else:
		await _to_z(Vector2(5.3, 78.4), 0.4)
	await _wait(func() -> bool: return int(fs.get("step")) == 6 and not bool(fs.get("_busy")), 40.0)
	await _film(2.5)


# --- her hooves ------------------------------------------------------------------------------------

func _pal() -> Node3D:
	return fs.get("mode").get("_pal")


func _pal_x() -> float:
	return _pal().global_position.x


func _pal_z() -> float:
	return _pal().global_position.z


func _pal_yaw_away() -> bool:
	return -(_pal().get_node(^"Visuals") as Node3D).global_basis.z.z > 0.7


func _to_z(p: Vector2, near := 0.6, secs := 12.0) -> void:
	await _go(works.call("at", p.x, 0.0, p.y), near, secs)


## Walk there, by the move actions, as the camera sees it.
func _go(to: Vector3, near := 0.6, secs := 12.0) -> void:
	var t := 0.0
	while t < secs:
		var d := (to - player.global_position) * Vector3(1, 0, 1)
		if d.length() < near or bool(fs.get("_busy")):
			break
		var cam := root.get_viewport().get_camera_3d()
		var f := -cam.global_basis.z * Vector3(1, 0, 1)
		f = f.normalized()
		var r := f.cross(Vector3.UP)
		d = d.normalized()
		_axis(&"move_right", &"move_left", d.dot(r))
		_axis(&"move_forward", &"move_back", d.dot(f))
		await _tick()
		t += root.get_process_delta_time()
	_axis(&"move_right", &"move_left", 0.0)
	_axis(&"move_forward", &"move_back", 0.0)
	if t >= secs:
		print("SWP stuck on the way to %s, at %s (%s)" % [to, player.global_position, _part])
		for i in player.get_slide_collision_count():
			var c := player.get_slide_collision(i)
			var hit := c.get_collider() as Node3D
			print("SWP   against %s at %s, normal %s" % [hit.get_path() if hit != null else NodePath(), c.get_position() - (works.get("ORIGIN") if works != null else Vector3.ZERO), c.get_normal()])


func _lean(k: float) -> void:
	_axis(&"move_right", &"move_left", k)


func _axis(pos: StringName, neg: StringName, k: float) -> void:
	for e: Array in [[pos, k], [neg, -k]]:
		if e[1] > 0.02:
			Input.action_press(e[0], e[1])
		else:
			Input.action_release(e[0])


## E, when that is what it says.
func _press(what: String) -> void:
	await _wait(func() -> bool: return fs.call("offer", player.global_position) == what, 8.0)
	await _tap()
	var t := 0.0
	while not bool(fs.get("_busy")) and what != "take her" and t < 1.0:
		await _tick()
		t += root.get_process_delta_time()
	if what != "take her" and not bool(fs.get("_busy")):
		print("SWP E did not reach '%s'" % what)
		fs.call("use")
	elif what == "take her" and fs.get("_jar") != null:
		await _film(0.5)
		if fs.get("_jar") != null:
			print("SWP E did not reach '%s'" % what)
			fs.call("use")


func _tap() -> void:
	var e := InputEventAction.new()
	e.action = &"interact"
	e.pressed = true
	Input.parse_input_event(e)
	await _tick()
	await _tick()
	e = InputEventAction.new()
	e.action = &"interact"
	Input.parse_input_event(e)


func _to(part: String) -> void:
	_part = part
	_n = 0
	print("SWP part %s at %.0f s, you: %s" % [part, Engine.get_process_frames() / 60.0, (load("res://scenes/test/true_save.gd") as Script).call("you", player)])


func _wait(done: Callable, secs: float) -> void:
	var t := 0.0
	while not bool(done.call()) and t < secs:
		await _tick()
		t += root.get_process_delta_time()
	if t >= secs:
		print("SWP_TIMEOUT ", _part)


func _film(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await _tick()
		t += root.get_process_delta_time()


func _tick() -> void:
	await process_frame
	if fps <= 0.0:
		return
	_clock += root.get_process_delta_time()
	if _clock < 1.0 / fps:
		return
	_clock = 0.0
	var img := preload("res://scenes/test/shot_image.gd").of(root)
	img.resize(640, 360, Image.INTERPOLATE_BILINEAR)
	img.save_jpg(out.path_join("%s_%03d.jpg" % [_part, _n]), 0.85)
	_n += 1
