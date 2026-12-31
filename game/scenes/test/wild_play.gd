extends SceneTree
## THE FOUR NEW THINGS OF 12-30 IN THE BEACH, THE CAVES AND THE WOOD, played with real keys.
##   -- --people --what=hydra|roll|turtles|organ [--as=good|bad|leave] [--twist=0..2] [--gone=maudpie,...] [--out=<abs>] [--every=0.5]
##   --skip: every film is skipped 0.6 s in.   --away=<secs>: that long into it she is out of the place altogether.   --what=meets: who is
##   met on the way into the wood, two days running.
##                                                                                                     WILD_PLAY_DONE
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var place: Node3D
var tale: Node3D
var it: Node3D
var story: Object
var world: Object
var ev: Object
var out := ""
var every := 0.5
var fails := 0
var n := 0
var _held := {}
var worst := 0.0
var own: Array[int] = []


func _initialize() -> void:
	_run.call_deferred()


func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k):
			return a.substr(k.length() + 3)
	return d


func _check(ok: bool, what: String) -> void:
	print("WILD %s %s" % ["ok  " if ok else "_FAIL", what])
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


func _film() -> void:
	while out != "":
		await _wait(every)
		var img: Image = preload("res://scenes/test/shot_image.gd").of(root)
		if img != null:
			img.resize(960, 540, Image.INTERPOLATE_BILINEAR)
			img.save_jpg(out.path_join("f_%04d.jpg" % n), 0.88)
			n += 1


func _here() -> Vector2:
	var l: Vector3 = place.call("local", player.global_position) if place.has_method("local") else player.global_position - (place.get("o") as Vector3)
	return Vector2(l.x, l.z)


func _look(to: Vector3, k := 0.22) -> void:
	var d := to - player.global_position
	if Vector2(d.x, d.z).length() > 0.05:
		rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-d.x, -d.z), k)


func _flat(p: Vector3) -> float:
	return Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()


func _go(to: Vector3, near: float, limit: float) -> bool:
	var t := 0.0
	hold(&"move_forward", true)
	while t < limit and _flat(to) > near:
		_look(to)
		await physics_frame
		t += 1.0 / 60.0
	hold(&"move_forward", false)
	if t >= limit:
		for i in player.get_slide_collision_count():
			print("WILD   on the way to %s, at %s, against %s of layer %d, %s" % [(to - (place.get("o") as Vector3)).round(), _here(), (player.get_slide_collision(i).get_position() - (place.get("o") as Vector3)), (player.get_slide_collision(i).get_collider() as CollisionObject3D).collision_layer, (player.get_slide_collision(i).get_collider() as Node).get_path()])
	return t < limit


func _run() -> void:
	var what := _arg("what", "hydra")
	var how := _arg("as", "good")
	var twist := _arg("twist", "0").to_int()
	every = _arg("every", "0.5").to_float()
	out = _arg("out", "") if DisplayServer.get_name() != "headless" else ""
	if out != "":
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
	story.call("set_var", ranch.DELIVERED_IDS_VAR, Array(_arg("gone", "").split(",", false)))
	world.call("set_elapsed", 1200.0 * 14 + 430.0)
	var today := int(world.call("cycle_index"))
	var words := ""
	var at := Vector2.ZERO
	match what:
		"turtles":
			place = ranch.call("tide_beach")
			for f: String in ["beach_open", "beach_met", "beach_done", "beach_laid", "beach_hers", "beach_lit", "beach_answer"]:
				story.call("set_flag", f)
			story.call("set_var", "beach_step", 7)
			story.call("set_var", "beach_day", today - 8)
			story.call("set_var", "beach_after_day", today - 4)
			story.call("set_var", "beach_turtle_n", twist)
			tale = place.get("story")
			it = tale.get("turtles")
			words = "tap on an egg"
			at = Vector2(0, 10)
		"roll":
			place = ranch.call("crystal_caves")
			for f: String in ["caves_met", "caves_found", "caves_dark", "caves_early"]:
				story.call("set_flag", f)
			story.call("set_var", "caves_step", ((place.get("light") as Node).STEPS as Array).size())
			story.call("set_var", "caves_day", today - 8)
			story.call("set_var", "caves_roll_n", twist)
			tale = place.get("story")
			it = tale.get("roll")
			words = "give it a push"
			at = Vector2(0, 183)
		_:
			place = ranch.call("deep_everfree")
			for f: String in ["wood_met", "wood_found", "wood_kept", "wood_splinter", "wood_counted"]:
				story.call("set_flag", f)
			story.call("set_var", "wood_day", today - 4)
			story.call("set_var", "wood_%s_n" % what, twist)
			tale = place.get("story")
			it = tale.get(what)
			words = "take the frogs home" if what == "hydra" else "open it"
			at = Vector2(5, 58) if what == "hydra" else Vector2(-2, 148)
	if what == "meets":
		it = tale.get("meets")
		at = Vector2(0, 12)
	tale.call("tick", 1, today)
	place.call("_build")
	if place.has_method("step_in"):
		place.call("step_in", true)
	else:
		place.set("inside", true)
		(place.get("rnl") as Node3D).visible = false
		ranch.call("in_the_wood", true)
	ranch.call("_place_player", place.call("at", at.x, at.y, 0.2), PI)
	var t := 0.0
	if what == "meets":
		while not bool(it.get("_up")) and t < 60.0:
			await _wait(0.2)
			t += 0.2
		_film()
		await _meets(today)
		if out != "":
			preload("res://scenes/test/shot_image.gd").of(root).save_jpg(out.path_join("end.jpg"), 0.86)
		print("WILD_PLAY_DONE")
		quit()
		return
	while not (bool(it.call("done_laying")) if it.has_method("done_laying") else bool(it.get("_laid"))) and t < 60.0:
		await _wait(0.2)
		t += 0.2
	await _wait(3.0)
	_check(t < 60.0, "laid out after %.1f s; somepony there: %s" % [t, it.get("host") if what != "roll" else ""])
	_film()
	_pace()
	var spot: Vector2 = {"hydra": Vector2(4.4, 65.4), "roll": Vector2(4.8, 178.6), "turtles": Vector2(-5.0, 20.5)}.get(what, Vector2(-2.0, 158.0))
	if what == "organ":
		spot = it.get("HATCH")
	await _go(place.call("at", spot.x, spot.y), {"roll": 3.0, "organ": 0.6}.get(what, 2.2), 14.0)
	await _wait(0.5)
	var word := String(tale.call("offer", player.global_position))
	if what == "organ":
		_check(int(it.get("state")) == 1, "the floor opens (state %s)" % it.get("state"))
	else:
		_check(word == words, "E says '%s' at %s" % [word, _here().round()])
	var bits := int(ranch.get("_economy").get("bits"))
	if _arg("timed", "") != "":
		# What starting it costs, by itself; and what this machine is worth just now.
		var from := Time.get_ticks_usec()
		var x := 0.0
		for i in 100000:
			x += sin(float(i))
		var mill := Time.get_ticks_usec() - from
		from = Time.get_ticks_usec()
		it.call({"hydra": "begin", "roll": "go", "turtles": "begin", "organ": "_drop"}[what])
		print("WILD starting it: %.1f ms (100 000 sines here: %.1f ms)" % [(Time.get_ticks_usec() - from) / 1000.0, mill / 1000.0])
		print("WILD_PLAY_DONE")
		quit()
		return
	if "--skip" in OS.get_cmdline_user_args():
		_skips()
	if _arg("away", "") != "":
		_goes(_arg("away", "6").to_float())
	if what != "organ":
		await _press(&"interact")
	match what:
		"hydra":
			await _hydra(how)
		"roll":
			await _roll(how)
		"turtles":
			await _turtles(how)
		"organ":
			await _organ(how)
	for a: StringName in _held.keys():
		hold(a, false)
	await _wait(1.5)
	_check(int(it.get("state")) == 0 or what == "organ", "it is over (state %s), bits +%d" % [it.get("state"), int(ranch.get("_economy").get("bits")) - bits])
	_check(player.is_physics_processing() and player.get("carried") == Vector3.INF, "she is her own again, at %s" % _here().round())
	_check((player.get("visuals") as Node3D).scale.is_equal_approx(Vector3.ONE), "and her own shape")
	own.sort()
	if not own.is_empty():
		print("WILD its own script a frame: middle %.2f ms, longest %.2f ms" % [own[own.size() / 2] / 1000.0, own[-1] / 1000.0])
	print("WILD worst frame of ours %.1f ms; fails=%d" % [worst, fails])
	print("WILD_PLAY_DONE")
	if out != "":
		preload("res://scenes/test/shot_image.gd").of(root).save_jpg(out.path_join("end.jpg"), 0.86)
	quit()


## The longest frame of script while it is on.
func _pace() -> void:
	var k := 0
	while true:
		await process_frame
		k += 1
		if k % 15 == 0 and int(it.get("state")) != 0:
			# (What the piece itself costs, on whatever machine this is.)
			var from := Time.get_ticks_usec()
			it.call("_process", 0.0)
			own.append(Time.get_ticks_usec() - from)
		var ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		if ms > worst:
			worst = ms
			if ms > 25.0:
				print("WILD   a frame of %.0f ms at %s, state %s" % [ms, _here().round(), it.get("state")])


func _hydra(how: String) -> void:
	await _wait(0.4)
	_check(int(it.get("state")) == 1, "the frogs are on her back, day kind %d" % it.get("twist"))
	var t := 0.0
	var o: Vector3 = place.get("o")
	while int(it.get("state")) == 1 and t < 120.0:
		var best := {}
		for c: Dictionary in it.get("_caps"):
			if not c.in and (best.is_empty() or _flat(c.at) < _flat(best.at)) and ((it.get("_caps") as Array).find(c) < 7 or int(it.get("on_you")) == 1):
				best = c
		if best.is_empty():
			break
		_look(best.at)
		hold(&"move_forward", true)
		var stuck := Vector2(player.velocity.x, player.velocity.z).length() < 0.4
		if stuck and int(t * 60.0) % 40 == 0:
			await _press(&"jump")
		await physics_frame
		t += 1.0 / 60.0
		if how == "leave" and t > 8.0:
			break
	hold(&"move_forward", false)
	print("WILD frogs down after %.0f s, on her %d" % [t, it.get("on_you")])
	if how == "leave":
		await _go(place.call("at", -5.0, 40.0), 2.0, 20.0)
		return
	t = 0.0
	while int(it.get("state")) == 2 and t < 30.0:
		await process_frame
		t += root.get_process_delta_time()
	_check(int(it.get("state")) == 3, "up after %.1f s of film; at %s" % [t, _here().round()])
	for f: Array in [["front of a head to her", (it.get("heads") as Array)[0].n]]:
		var h: Node3D = f[1]
		var d := (player.global_position - h.global_position).normalized()
		print("WILD   %s: %.2f, %.1f m up, %.0f m off" % [f[0], h.global_basis.z.normalized().dot(d), h.global_position.y - player.global_position.y, _flat(h.global_position)])
	t = 0.0
	var said := 0.0
	while int(it.get("state")) == 3 and t < 90.0:
		var q := _here()
		var to: Vector3 = tale.call("along", float(tale.call("_s_at", q.y + 5.0)))
		# (Wide of the big caps, on the dry side.)
		if q.y < 84.0:
			to = place.call("at", 2.6, q.y + 5.0)
		# Before the boards she turns aside to the columns.
		if q.y > 97.0:
			to = place.call("at", 3.4, 111.0)
		if q.y > 108.5 and absf(q.x - 3.4) < 3.0 or q.y > 110.5:
			to = Vector3(o.x + 2.0, player.global_position.y, o.z + 134.0)
			for c: Dictionary in it.get("pillars"):
				if (c.at as Vector3).z > player.global_position.z + (1.9 if player.is_on_floor() else 0.4) and float(c.t) < 0.0:
					to = c.at
					break
			if how == "bad" and t < 40.0:
				to = Vector3(o.x + 9.0, player.global_position.y, o.z + 121.0)
		# A shadow where she is going: round it.
		if how != "bad" and q.y < 107.0:
			for m: MeshInstance3D in it.get("_mark"):
				var d := m.global_position - player.global_position
				if m.visible and d.z > -1.0 and d.z < 9.0 and absf(d.x) < 2.6:
					to = player.global_position + Vector3(4.0 * (-1.0 if d.x > 0.0 and q.x > -1.0 or q.x > 5.0 else 1.0), 0, 5.0)
		_look(to, 0.3)
		hold(&"move_forward", true)
		if q.y > 109.7 and player.is_on_floor() and _flat(to) > 1.0:
			ev.press(&"jump")
		else:
			ev.release(&"jump")
		if t >= said:
			said += 2.0
			print("WILD   %4.1f s she %s y %.1f, it %.0f, hits %d, tossed %.1f" % [t, q.round(), player.global_position.y - o.y, (it.get("_at") as Vector3).z - o.z, it.get("hits"), it.get("_tossed")])
		await physics_frame
		t += 1.0 / 60.0
	ev.release(&"jump")
	_check(_here().y > 129.0, "over the gorge in %.1f s, hits %d" % [it.get("t_run"), it.get("hits")])
	hold(&"move_forward", false)
	for i in 4:
		await _wait(0.9)
		print("WILD   the lens is %.1f m off, looking %.0f deg down" % [rig.call("get_camera_distance"), -rad_to_deg(asin(clampf(-root.get_camera_3d().global_basis.z.y, -1.0, 1.0)))])
	await _wait(5.0)


func _roll(how: String) -> void:
	var t := 0.0
	while int(it.get("state")) == 1 and t < 30.0:
		await process_frame
		t += root.get_process_delta_time()
	_check(int(it.get("state")) == 2, "it rolls after %.1f s of film; she is at %s" % [t, _here().round()])
	t = 0.0
	var said := 0.0
	var front := {"n": 0, "full": 0, "seen": 0, "back": 1.0, "near": 99.0, "jump": 0.0, "z1": 0.0, "at": Vector3.ZERO}
	while int(it.get("state")) == 2 and t < 90.0:
		var q := _here()
		var her := float(it.call("s_of", q))
		var a: Vector2 = it.call("along", her + 4.0)
		var end := her > float(it.get("_long")) - 3.0
		if end:
			a = Vector2(3.4, 20.0)
		_look(place.call("at", a.x, a.y), 0.3)
		hold(&"move_forward", not (how == "bad" and t > 9.0) and not (end and q.y < 22.0))
		var lens := root.get_viewport().get_camera_3d()
		if lens != null and lens == it.get("_front"):
			var ball := it.get("ball") as Node3D
			var v := player.velocity.normalized()
			var ray := PhysicsRayQueryParameters3D.create(lens.global_position, ball.global_position, CollisionLayers.TERRAIN)
			front.n += 1
			front.back = minf(front.back, v.dot(((place.call("at", a.x, a.y) as Vector3) - player.global_position).normalized()))
			front.near = minf(front.near, lens.global_position.distance_to(player.global_position))
			if float(it.get("_front_k")) > 0.95:
				front.full += 1
				front.seen += 1 if lens.is_position_in_frustum(ball.global_position) and lens.is_position_in_frustum(player.global_position) and player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty() else 0
			front.z1 = q.y
			front.jump = maxf(front.jump, lens.global_position.distance_to(front.at) if front.n > 1 else 0.0)
			front.at = lens.global_position
		if t >= said:
			said += 3.0
			if Vector2(player.velocity.x, player.velocity.z).length() < 1.0:
				for i in player.get_slide_collision_count():
					var c := player.get_slide_collision(i)
					print("WILD   against %s at %s" % [(c.get_collider() as Node).get_path(), c.get_position() - (place.get("o") as Vector3)])
			print("WILD   %4.1f s she %s, ahead %.1f m, its speed %.1f, passed %s flat %.1f" % [t, q.round(), her - float(it.get("_s")), it.get("speed"), it.get("passed"), it.get("flat")])
		await physics_frame
		t += 1.0 / 60.0
	hold(&"move_forward", false)
	print("WILD the lens before her: %s; the rig has it back: %s" % [front, root.get_viewport().get_camera_3d() != it.get("_front")])
	print("WILD ended after %.1f s, passed %s" % [t, it.get("passed")])
	t = 0.0
	while int(it.get("state")) != 0 and t < 25.0:
		await process_frame
		t += root.get_process_delta_time()
	print("WILD the end took %.1f s; Maud %s, pebble %s, halves %d" % [t, it.get("maud") != null, it.get("_boulder") != null, (it.get("_halves") as Array).size()])
	await _wait(2.5)


func _turtles(how: String) -> void:
	await _wait(0.4)
	_check(int(it.get("state")) == 1, "begun, day kind %d" % it.get("twist"))
	var t := 0.0
	var said := 0.0
	var facing := false
	while int(it.get("state")) == 1 and t < 150.0:
		var to := Vector3.INF
		var best := INF
		if how == "good":
			for g_: Dictionary in it.get("gulls"):
				var d := _flat((g_.n as Node3D).global_position)
				if (String(g_.s) == "down" or String(g_.s) == "up" and int(g_.who) >= 0) and d < best:
					best = d
					to = (g_.n as Node3D).global_position
			for u: Dictionary in it.get("turtles"):
				if int(u.s) == 3 and _flat((u.n as Node3D).global_position) < best:
					best = _flat((u.n as Node3D).global_position)
					to = (u.n as Node3D).global_position
		for u: Dictionary in it.get("turtles"):
			if int(u.s) == 1 and not facing and float(u.t) > 2.0:
				facing = true
				var w := Vector2(sin(float(u.way)), cos(float(u.way)))
				var dir: Vector3 = place.call("at", w.x, 30.0 + w.y) - place.call("at", 0.0, 30.0)
				_check((u.n as Node3D).global_basis.z.normalized().dot((dir * Vector3(1, 0, 1)).normalized()) > 0.8, "a turtle goes nose first")
		hold(&"move_forward", to != Vector3.INF and best > 0.7)
		if to != Vector3.INF:
			_look(to, 0.3)
			if best < 2.4 and (it.get("gulls") as Array).any(func(g_: Dictionary) -> bool: return String(g_.s) == "up" and int(g_.who) >= 0):
				ev.press(&"jump")
			else:
				ev.release(&"jump")
		if t >= said:
			said += 10.0
			print("WILD   %3.0f s home %d lost %d; gulls %s" % [t, it.get("home"), it.get("lost"), (it.get("gulls") as Array).map(func(g_: Dictionary) -> String: return String(g_.s))])
		await physics_frame
		t += 1.0 / 60.0
	ev.release(&"jump")
	hold(&"move_forward", false)
	print("WILD turtles: %d home, %d lost, %.0f s" % [it.get("home"), it.get("lost"), t])
	t = 0.0
	while int(it.get("state")) == 2 and t < 60.0:
		await process_frame
		t += root.get_process_delta_time()
	print("WILD the thirteenth took %.0f s, flag %s" % [t, story.call("has_flag", "beach_turtle_sun")])


func _organ(_how: String) -> void:
	var lens := 0.0
	var seen := {"n": 0, "room": 0, "organ": 0, "keys": 0, "you": 0, "down": 0.0}
	var since := 0.0
	var t := 0.0
	var said := 0.0
	while int(it.get("state")) != 0 and t < 120.0:
		if t >= said:
			said += 4.0
			print("WILD   %3.0f s state %s, she %s" % [t, it.get("state"), player.global_position - (it.get("room_at") as Vector3)])
		if int(it.get("state")) > 1 and not Cinematic.is_playing():
			lens = maxf(lens, absf(root.get_viewport().get_camera_3d().global_position.y - player.global_position.y)) if since > 0.3 else lens
			since += 1.0 / 60.0
		else:
			since = 0.0
		var to: Vector3 = it.call("wants") if it.has_method("wants") else Vector3.INF
		var at_it := int(it.get("state")) >= 4
		if not at_it:
			hold(&"move_forward", to != Vector3.INF and _flat(to) > 0.8)
			if to != Vector3.INF:
				_look(to, 0.3)
		else:
			# At the keys whoever plays has been shown the organ, looks straight up the hall and goes to and fro.
			var r_: Vector3 = it.get("room_at")
			_look(player.global_position + Vector3(0, 0, 10.0) if _how != "bad" else r_ + Vector3(0, 1.45, 26.4), 0.1)
			var d := to - player.global_position if to != Vector3.INF else Vector3.ZERO
			var far_ := Vector2(d.x, d.z).length() > 0.5
			hold(&"move_forward", far_ and d.z > 0.3)
			hold(&"move_back", far_ and d.z < -0.3)
			hold(&"move_left", far_ and d.x > 0.3)
			hold(&"move_right", far_ and d.x < -0.3)
			var cam := root.get_viewport().get_camera_3d()
			if since > 0.3:
				var c := cam.global_position - r_
				seen.n += 1
				seen.down = maxf(seen.down, rad_to_deg(asin(clampf(cam.global_basis.z.y, -1.0, 1.0))))
				seen.room += int(absf(c.x) < 7.0 and c.y > 0.2 and c.y < 9.6 and c.z > 0.0 and c.z < 31.0)
				seen.organ += int(cam.is_position_in_frustum(r_ + Vector3(0, 2.5, 26.0)))
				var keys := 0
				for x: float in [-4.4, -2.2, 0.0, 2.2, 4.4]:
					keys += int(cam.is_position_in_frustum(r_ + Vector3(x, 0.1, 17.4)))
				seen.keys += int(keys >= 4)
				seen.you += int(cam.is_position_in_frustum(player.global_position + Vector3(0, 0.8, 0)))
		if String(tale.call("offer", player.global_position)) != "":
			await _press(&"interact")
			t += 0.2
		await physics_frame
		t += 1.0 / 60.0
	hold(&"move_forward", false)
	_check(lens < 6.0, "the lens is with her down there: at most %.1f m over or under her" % lens)
	for k: String in ["move_forward", "move_back", "move_left", "move_right"]:
		hold(StringName(k), false)
	_check(int(seen.n) > 0 and int(seen.room) == int(seen.n) and int(seen.organ) == int(seen.n) and int(seen.you) == int(seen.n) and int(seen.keys) > 0.9 * int(seen.n) and float(seen.down) < 32.0, "in the hall, with organ, keys and her in view, of so many frames: %s" % seen)


func _skips() -> void:
	while true:
		await process_frame
		if Cinematic.is_playing():
			await _wait(0.6)
			if Cinematic.is_playing():
				print("WILD   skipped a film, state %s" % it.get("state"))
				Cinematic.shared(self).skip()
				await _wait(0.2)


func _goes(secs: float) -> void:
	await _wait(secs)
	while Cinematic.is_playing():
		await process_frame
	print("WILD   away with her, state %s" % it.get("state"))
	if place.has_method("step_in"):
		place.call("step_in", false)
	else:
		place.set("inside", false)
		(place.get("rnl") as Node3D).visible = true
		ranch.call("in_the_wood", false)
	ranch.call("_place_player", Vector3(0, float(ranch.get("rnl_world").call("surface_at", 0.0, 0.0)) + 0.2, 0), 0.0)


## Is `p` in the picture, and nothing solid before it?
func _seen(p: Vector3, not_: Array[RID] = []) -> String:
	var cam := root.get_camera_3d()
	if not cam.is_position_in_frustum(p):
		return "out of the picture"
	var ask := PhysicsRayQueryParameters3D.create(cam.global_position, p, 3, not_)
	var hit := cam.get_world_3d().direct_space_state.intersect_ray(ask)
	return "" if hit.is_empty() else "behind %s" % (hit.collider as Node).get_path()


## Every tenth of a second of the film that is on: what of `see` is not to be seen.
func _watch(what: String, see: Callable, not_: Array[RID]) -> void:
	var looks := 0
	var bad := {}
	while Cinematic.is_playing():
		looks += 1
		var pts: Dictionary = see.call()
		for k: String in pts:
			var why := _seen(pts[k], not_)
			if why != "":
				bad[k + " " + why] = int(bad.get(k + " " + why, 0)) + 1
		await _wait(0.1)
	_check(looks > 0 and bad.is_empty(), "%s: %d looks, not seen: %s" % [what, looks, bad])


func _meets(today: int) -> void:
	_check(it.get("manti") != null and it.get("pool") != null, "both are there, the pool at %s; she is at %s" % [(it.get("pool").global_position - (place.get("o") as Vector3)).round(), _here().round()])
	for day in 2:
		var manti: Node3D = it.get("manti")
		var not_: Array[RID] = [player.get_rid()]
		for b in manti.find_children("*", "CollisionObject3D", true, false) + it.get("pool").find_children("*", "CollisionObject3D", true, false):
			not_.append((b as CollisionObject3D).get_rid())
		var face := func() -> Vector3: return (manti.find_child("Head*", true, false) as Node3D).to_global(Vector3(0, 0.3, 1.0))
		if day == 0:
			await _knocks(day, not_)
		for w: Variant in place.WAY:
			if w.y > 28.0 and w.y < 57.0:
				await _go(place.call("at", w.x, w.y), 1.8, 14.0)
		# (Round the frogs' box.)
		await _go(place.call("at", 6.6, 62.5), 0.8, 14.0)
		await _go(place.call("at", 6.2, 67.6), 0.8, 14.0)
		await _go(place.call("at", 3.2, 72.0), 1.0, 14.0)
		_look(manti.global_position, 1.0)
		await _wait(1.0)
		_check(_seen(face.call(), not_) == "", "his face from %.0f m before him: %s" % [_flat(manti.global_position), _seen(face.call(), not_)])
		await _go(manti.global_position + manti.global_basis.z.normalized() * 3.6, 0.9, 20.0)
		_look(manti.global_position, 1.0)
		await _wait(4.0)
		_check(_seen(face.call(), not_) == "", "his face from the prompt: %s" % _seen(face.call(), not_))
		var word := String(tale.call("offer", player.global_position))
		_check(word == ("look at his paw" if day == 0 else "scratch his ear"), "day %d, E says '%s', %.1f m off" % [day, word, _flat(manti.global_position)])
		if "--skip" in OS.get_cmdline_user_args() and day == 0:
			_skips()
		await _press(&"interact")
		await _wait(0.4)
		if day == 0:
			await _watch("his face in the film", func() -> Dictionary: return {"face": face.call()}, not_)
		await _wait(3.5)
		_check(bool(story.call("has_flag", "wood_thorn")) and is_equal_approx(manti.rotation.x, 0.0), "the thorn is out, he sits straight")
		_check(day == 1 or String(tale.call("offer", player.global_position)) == "", "and there is nothing more to look at")
		_check(player.is_physics_processing(), "she is her own again, at %s" % _here().round())
		await _go(place.call("at", 0.0, 104.0), 2.0, 14.0)
		await _wait(6.0)
		_check(&"mist" in it.get("met"), "met: %s" % [it.get("met")])
		if day == 0:
			world.call("set_elapsed", 1200.0 * 15 + 430.0)
			tale.call("tick", 1, today + 1)
			place.set("inside", false)
			await _wait(0.4)
			place.set("inside", true)
			ranch.call("_place_player", place.call("at", 0.0, 12.0, 0.2), PI)
			await _wait(3.0)
			await _knocks(1, [player.get_rid()] as Array[RID])
	print("WILD worst frame of ours %.1f ms; fails=%d" % [worst, fails])


func _knocks(day: int, not_: Array[RID]) -> void:
	var pool: Node3D = it.get("pool")
	for b in pool.find_children("*", "CollisionObject3D", true, false):
		not_.append((b as CollisionObject3D).get_rid())
	await _go(pool.global_position + Vector3(-5.0, 0, 1.0), 1.0, 14.0)
	await _go(pool.global_position, 3.2, 20.0)
	await _wait(0.5)
	var word := String(tale.call("offer", player.global_position))
	_check(word == "knock", "E says '%s', %.1f m off" % [word, _flat(pool.global_position)])
	await _press(&"interact")
	_check((it.get("_knocks") as Array).size() == day + 1, "%d knocks to come back" % (it.get("_knocks") as Array).size())
	await _wait(0.4)
	await _watch("the rock in the film", func() -> Dictionary: return {"rock": pool.global_position + Vector3(0, 1.2, 0), "you": player.global_position + Vector3(0, 1.3, 0)}, not_)
	await _wait(1.0)
