extends SceneTree
## THE BOAT TRIP played with real keys (world/beach_boat.gd).
##   -- --people [--as=good|bad|none|leave] [--twist=0..3] [--gone=rarity,applejack] [--heart] [--out=<abs>] [--every=0.4]    BOAT_PROBE_DONE
## good: goes for what is out there, hops, throws sandwiches, picks up who fell in. bad: steers at random, hops and throws at nothing.
## none: no key at all. leave: holds Esc half way. --heart: goes to feed him in the whale first.
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var beach: Node3D
var tale: Node3D
var boat: Node3D
var story: Object
var world: Object
var ev: Object
var out := ""
var every := 0.4
var fails := 0
var n := 0
var heart := false
var _held := {}


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("BOAT %s %s" % ["ok  " if ok else "_FAIL", what])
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
	var gone: Array = ["lyra"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--as="):
			how = a.substr(5)
		elif a.begins_with("--twist="):
			twist = a.substr(8).to_int()
		elif a.begins_with("--gone="):
			gone.append_array(Array(a.substr(7).split(",")))
		elif a.begins_with("--every="):
			every = a.substr(8).to_float()
		elif a.begins_with("--out=") and DisplayServer.get_name() != "headless":
			out = a.substr(6)
			DirAccess.make_dir_recursive_absolute(out)
		heart = heart or a == "--heart"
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
	story.call("set_var", ranch.DELIVERED_IDS_VAR, gone)
	world.call("set_elapsed", 1200.0 * 24 + 430.0)
	var today := int(world.call("cycle_index"))
	beach = ranch.call("tide_beach") if ranch.has_method("tide_beach") else ranch.find_child("TideBeach", true, false)
	tale = beach.get("story")
	boat = tale.get("boat")
	for f: String in ["beach_open", "beach_met", "beach_done", "beach_laid", "beach_lit", "beach_answer"]:
		story.call("set_flag", f)
	story.call("set_var", "beach_step", 7)
	story.call("set_var", "beach_day", today - 9)
	story.call("set_var", "beach_after_day", today - 3)
	story.call("set_var", "boat_n", twist)
	tale.call("tick", world.call("phase"), today)
	beach.call("_build")
	beach.call("step_in", true)
	ranch.call("_place_player", beach.call("at", 6.0, 20.0, 0.1), 0.0)
	await _wait(2.0)
	_film()
	# On her own hooves to the boat, by way of whoever waits there.
	var c: Vector2 = boat.LIES
	var to: Vector3 = beach.call("at", c.x - 2.6, c.y - 2.4)
	var t := 0.0
	while t < 14.0 and String(tale.call("offer", player.global_position)) != "the boat trip":
		var d := to - player.global_position
		rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-d.x, -d.z), 0.2)
		hold(&"move_forward", Vector2(d.x, d.z).length() > 0.4)
		await physics_frame
		t += 1.0 / 60.0
	hold(&"move_forward", false)
	await _wait(2.5)
	var word := String(tale.call("offer", player.global_position))
	_check(word == "the boat trip", "at the boat: '%s', %.1f m from it" % [word, (beach.call("here") as Vector2).distance_to(c)])
	print("BOAT waiting by it: ", (boat.get("_tellers") as Array).map(func(a: Node) -> String: return String(a.get("id"))))
	var bits0 := int(ranch.get("_economy").get("bits"))
	ev.press(&"interact")
	await _wait(0.1)
	ev.release(&"interact")
	t = 0.0
	while not bool(boat.get("on")) and t < 40.0:
		await process_frame
		t += root.get_process_delta_time()
	_check(bool(boat.get("on")), "off, %.1f s after E" % t)
	print("BOAT kind %d, aboard: %s, sea %.2f" % [boat.get("twist"), (boat.get("crew") as Array).map(func(c_: Dictionary) -> String: return String(c_.id)), (beach.get("tide") as Object).get("level")])
	for g: String in gone:
		_check(not (boat.get("crew") as Array).any(func(c_: Dictionary) -> bool: return String(c_.id) == g), "%s is not there" % g)
	await _sail(how)
	for a: StringName in _held.keys():
		hold(a, false)
	t = 0.0
	while bool(tale.get("_busy")) and t < 14.0:
		await _wait(0.1)
		t += 0.1
	_check(not bool(tale.get("_busy")) and not bool(boat.get("on")), "let go of after %.1f s" % t)
	await _wait(3.0)
	var q: Vector2 = beach.call("here")
	_check(q.distance_to(c) < 5.5 and player.is_physics_processing() and player.is_on_floor(), "beside the boat again: %s" % q)
	var tide: Object = beach.get("tide")
	_check(is_zero_approx(float(beach.get("night"))) and is_zero_approx(float(beach.get("chill"))) and float(tide.get("wall_h")) == 0.0 and not bool(tide.get("gentle")), "the evening is back, and the tide")
	_check(float(tide.get("level")) <= -0.7, "the sea is down again: %.2f" % float(tide.get("level")))
	_check(boat.get("_sea") == null and (boat.get("crew") as Array).is_empty() and (boat.get("_boat_there") as Node3D).visible, "all put away")
	var best := int(story.call("get_var", "boat_best", 0))
	if how == "leave":
		_check(best == 0 and int(story.call("get_var", "boat_paid", -1)) == -1, "nothing kept of half a trip")
	else:
		_check(int(story.call("get_var", "boat_paid", -1)) == today, "paid for today; best %d" % best)
	print("BOAT bits %s -> %s, heart %s" % [bits0, ranch.get("_economy").get("bits"), story.call("has_flag", "boat_heart")])
	_check(int(boat.call("today_is")) == int(boat.get("twist")), "the same kind of day still")
	# She can walk away from it.
	var from := player.global_position
	hold(&"move_back", true)
	await _wait(1.2)
	hold(&"move_back", false)
	_check(from.distance_to(player.global_position) > 1.5, "and walks off: %.1f m" % from.distance_to(player.global_position))
	print("BOAT fails=%d" % fails)
	print("BOAT_PROBE_DONE")
	if out != "":
		preload("res://scenes/test/shot_image.gd").of(root).save_jpg(out.path_join("end.jpg"), 0.86)
	quit()


func _tap(a: StringName, on: bool) -> void:
	hold(a, on and not bool(_held.get(a, false)))


func _sail(how: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var said := 0.0
	var random := 0.0
	var next := 0.0
	var worst := 0
	var slow: Array[String] = []
	var last := Time.get_ticks_usec()
	var high := 0.0
	var stuck := 0.0
	var most_stuck := 0.0
	var at := Vector2.INF
	var fell := 0
	var saved := 0
	var wet := 0
	var far_y := 0.0
	while bool(boat.get("on")) and not bool(boat.get("over")):
		await process_frame
		var now := Time.get_ticks_usec()
		if now - last > 80000 and slow.size() < 12:
			slow.append("%d ms at %.0f" % [(now - last) / 1000, boat.get("t")])
		worst = maxi(worst, (now - last) / 1000)
		last = now
		if not bool(boat.get("on")):
			break
		var t := float(boat.get("t"))
		var part := int(boat.get("part"))
		var p: Vector2 = boat.get("p")
		var f := float(boat.get("f"))
		var v := float(boat.get("v"))
		var up := float(boat.get("up"))
		high = maxf(high, up)
		var crew: Array = boat.get("crew")
		var in_it := crew.filter(func(c: Dictionary) -> bool: return bool(c.wet)).size()
		fell += maxi(0, in_it - wet)
		saved += maxi(0, wet - in_it)
		wet = in_it
		# Nowhere to be stuck: 3 s within 2 m of one place is stuck.
		if part == boat.SAIL:
			if at == Vector2.INF or p.distance_to(at) > 2.0:
				at = p
				stuck = 0.0
			stuck += root.get_process_delta_time()
			most_stuck = maxf(most_stuck, stuck)
			far_y = maxf(far_y, absf(float(boat.get("y"))))
		if how == "leave" and t > 40.0:
			ev.press(&"ui_cancel")
			await _wait(1.8)
			ev.release(&"ui_cancel")
			if bool(boat.get("on")):
				print("BOAT (Esc held 1.8 s did not end it; skipped by hand)")
				Cinematic.shared(self).skip()
			break
		if how in ["good", "leave"]:
			_well(part, p, f, v, up, crew)
		elif how == "bad":
			if t > next:
				next = t + rng.randf_range(0.2, 1.6)
				random = rng.randf_range(-1.6, 1.6)
			hold(&"move_left", random < -0.4)
			hold(&"move_right", random > 0.4)
			_tap(&"jump", rng.randf() < 0.02)
			_tap(&"interact", rng.randf() < 0.004)
		if t > said:
			said += 10.0
			var him: Dictionary = boat.get("him")
			print("BOAT  %3.0f s  part %d  at %.0f,%.0f  v %.1f y %.1f up %.1f  got %d hits %d tossed %d in the water %d  him %s  left %d sandwiches" % [t, part, p.x, p.y, v, boat.get("y"), up, boat.get("got"), boat.get("hits"), boat.get("tossed"), in_it, him.get("is"), boat.get("sandwiches")])
	print("BOAT slow frames: ", slow)
	_check(most_stuck < 3.0, "never stuck: longest in one place %.1f s" % most_stuck)
	_check(far_y < 7.0, "never off into the sky: %.1f" % far_y)
	print("BOAT RESULT as=%s kind=%d  %.0f s, got %d, hits %d, tossed %d, fell in %d, fished out %d, aboard %d, highest hop %.1f, longest frame %d ms" % [how, boat.get("twist"), boat.get("t"), boat.get("got"), boat.get("hits"), boat.get("tossed"), fell, saved, crew_dry(), high, worst])


func crew_dry() -> int:
	return int(boat.call("aboard"))


func _toward(p: Vector2, f: float, to: Vector2) -> void:
	var off := wrapf(atan2(to.x - p.x, to.y - p.y) - f, -PI, PI)
	hold(&"move_left", off > 0.08)
	hold(&"move_right", off < -0.08)


func _well(part: int, p: Vector2, f: float, v: float, up: float, crew: Array) -> void:
	var him: Dictionary = boat.get("him")
	var jump := false
	if part == boat.SAIL:
		var to := Vector2.INF
		var best := INF
		for c: Dictionary in crew:
			if bool(c.wet):
				var d := (c.p as Vector2).distance_to(p)
				if d < best:
					best = d
					to = c.p
		var fish := false
		if to == Vector2.INF:
			for r: Dictionary in boat.get("things"):
				if r.what == &"trunk":
					jump = jump or (r.p as Vector2).distance_to(p) < 6.0
					continue
				var d: Vector2 = (r.p as Vector2) - p
				var by: float = d.length() + 9.0 * absf(wrapf(atan2(d.x, d.y) - f, -PI, PI))
				if by < best:
					best = by
					to = r.p
					fish = r.what == &"fish"
		if heart and int(boat.get("sandwiches")) > 0 and not story.call("has_flag", "boat_heart"):
			to = boat.WHALE + Vector2(6.5, 0)
			fish = false
			_tap(&"interact", p.distance_to(boat.WHALE) < 13.0 and (boat.way(f) as Vector2).dot(boat.WHALE - p) < 0.0 and boat.get("bait") == Vector2.INF)
		if to != Vector2.INF:
			# Round a stone, not through it.
			var way := (to - p).normalized()
			for r: Vector4 in boat.ROCKS:
				var d := Vector2(r.x, r.y) - p
				if d.dot(way) > 0.0 and d.dot(way) < 16.0 and absf(d.cross(way)) < r.z + 2.4 and d.length() < to.distance_to(p):
					to = Vector2(r.x, r.y) + Vector2(-way.y, way.x) * (r.z + 5.0) * (1.0 if d.cross(way) > 0.0 else -1.0)
					fish = false
			_toward(p, f, to)
			jump = jump or fish and to.distance_to(p) < 3.4 + v * 0.35
		if him.is == &"rise" and (him.p as Vector2).distance_to(p) < 9.0:
			jump = float(him.t) < 0.35
		if not heart:
			_tap(&"interact", (him.is == &"hunt" and (him.p as Vector2).distance_to(p) < 16.0 or him.is == &"beside") and int(boat.get("sandwiches")) > 0 and boat.get("bait") == Vector2.INF)
	elif part == boat.SURF:
		var x: float = boat.good_line(p.y - 10.0)
		for c: Dictionary in crew:
			if bool(c.wet):
				x = (c.p as Vector2).x
		hold(&"move_left", p.x > x + 0.5)
		hold(&"move_right", p.x < x - 0.5)
		var coil: Node3D = boat.get("_coil")
		jump = coil.visible and p.y - (coil.get_meta(&"at") as Vector2).y < 4.4
	else:
		hold(&"move_left", false)
		hold(&"move_right", false)
	_tap(&"jump", jump and up <= 0.0)
