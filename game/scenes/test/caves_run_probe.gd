extends SceneTree
## THE LONG WAY DOWN played with real keys (world/caves_run.gd).
##   -- --people [--as=good|bad|none|leave] [--twist=0..3] [--broke] [--gone=maudpie] [--out=<abs>] [--every=0.4]    RUN_PROBE_DONE
## good: leans for the good line, jumps what is to be jumped. bad: leans at random and late, jumps when nothing is there. none: no key
## at all. leave: holds Esc half way.
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var caves: Node3D
var tale: Node3D
var run: Node3D
var story: Object
var world: Object
var ev: Object
var out := ""
var every := 0.4
var fails := 0
var n := 0
var _held := {}


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("RUN %s %s" % ["ok  " if ok else "_FAIL", what])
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
	var broke := false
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
		broke = broke or a == "--broke"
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
	var gone: Array = ["lyra"]
	if "--gone=maudpie" in OS.get_cmdline_user_args():
		gone.append("maudpie")
	story.call("set_var", ranch.DELIVERED_IDS_VAR, gone)
	world.call("set_elapsed", 1200.0 * 16 + 430.0)
	var today := int(world.call("cycle_index"))
	caves = ranch.call("crystal_caves")
	tale = caves.get("story")
	run = tale.get("run")
	var light: Node3D = caves.get("light")
	for f: String in ["caves_met", "caves_found", "caves_dark", "caves_early"]:
		story.call("set_flag", f)
	story.call("set_var", "caves_step", (light.STEPS as Array).size())
	story.call("set_var", "caves_day", today - 7)
	story.call("set_var", "caves_copy", 4 if broke else 1)
	story.call("set_var", "caves_run_n", twist)
	tale.call("tick", world.call("phase"), today)
	caves.call("_build")
	caves.call("step_in", true)
	ranch.call("_place_player", caves.call("at", 0.0, 6.0, 0.1), -PI * 0.5)
	await _wait(1.5)
	_film()
	# On her own hooves to the cart.
	var c: Vector2 = run.CART
	var to: Vector3 = caves.call("at", c.x + 2.2, c.y - 0.4)
	var t := 0.0
	while t < 12.0 and String(run.call("offer", caves.call("local", player.global_position))) == "":
		var d := to - player.global_position
		rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-d.x, -d.z), 0.2)
		hold(&"move_forward", Vector2(d.x, d.z).length() > 0.4)
		await physics_frame
		t += 1.0 / 60.0
	hold(&"move_forward", false)
	await _wait(0.4)
	var word := String(tale.call("offer", player.global_position))
	_check(word == "the long way down", "at the cart: '%s'" % word)
	var bits0 := int(ranch.get("_economy").get("bits")) if ranch.get("_economy").get("bits") != null else -1
	ev.press(&"interact")
	await _wait(0.1)
	ev.release(&"interact")
	var t0 := Time.get_ticks_msec()
	t = 0.0
	while not bool(run.get("on")) and t < 40.0:
		await process_frame
		t += root.get_process_delta_time()
	_check(bool(run.get("on")), "off, %.1f s after E (%d ms of clock)" % [t, Time.get_ticks_msec() - t0])
	_check(int(run.get("twist")) == twist, "day kind %d; her %s, Maud %s, long %.0f m, rails %.0f m" % [run.get("twist"), run.get("_her") != null, run.get("_maud") != null, (run.get("track") as Object).get("length"), run.get("rails_end")])
	await _ride(how)
	for a: StringName in _held.keys():
		hold(a, false)
	t = 0.0
	while bool(tale.get("_busy")) and t < 12.0:
		await _wait(0.1)
		t += 0.1
	_check(not bool(tale.get("_busy")) and not bool(run.get("on")), "let go of after %.1f s" % t)
	await _wait(1.0)
	var l: Vector3 = caves.call("local", player.global_position)
	_check(Vector2(l.x, l.z).distance_to(c) < 5.0 and absf(l.y) < 2.0 and player.is_physics_processing(), "beside the cart again: %s" % l)
	_check(is_zero_approx(float(light.get("dark"))), "the light is back")
	_check(run.get("_her") == null and run.get("_mine") == null and not (run.get("_set") as Node3D).visible, "all put away")
	var best := int(story.call("get_var", "caves_run_best", 0))
	if how == "leave":
		_check(best == 0 and int(story.call("get_var", "caves_run_paid", -1)) == -1, "nothing kept of half a ride")
	else:
		_check(best > 500 and best < 2500, "best %.1f s, gems %s, line %d" % [best * 0.1, story.call("get_var", "caves_run_gems", 0), (story.call("get_var", "caves_run_line", []) as Array).size()])
		var text := JSON.stringify(story.call("get_var", "caves_run_line", []))
		_check((JSON.parse_string(text) as Array).size() == (story.call("get_var", "caves_run_line", []) as Array).size(), "the line goes through a save: %d letters" % text.length())
	print("RUN bits %s -> %s" % [bits0, ranch.get("_economy").get("bits")])
	# And again, the same day: it must begin at once and be the same day still.
	_check(int(run.call("today_is")) == twist, "the same kind of day still")
	_check(String(tale.call("offer", player.global_position)) == "the long way down", "again: '%s'" % tale.call("offer", player.global_position))
	print("RUN fails=%d" % fails)
	print("RUN_PROBE_DONE")
	if out != "":
		preload("res://scenes/test/shot_image.gd").of(root).save_jpg(out.path_join("end.jpg"), 0.86)
	quit()


func _ride(how: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var said := 0.0
	var wide := 0.0
	var random := 0.0
	var next := 0.0
	var worst := 0
	var slow: Array[String] = []
	var last := Time.get_ticks_usec()
	while bool(run.get("on")) and not bool(run.get("over")):
		await process_frame
		var now := Time.get_ticks_usec()
		if now - last > 60000 and slow.size() < 12:
			slow.append("%d ms at %.0f" % [(now - last) / 1000, run.get("s")])
		worst = maxi(worst, (now - last) / 1000)
		last = now
		var s := float(run.get("s"))
		var a := float(run.get("a"))
		var t := float(run.get("t"))
		wide = maxf(wide, absf(a))
		if how == "leave" and t > 32.0:
			ev.press(&"ui_cancel")
			await _wait(1.8)
			ev.release(&"ui_cancel")
			if bool(run.get("on")):
				print("RUN (Esc held 1.8 s did not end it; skipped by hand)")
				Cinematic.shared(self).skip()
			break
		if how in ["good", "leave"]:
			var rails := s < float(run.get("rails_end"))
			var ahead := s + float(run.get("speed")) * 0.35
			var want: float = run.good_line(ahead, int(run.get("twist")))
			var jump := false
			for r: Dictionary in run.get("things"):
				var d := float(r.s) - s
				if d < 0.0 or d > 24.0:
					continue
				if rails and r.what == "gem" and float(r.a) != 0.0 and d < 9.0:
					want = float(r.a)
				jump = jump or (r.what == "hop" or r.what == "bar") and d < float(run.get("speed")) * 0.3
				if r.what == "spike" and d < 16.0 and absf(float(r.a) - want) < 0.42:
					want = float(r.a) + (0.55 if want > float(r.a) else -0.55)
			if rails:
				hold(&"move_left", want < -0.5 and absf(want) > 0.9)
				hold(&"move_right", want > 0.5 and absf(want) > 0.9)
			else:
				var e := want - a - float(run.get("av")) * 0.16
				hold(&"move_left", e < -0.09)
				hold(&"move_right", e > 0.09)
			var g: Vector2 = run.gap_at((run.get("track") as Object).get("length"))
			jump = jump or g.x > s and g.x - s < float(run.get("speed")) * 0.2
			hold(&"jump", jump)
		elif how == "bad":
			if t > next:
				next = t + rng.randf_range(0.2, 1.4)
				random = rng.randf_range(-1.6, 1.6)
			hold(&"move_left", random < -0.4)
			hold(&"move_right", random > 0.4)
			hold(&"jump", rng.randf() < 0.02)
		if t > said:
			said += 8.0
			print("RUN  %3.0f s  s %.0f a %.2f up %.1f v %.1f  gems %d hits %d  she %.0f  y %.0f" % [t, s, a, run.get("up"), run.get("speed"), run.get("gems"), run.get("hits"), run.get("_ghost_s"), player.global_position.y])
	print("RUN slow frames: ", slow)
	print("RUN rode %.1f s, gems %d, hits %d, widest %.2f, jumped the gap %s, she took %.1f s, longest frame %d ms" % [run.get("t"), run.get("gems"), run.get("hits"), wide, run.get("jumped_gap"), run.call("her_time"), worst])
