extends SceneTree
## THE LAST NIGHT (world/last_night.gd), played from the board to the doormat with the real keys.
## Run with --fixed-fps 60.   -- [--sent=trixie,maudpie] [--slow] (dawdles once in the run) [--out=<abs>]
##   [--films] (else they are skipped)   [--fall] (from the house on: the_fall.gd)   LNP_DONE
var bad := 0
var ranch: Node
var player: CharacterBody3D
var h: Node3D
var last: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	bad += int(not good)
	print("LNP %s %s" % ["ok  " if good else "BAD ", what])


func _run() -> void:
	var sent: Array = []
	var slow := false
	var films := false
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sent="):
			sent = Array(a.substr(7).split(",", false))
		elif a == "--slow":
			slow = true
		elif a == "--films":
			films = true
		elif a.begins_with("--out=") and DisplayServer.get_name() != "headless":
			out = a.substr(6)
			DirAccess.make_dir_recursive_absolute(out)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	var cin := Cinematic.shared(self)
	cin.skip()
	player = ranch.get("player")
	var story: Object = ranch.call("get_story")
	story.call("set_var", "reveal_route", "heist")
	story.call("set_var", "heist_day", 1)
	for f in ["first_sight", "heist_seen", "heist_jar", "heist_key", "heist_hole", "heist_cello", "heist_night", "heist_tea"]:
		story.call("set_flag", f)
	story.call("set_var", "heist_night_day", 7)
	story.call("set_var", "heist_gone", ["lyra"])
	story.call("set_var", "heist_out", ["minuette", "bonbon"])
	story.call("set_var", ranch.get("DELIVERED_IDS_VAR"), sent)
	# (Night by the clock too: the first saving shot was in daylight, and only here.)
	(ranch.get("_world") as Object).call("set_elapsed", 8.0 * 1200.0 + 930.0)
	h = ranch.call("heist_board")
	h.call("tick", 3, 8)
	h.call("tick", 3, 8)
	last = h.get("last")
	if "--fall" in OS.get_cmdline_user_args():
		await _dark_first()
		return
	_ok(str(h.call("wants")) == "last", "the board wants it: %s" % h.call("wants"))
	ranch.call("_place_player", h.call("_b", h.get("STAND")), 0.0)
	await physics_frame
	_ok(str(h.call("offer", player.global_position)) == "go tonight", "go tonight")
	h.call("use")
	await _till(func() -> bool: return int(last.get("state")) == 1, 20.0, films)
	var shift: Node3D = last.get("shift")
	var t0 := Time.get_ticks_msec()
	var secs := 0.0
	var shot := 0
	while int(last.get("state")) == 1 and secs < 200.0:
		var i := int(shift.get("turn"))
		if i >= 5:
			await _go(shift.call("_at", 0.0, 0.0, 61.6), 0.5, 14.0)
			secs += 1.0
			continue
		if bool(shift.get("_on")):
			await physics_frame
			secs += 1.0 / 60.0
			continue
		if not bool(shift.get("held")):
			var f: Node3D = shift.get("_friend")
			if not is_instance_valid(f) or f.global_position.z - 0.0 < float(shift.call("_z", i)) - 3.5:
				await physics_frame
				secs += 1.0 / 60.0
				continue
			await _go(f.global_position + Vector3(1.0, 0, 0.1), 0.5, 6.0)
			_ok(str(h.call("offer", player.global_position)).begins_with("take"), "%d: %s" % [i, h.call("offer", player.global_position)])
			h.call("use")
		await _go((shift.get("_mark") as Node3D).global_position, 0.4, 4.0)
		# Down when it will be there: tried on paper first, the way the eye does it.
		var w: Node3D = last.get("works")
		var waited := 0.0
		while not _lands(shift, w, i) and waited < 20.0:
			await physics_frame
			waited += 1.0 / 60.0
		h.call("use")
		secs += waited
		if out != "":
			preload("res://scenes/test/shot_image.gd").of(root).save_png("%s/belt_%d.png" % [out, shot])
			shot += 1
		_ok(not bool(shift.get("held")), "%d: set down after %.1f s" % [i, waited])
	_ok(int(shift.get("misses")) == 0 if is_instance_valid(shift) else true, "none missed")
	print("LNP belt %.0f s" % secs)
	await _till(func() -> bool: return int(last.get("state")) == 3, 40.0, films)
	_ok(int(last.get("state")) == 3, "run")
	var t := 0.0
	if slow:
		while int(last.get("caught")) == 0 and t < 12.0:
			await physics_frame
			t += 1.0 / 60.0
		_ok(int(last.get("caught")) == 1, "it gets you if you stand there")
		await _till(func() -> bool: return int(last.get("state")) == 3, 5.0, false)
	t = 0.0
	var works: Node3D = last.get("works")
	var closest := 99.0
	for p: Vector2 in [Vector2(9.2, 33.0), Vector2(9.2, 25.8), Vector2(3.0, 25.2), Vector2(2.5, 22.0), Vector2(2.5, 1.6)]:
		var to: Vector3 = works.call("at", p.x, 0.0, p.y)
		var left := 14.0
		while left > 0.0 and int(last.get("state")) == 3 and _flat(to) > 0.6:
			_walk(to)
			await physics_frame
			left -= 1.0 / 60.0
			t += 1.0 / 60.0
			closest = minf(closest, float(last.get("maw")) - (player.global_position.z - works.global_position.z))
	_stop()
	print("LNP out in %.1f s, it came within %.1f m, caught %d" % [t, closest, last.get("caught")])
	await _till(func() -> bool: return int(last.get("state")) == 4 and not Cinematic.is_playing(), 200.0, films)
	_after_it(story, works)
	print("LNP_DONE bad=%d" % bad)
	quit()


## Straight to it.
func _dark_first() -> void:
	await last.call("_dark", true, 0.1)
	last.call("comes_down")
	await _till(func() -> bool: return int(last.get("state")) == 4 and not Cinematic.is_playing(), 200.0, "--films" in OS.get_cmdline_user_args())
	for i in 90:
		await physics_frame
	_after_it(ranch.call("get_story"), null)
	print("LNP_DONE bad=%d" % bad)
	quit()


func _after_it(story: Object, works: Node3D) -> void:
	_ok(int(last.get("state")) == 4 and bool(story.call("has_flag", "heist_end")), "the end")
	_ok(works == null or not bool(works.get("inside")), "out of the works")
	_ok(is_equal_approx(float(player.get("speed_mult")), 1.0) and bool(player.get("sprint_on")), "your own pace")
	_ok(last.get("_bow") != null and (last.get("_bow") as Node3D).visible and (last.get("_mat") as Node3D).visible, "what stays")
	var mat: Vector3 = (last.get("_mat") as Node3D).global_position
	var house: Vector3 = (ranch.get_node(^"Buildings/Depot") as Node3D).global_position
	print("LNP jar %s, house %s, you %s, lost %d" % [mat, house, player.global_position, (last.call("lost") as Array).size()])
	h.call("tick", 0, 9)
	_ok(bool(story.call("has_mail", &"luna_order")), "a letter")
	_ok(str(h.call("wants")) in ["", "home"], "only houses to raise now: %s" % h.call("wants"))
	var clock: Object = ranch.get("_world")
	_ok(int(clock.call("phase")) == 0 or int(clock.call("phase")) == 1, "it is morning: %s" % clock.call("phase"))
	var fall: Node3D = last.get("_fall")
	var bits: Dictionary = fall.get("_bits")
	_ok(bits.keys().filter(func(k: Variant) -> bool: return k is not String and (bits[k] as Node3D).visible).is_empty() and bits.has("front"), "only the front (%d pieces gone)" % (bits.size() - 1))
	_ok((ranch.get_node(^"Buildings/Depot")).get_node_or_null(^"AcresSun") == null, "the sun is off its wall")
	_ok(not Cinematic.is_playing() and player.visible and bool(player.get("input_enabled")) if player.get("input_enabled") != null else true, "you have your legs back")
	print("LNP fall children %d" % fall.get_child_count())


## Would it be under there when press `i` comes down, set down now?
func _lands(shift: Node3D, w: Node3D, i: int) -> bool:
	var S: GDScript = load("res://world/last_shift.gd")
	var F: GDScript = load("res://world/rainbow_factory.gd")
	var now := float(w.get("_t"))
	var whole: float = float(F.BEAT) * 5.0
	var bite: float = ceilf((now - i * float(F.BEAT)) / whole + 0.0001) * whole + i * float(F.BEAT)
	var secs: float = (bite - now) / float(w.get("hurry"))
	return absf(float(S.gone_by(shift.call("thing", i), F.belt_at(bite) - F.belt_at(now), secs)) - float(S.MARK)) < (0.35 if shift.call("thing", i) == &"rock" else 0.62)


func _till(what: Callable, secs: float, films: bool) -> void:
	var t := 0.0
	while not bool(what.call()) and t < secs:
		if not films and Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await physics_frame
		t += 1.0 / 60.0


func _flat(to: Vector3) -> float:
	return Vector2(to.x - player.global_position.x, to.z - player.global_position.z).length()


func _go(to: Vector3, near: float, secs: float) -> void:
	var t := 0.0
	while t < secs and _flat(to) > near and int(last.get("state")) in [1, 3]:
		_walk(to)
		await physics_frame
		t += 1.0 / 60.0
	_stop()
	if t >= secs:
		print("LNP stuck at %s on the way to %s" % [player.global_position, to])


func _walk(to: Vector3) -> void:
	var d := ((to - player.global_position) * Vector3(1, 0, 1)).normalized()
	var cam := root.get_viewport().get_camera_3d()
	var f := (-cam.global_basis.z * Vector3(1, 0, 1)).normalized()
	var r := f.cross(Vector3.UP)
	_axis(&"move_right", &"move_left", d.dot(r))
	_axis(&"move_forward", &"move_back", d.dot(f))


func _stop() -> void:
	_axis(&"move_right", &"move_left", 0.0)
	_axis(&"move_forward", &"move_back", 0.0)


func _axis(pos: StringName, neg: StringName, k: float) -> void:
	for e: Array in [[pos, k], [neg, -k]]:
		if e[1] > 0.02:
			Input.action_press(e[0], e[1])
		else:
			Input.action_release(e[0])
