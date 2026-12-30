extends SceneTree
## ZAP APPLES played with real keys (world/everfree_zap.gd).
##   -- --people [--as=good|wary|bad|leave|sold] [--twist=0..3] [--out=<abs>] [--every=0.5]    ZAP_PROBE_DONE
## wary: as good, and when the big one growls she turns and runs back toward the basket till it is well behind her.
## good: the nearest rainbow, back when four are on her, the pot when one is up. bad: wanders at a run, looks the wrong way,
## bucks late, forgets the pot. leave: walks out of the wood half way with apples on her back. sold: the wood is empty.
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var deep: Node3D
var tale: Node3D
var zap: Node3D
var story: Object
var world: Object
var ev: Object
var out := ""
var every := 0.5
var fails := 0
var n := 0
var _held := {}


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("ZAP %s %s" % ["ok  " if ok else "_FAIL", what])
	fails += 0 if ok else 1


func _wait(secs: float) -> void:
	await create_timer(secs).timeout


func hold(a: StringName, on: bool) -> void:
	if bool(_held.get(a, false)) != on:
		_held[a] = on
		if on:
			ev.press(a)
		else:
			ev.release(a)


func _press(a: StringName) -> void:
	ev.press(a)
	await _wait(0.1)
	ev.release(a)
	await _wait(0.06)


func _look(to: Vector3, k := 0.16) -> void:
	var d := to - player.global_position
	rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-d.x, -d.z), k)


func _flat(p: Vector3) -> float:
	return Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()


func _film() -> void:
	while out != "":
		await _wait(every)
		var img: Image = preload("res://scenes/test/shot_image.gd").of(root)
		if img != null:
			img.resize(960, 540, Image.INTERPOLATE_BILINEAR)
			img.save_jpg(out.path_join("f_%04d.jpg" % n), 0.88)
			n += 1


func _run() -> void:
	var how := "good"
	var twist := 0
	wary = "--as=wary" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--as="):
			how = a.substr(5)
		elif a.begins_with("--twist="):
			twist = a.substr(8).to_int()
		elif a.begins_with("--every="):
			every = a.substr(8).to_float()
		elif a.begins_with("--out=") and DisplayServer.get_name() != "headless":
			out = a.substr(6)
			DirAccess.make_dir_recursive_absolute(out)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	player = ranch.get("player")
	rig = ranch.get("_rig")
	ev = load("res://test_input/real_input.gd")
	world = ranch.get("_world")
	story = ranch.call("get_story")
	world.call("set_elapsed", 1200.0 * 14 + 430.0)
	var today := int(world.call("cycle_index"))
	for f: String in ["wood_met", "wood_found", "wood_splinter", "wood_counted", "wood_sold" if how == "sold" else "wood_kept"]:
		story.call("set_flag", f)
	story.call("set_var", "wood_day", today - 4)
	story.call("set_var", "wood_zap_n", twist)
	story.call("set_var", "wood_zap_best", 3 if twist > 0 else 0)
	deep = ranch.call("deep_everfree") if ranch.has_method("deep_everfree") else ranch.get("_deep")
	tale = deep.get("story")
	zap = tale.get("zap")
	tale.call("tick", 1, today)
	deep.call("_build")
	deep.set("inside", true)
	(deep.get("rnl") as Node3D).visible = false
	if ranch.has_method("in_the_wood"):
		ranch.call("in_the_wood", true)
	ranch.call("_place_player", deep.call("at", 0.0, 2.0, 0.2), PI)
	var t := 0.0
	while not bool(zap.call("done_laying")) and t < 60.0:
		await _wait(0.2)
		t += 0.2
	_check(bool(zap.call("done_laying")), "laid out after %.1f s" % t)
	await _wait(2.0)
	_film()
	print("ZAP host %s, today %d, open %s, n %s" % [zap.get("host"), zap.call("today_is"), zap.call("open"), story.call("get_var", "wood_zap_n", -1)])
	await _go((zap.get("basket") as Node3D).global_position + Vector3(0.6, 0, -1.4), 0.5, 12.0)
	var c := zap.get("basket") as Node3D
	print("ZAP %.1f m from the basket, film %s, tale busy %s, talking %s" % [player.global_position.distance_to(c.global_position), Cinematic.is_playing(), tale.get("_busy"), ranch.get("people").call("is_talking")])
	_check(String(zap.call("offer", player.global_position)) == "pick zap apples", "at the basket: '%s'" % zap.call("offer", player.global_position))
	await _press(&"interact")
	_check(int(zap.get("state")) == 1 and int(zap.get("twist")) == (0 if how == "sold" else twist), "begun, day kind %d" % zap.get("twist"))
	if how == "leave":
		await _play(true, 34.0)
		# Out by the way she came, whatever is on her back.
		hold(&"move_forward", false)
		var before := int(zap.get("count"))
		await _go(deep.call("at", 0.0, 1.0), 1.0, 25.0)
		await _go(deep.call("at", 0.0, -2.0), 1.0, 8.0)
		var foot: Vector3 = (deep.get("MOUTH") as Vector3) + (deep.get("AWAY") as Vector3)
		for q: Vector2 in [Vector2(16, 25), Vector2(16, 23), Vector2(14.8, 19), Vector2(11, 15.8), Vector2(8, 14), Vector2(5, 12.2)]:
			_stuck = 0.0
			var there := await _go(foot + Vector3(q.x, 0, q.y), 0.9, 6.0)
			print("ZAP  the tunnel %s: %s, she is at %s" % [q, there, player.global_position - foot])
			if not bool(deep.get("inside")):
				break
		await _wait(1.0)
		_check(not bool(deep.get("inside")), "out of the wood")
		_check(int(zap.get("state")) == 0 and zap.get("_pack") == null and tale.get("tune") == &"", "over, basket and pot off her (had %d in)" % before)
	else:
		await _play(how in ["good", "wary", "sold"], 125.0)
		hold(&"move_forward", false)
		await _wait(1.0)
		_check(int(zap.get("state")) == 0, "it ended by itself")
	print("ZAP in the basket %d, best %s, bits paid day %s" % [zap.get("count"), story.call("get_var", "wood_zap_best", 0), story.call("get_var", "wood_zap_paid", -1)])
	if how != "bad":
		_check(int(zap.get("count")) >= (1 if how == "leave" else 4), "a pony who can got some")
	_check(player.is_physics_processing(), "she is her own again")
	_check((tale.get("wolves") as Array).all(func(w: Node3D) -> bool: return not bool(w.get("hears"))), "no wolf listens any more")
	_check(zap.get("giant") == null and zap.get("struck") == null, "neither of the odd ones is left")
	if how == "good":
		# Again, the same day: the same kind of day, and less for it.
		await _wait(5.0)
		_check(int(zap.call("today_is")) == twist, "the same kind of day still")
		await _go((zap.get("basket") as Node3D).global_position + Vector3(0.6, 0, -1.4), 0.5, 25.0)
		await _press(&"interact")
		_check(int(zap.get("state")) == 1, "again at once")
		await _wait(9.5)
		await _go((zap.get("basket") as Node3D).global_position + Vector3(0.6, 0, -1.4), 0.5, 12.0)
		_check(String(zap.call("offer", player.global_position)) == "call it a day", "a way out at the basket: '%s'" % zap.call("offer", player.global_position))
		await _press(&"interact")
		_check(int(zap.get("state")) == 0, "called a day")
		# The gray one.
		var g: Node3D = zap.get("_gray")
		await _go(g.global_position, 1.2, 30.0)
		_check(String(zap.call("offer", player.global_position)) == "pick it up", "the gray one: '%s', %.1f m" % [zap.call("offer", player.global_position), _flat(g.global_position)])
		await _press(&"interact")
		await _wait(5.0)
		_check(story.call("has_flag", "wood_zap_gray") and not bool(zap.get("busy")) and is_zero_approx(float(deep.get("gloom"))), "gone, and the color back")
	# As a save has it: numbers and nothing else.
	for k: String in ["wood_zap_n", "wood_zap_day", "wood_zap_best", "wood_zap_in"]:
		_check(typeof(story.call("get_var", k, 0)) == TYPE_INT, "%s = %s" % [k, story.call("get_var", k, 0)])
	print("ZAP fails=%d" % fails)
	print("ZAP_PROBE_DONE")
	if out != "":
		preload("res://scenes/test/shot_image.gd").of(root).save_jpg(out.path_join("end.jpg"), 0.86)
	quit()


## On her own hooves, round whatever is in the way.
func _go(to: Vector3, near: float, limit: float) -> bool:
	var t := 0.0
	hold(&"move_forward", true)
	# (Through the middle of the tunnel she is 900 m away from where she was going.)
	while t < limit and _flat(to) > near and _flat(to) < 400.0:
		_step_to(to)
		await physics_frame
		t += 1.0 / 60.0
	hold(&"move_forward", false)
	return t < limit


var wary := false
var _off := false
var _stuck := 0.0
var _side := 1.0
var _last := Vector3.ZERO
func _step_to(to: Vector3) -> void:
	var moved := player.global_position.distance_to(_last)
	_last = player.global_position
	_stuck = _stuck + 1.0 / 60.0 if moved < 0.02 else maxf(0.0, _stuck - 0.5 / 60.0)
	# Along the way, if it is a long way off: the banks are steep.
	var o: Vector3 = deep.get("o")
	var z := player.global_position.z - o.z
	var tz := to.z - o.z
	if absf(tz - z) > 7.0 and z > 1.0:
		var s: float = tale.call("_s_at", z + 6.0 * signf(tz - z))
		to = tale.call("along", s)
	if _stuck > 0.35:
		var d := (to - player.global_position).rotated(Vector3.UP, 1.3 * _side)
		to = player.global_position + d
		if _stuck > 1.3:
			_side = -_side
			_stuck = 0.0
	_look(to, 0.25)


func _play(well: bool, limit: float) -> void:
	var t := 0.0
	var pot := 0.0
	var caught := 0
	var was_busy := false
	var said := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var wander := player.global_position
	var bucks := 0
	while t < limit and int(zap.get("state")) == 1:
		await physics_frame
		t += 1.0 / 60.0
		if bool(tale.get("_busy")):
			if not was_busy:
				caught += 1
			was_busy = true
			continue
		was_busy = false
		var word := String(zap.call("offer", player.global_position))
		var to := wander
		if well:
			var best := INF
			for r: Dictionary in zap.get("trees"):
				if int(r.s) == 2 and _flat(r.at) < best and float(r.t) > _flat(r.at) / 5.5:
					best = _flat(r.at)
					to = r.at
			var st: Node3D = zap.get("struck")
			if st != null and _flat(st.global_position) < 22.0:
				to = st.global_position
				player.set("sprint_on", true)
			else:
				player.set("sprint_on", false)
			if int(zap.get("on_you")) >= 4 and (best > 14.0 or int(zap.get("on_you")) >= 8 or float(zap.get("left")) < 22.0) or best == INF and int(zap.get("on_you")) > 0:
				to = (zap.get("basket") as Node3D).global_position
			elif best == INF and st == null:
				to = deep.call("at", -3.0, 30.0)
			var g: Node3D = zap.get("giant")
			if wary and g != null:
				# (What a player goes by: the growl, and how near it is.)
				if float(zap.get("_big_growl")) > 0.0:
					_off = true
				elif _flat(g.global_position) > 14.0 or float(zap.get("_big_deaf")) > 0.0:
					_off = false
				if _off:
					var clear_of := player.global_position - g.global_position
					to = basket_or(clear_of)
			if int(zap.get("twist")) == 1 and player.is_on_floor():
				await _press(&"jump")
				t += 0.16
			pot -= 1.0 / 60.0
			if word == "bang the pot" and pot <= 0.0 or word == "buck it":
				pot = 1.0
				bucks += int(word == "buck it")
				await _press(&"interact")
				t += 0.16
				continue
		else:
			if _flat(wander) < 2.5 or rng.randf() < 0.002:
				wander = deep.call("at", rng.randf_range(-6, 6), rng.randf_range(8, 60))
			player.set("sprint_on", rng.randf() < 0.5)
			if word == "buck it" and rng.randf() < 0.05:
				bucks += 1
				await _press(&"interact")
				continue
			if rng.randf() < 0.004:
				rig.global_rotation.y += rng.randf_range(-2.5, 2.5)
		hold(&"move_forward", _flat(to) > (1.9 if to != wander else 0.8))
		_step_to(to)
		if t > said:
			said += 10.0
			var o: Vector3 = deep.get("o")
			print("ZAP  %3.0f s at (%.0f, %.0f) y %.1f  in %d on her %d  up %d  '%s'" % [t, player.global_position.x - o.x, player.global_position.z - o.z, player.global_position.y - o.y - float(deep.call("h", player.global_position.x - o.x, player.global_position.z - o.z)),
				zap.get("count"), zap.get("on_you"), (tale.get("wolves") as Array).filter(func(w: Node3D) -> bool: return int(w.get("state")) in [1, 2]).size(), word])
	hold(&"move_forward", false)
	player.set("sprint_on", false)
	print("ZAP played %.0f s: bucks %d, caught %d, in the basket %d" % [t, bucks, caught, zap.get("count")])


## Back to the light if it is not standing in the way; else on past it, away.
func basket_or(away: Vector3) -> Vector3:
	var b := (zap.get("basket") as Node3D).global_position
	return b if (b - player.global_position).dot(away) > 0.0 or player.global_position.z - (deep.get("o") as Vector3).z > 60.0 else player.global_position + away.normalized() * 12.0
