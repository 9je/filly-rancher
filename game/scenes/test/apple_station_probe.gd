extends "res://scenes/test/apple_play.gd"
## BEST KEPT STATION, PLAYED with keys (world/apple_fun.gd, world/apple_station.gd).
##   -- --out=<abs> --do=hello,hats,weeds,photo,eaves,bank,lever,names [--throw] [--had=hats,weeds,photo] [--sent=trixie,...] [--brae=gone]
##      [--every=0.5] [--wide=640]   APP_DONE
## Each part starts from what the ones before it leave behind. She plays it as somepony does: late on the keys, not dead straight.
var fun: Node3D
var days: Node3D
var opts := {}


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		opts[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1) if "=" in a else ""
	out = opts.get("out", "")
	every = String(opts.get("every", "0.5")).to_float()
	wide = String(opts.get("wide", "640")).to_int()
	DirAccess.make_dir_recursive_absolute(out)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	# (Without a picture the ranch hears no keys unless told to.)
	ranch.set("_interactive", true)
	player = ranch.get("player")
	rig = ranch.get("_rig")
	town = ranch.call("appleloosa")
	tale = town.get("story")
	chase = tale.get("chase")
	fun = tale.get("fun")
	days = tale.get("days") if "days" in tale else null
	town.set("force_open", true)
	var parts := String(opts.get("do", "hello,hats,weeds,photo")).split(",")
	var later: bool = parts[0] in ["lever", "names", "after", "all"]
	for j in String(opts.get("had", "")).split(",", false):
		tale.call("set_flag", "apple_" + j)
	tale.call("set_flag", "apple_ticket")
	if parts[0] != "hello":
		tale.call("set_flag", "apple_met")
	if later:
		for f in ["apple_duel", "apple_tags", "apple_done", "apple_hers"]:
			tale.call("set_flag", f)
		if opts.has("brae"):
			tale.call("set_flag", "apple_brae")
		if not parts[0] in ["lever", "all"]:
			tale.call("set_flag", "apple_lever")
			tale.call("set_flag", "apple_dust" if opts.has("throw") else "apple_shine")
	if opts.has("sent"):
		tale.call("_story").call("set_var", "delivered_ids", Array(String(opts.sent).split(",")).map(func(s: String) -> StringName: return StringName(s)))
	town.call("tick", 0, 6)
	await create_timer(0.6).timeout
	t0 = Time.get_ticks_msec()
	town.call("show_for_probe")
	await create_timer(0.4).timeout
	_film()
	ranch.call("_place_player", town.call("at", -3.0, -29.6, 1.0), PI)
	tale.call("arrived")
	if opts.has("skip"):
		_skipper()
	for p in parts:
		mark("BEGIN " + p)
		await call("_do_" + p)
	mark("END mode=%s busy=%s act=%s" % [tale.get("mode"), tale.get("_busy"), fun.get("act")])
	for a: StringName in _held.keys():
		hold(a, false)
	print("APP worst frame %.0f ms, most draws %d, bits %s, town says %d" % [_worst, _draws, (ranch.get("_economy") as Object).get("bits"), fun.call("population")])
	print("APP_DONE")
	quit()


## E, as she presses it. (Without a picture the ranch does not hear keys: then by hand, and said so.)
func press_e(until_: Callable) -> void:
	var what: String = town.call("offer", player.global_position)
	await tap(&"interact")
	for i in 40:
		await process_frame
		if bool(until_.call()):
			return
	if DisplayServer.get_name() == "headless":
		town.call("use")
		for i in 10:
			await process_frame
	else:
		mark("E DID NOTHING at %s (%s)" % [here(), what])


func calm(limit := 40.0) -> void:
	await until(func() -> bool: return not Cinematic.is_playing() and not bool(tale.get("_busy")), limit)


func _do_hello() -> void:
	await calm()
	mark("welcomed, mode=%s" % tale.get("mode"))


## Off the platform by the east steps and down after him.
func _do_hats() -> void:
	if here().y < -24.0:
		await walk(Vector2(9.5, -26.6), 0.9)
		await walk(Vector2(9.8, -21.5), 0.9)
	await walk(Vector2(17.2, -17.0), 1.0)
	await walk(Vector2(20.6, -10.6), 0.8)
	await create_timer(1.2).timeout
	mark("offer=%s" % town.call("offer", player.global_position))
	await press_e(func() -> bool: return fun.get("act") == "hats")
	await create_timer(0.8).timeout
	var tries := 0
	while fun.get("act") == "hats" and not Cinematic.is_playing() and tries < 30:
		var bare: Array = fun.get("bare")
		if bare.is_empty():
			await process_frame
			continue
		tries += 1
		var to: Vector2 = fun.CACTI[bare[0]][0] - fun.MARK
		var p := inverse_lerp(fun.NEAR_THROW, fun.FAR_THROW, to.length())
		# She allows for the wind, not quite rightly.
		var gust: float = fun.blown(float(fun.get("wind")), p) * randf_range(0.6, 1.2)
		var a := (to - Vector2(0, gust)).angle()
		var end := Time.get_ticks_msec() + 4000
		while absf(float(fun.get("aim")) - a) > 0.03 and Time.get_ticks_msec() < end:
			hold(&"move_right", float(fun.get("aim")) < a)
			hold(&"move_left", float(fun.get("aim")) > a)
			await process_frame
		hold(&"move_right", false)
		hold(&"move_left", false)
		var n := bare.size()
		ev.press(&"interact")
		await process_frame
		var up := randf_range(-0.03, 0.03)
		end = Time.get_ticks_msec() + 5000
		while float(fun.get("power")) < p + up and Time.get_ticks_msec() < end:
			await process_frame
		ev.release(&"interact")
		await create_timer(1.6).timeout
		mark("throw %d: %d still bare (was %d)" % [tries, (fun.get("bare") as Array).size(), n])
	await calm()
	mark("hats done=%s town=%d" % [fun.call("done", &"hats"), fun.call("population")])


## Is she seen when the lens is over an eave: beside the jail, beside a carriage.
func _do_eaves() -> void:
	for e: Array in [[Vector2(-5.9, 19.6), -PI * 0.5], [Vector2(-5.7, 20.6), -PI * 0.5], [Vector2(-5.7, 18.4), -PI * 0.75], [Vector2(-8.4, 17.6), 0.0], [Vector2(-3.0, -29.6), 0.0], [Vector2(-3.0, -29.6), PI * 0.5]]:
		ranch.call("_place_player", town.call("at", e[0].x, e[0].y, 0.1), e[1])
		rig.call("reset_look", e[1])
		await create_timer(2.0).timeout
		var cam := root.get_viewport().get_camera_3d()
		print("APP eave %s: her %s, lens %s, %.2f m, tube %s, live %s" % [e, player.global_position, cam.global_position, cam.global_position.distance_to(player.global_position + Vector3.UP * 0.9), rig.get("_see_through_on"), cam == rig.get("_camera")])


func _do_weeds() -> void:
	if here().y < -14.0:
		await walk(Vector2(17.4, -17.4), 1.0)
		await walk(Vector2(6.2, -16.8), 1.0)
	elif here().x > 8.0:
		await walk(Vector2(18.0, -16.8), 1.2)
		await walk(Vector2(6.2, -16.8), 1.0)
	await walk(Vector2(1.0, -8.0), 1.0)
	await walk(Vector2(-1.0, 2.0), 1.0)
	await walk(Vector2(-3.6, 18.6), 1.0)
	await create_timer(1.0).timeout
	mark("offer=%s host stop %s" % [town.call("offer", player.global_position), tale.get("_lead_i")])
	await press_e(func() -> bool: return fun.get("act") == "weeds")
	var end := Time.get_ticks_msec() + 100000
	var left := 5
	while fun.get("act") == "weeds" and not Cinematic.is_playing() and Time.get_ticks_msec() < end:
		var best := -1
		var near := 99.0
		var ws: Array = fun.get("weeds")
		for i in ws.size():
			var d: float = (ws[i].p as Vector2).distance_to(here())
			if not bool(ws[i]["in"]) and d < near:
				near = d
				best = i
		if best < 0:
			await process_frame
			continue
		var w: Vector2 = ws[best].p
		# Round behind it, then at it.
		var push: Vector2 = (fun.MOUTH - w).normalized()
		var behind := w - push * 2.0
		var side := (here() - w).normalized().dot(push)
		var goal := behind if side > -0.55 else w + push * 0.5
		if side > 0.2:
			goal = w + push.orthogonal() * 2.4 * signf(push.orthogonal().dot(here() - w)) - push
		await walk(goal, 0.5, Callable(), 0.22, near > 5.0)
		if int(fun.call("loose")) != left:
			left = fun.call("loose")
			mark("%d loose" % left)
	hold(&"sprint", false)
	await calm()
	mark("weeds done=%s" % fun.call("done", &"weeds"))


func _do_photo() -> void:
	if here().y < 10.0:
		await walk(Vector2(1.0, -8.0), 1.0)
	await walk(Vector2(1.6, 22.2), 1.0)
	await walk(Vector2(0.6, 23.2), 0.8)
	await create_timer(1.0).timeout
	mark("offer=%s" % town.call("offer", player.global_position))
	await press_e(func() -> bool: return fun.get("act") == "photo")
	await until(func() -> bool: return bool(fun.get("ready_for_it")), 12.0)
	# Too soon, once.
	await create_timer(1.0).timeout
	await tap(&"interact")
	mark("shot one, spoilt by %s" % [fun.get("spoilt")])
	await create_timer(2.4).timeout
	var since := -1
	var end := Time.get_ticks_msec() + 40000
	while bool(fun.get("ready_for_it")) and Time.get_ticks_msec() < end:
		await process_frame
		if not (fun.get("spoilt") as Array).is_empty() or not bool(fun.get("_cam").current):
			since = -1
		elif since < 0:
			since = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - since > 380:
			await tap(&"interact")
			await create_timer(2.2).timeout
			since = -1
	mark("got it=%s" % fun.call("done", &"photo"))
	await calm()


func _do_bank() -> void:
	if here().y < -24.0:
		await walk(Vector2(-9.5, -26.8), 0.9)
		await walk(Vector2(-9.6, -21.0), 0.9)
	await walk(Vector2(-2.5, -10.0), 1.0)
	await walk(Vector2(-5.2, -10.5), 0.7, Callable(), 5.0)
	mark("offer=%s" % town.call("offer", player.global_position))
	await press_e(func() -> bool: return fun.get("act") == "bank")
	await calm()
	await create_timer(1.5).timeout


func _do_look() -> void:
	await create_timer(3.0).timeout


## The day of the judge: out along the line after him, and the lever (or not).
func _do_lever() -> void:
	await calm(60.0)
	if opts.has("quick"):
		days.set("left", 40.0)
	mark("five past, %.0f s left, act=%s" % [days.get("left"), days.get("act")])
	await walk(Vector2(-13.4, -28.0), 1.0)
	await walk(Vector2(-20.0, -29.0), 1.0)
	await walk(Vector2(-43.4, -28.8), 0.6)
	mark("there with %.0f s, offer=%s" % [days.get("left"), town.call("offer", player.global_position)])
	if opts.has("throw"):
		await create_timer(1.0).timeout
		if DisplayServer.get_name() == "headless":
			town.call("use")
		else:
			await tap(&"interact")
		await create_timer(0.5).timeout
		var late := 0.0
		var first := true
		while days.get("act") == "pull":
			var k: float = days.get("kicking")
			late = late + 1.0 / 60.0 if k > 0.0 else 0.0
			# The first time she does not know yet; then she lets go a quarter second in.
			var off := k > 0.0 and late > 0.26 and not first
			if first and k > 0.0 and k < 0.05:
				first = false
			hold(&"interact", not off)
			await process_frame
		hold(&"interact", false)
		mark("thrown=%s with %.0f s left" % [days.get("thrown"), days.get("left")])
		if opts.has("back"):
			await create_timer(1.0).timeout
			mark("offer=%s" % town.call("offer", player.global_position))
	if opts.has("quick"):
		days.set("left", minf(days.get("left"), 12.0))
	await until(func() -> bool: return Cinematic.is_playing(), 90.0)
	mark("ten past, shine=%s dust=%s" % [tale.call("flag", "apple_shine"), tale.call("flag", "apple_dust")])
	await create_timer(0.5).timeout
	await calm(100.0)
	mark("after it: town=%d here %s" % [fun.call("population"), here()])
	await create_timer(2.0).timeout


## Round the town it has become.
func _do_after() -> void:
	await calm(30.0)
	if here().y < -24.0:
		await walk(Vector2(-9.5, -26.8), 0.9)
		await walk(Vector2(-9.6, -21.0), 0.9)
	await walk(Vector2(0.5, -14.0), 1.0)
	await walk(Vector2(0.0, -4.0), 1.0)
	await walk(Vector2(-4.6, 1.6), 0.8)
	await walk(Vector2(-10.4, 1.2), 0.8)
	await create_timer(6.0).timeout
	await walk(Vector2(-11.2, 2.9), 0.6, Callable(), 3.0)
	await create_timer(5.0).timeout


func _do_names() -> void:
	await calm(40.0)
	mark("walking, act=%s" % days.get("act"))
	await walk(Vector2(-9.5, -26.8), 0.9)
	await walk(Vector2(-9.6, -21.0), 0.9)
	await walk(Vector2(-1.4, -13.0), 1.0)
	await walk(Vector2(-1.4, 12.0), 1.5)
	await walk(Vector2(3.4, 26.6), 1.5)
	await until(func() -> bool: return Cinematic.is_playing(), 30.0)
	mark("reading: %s" % [days.call("names")])
	await create_timer(0.5).timeout
	await calm(100.0)
	mark("names=%s heist_rail=%s town=%d asks=%s" % [tale.call("flag", "apple_names"), tale.call("flag", "heist_rail"), fun.call("population"), tale.call("_he_asks")])
	await create_timer(2.0).timeout


func _do_home() -> void:
	tale.call("home")
	await process_frame
	town.call("tick", 0, 9)
	tale.call("arrived")
	await create_timer(1.0).timeout
	mark("again: stage=%s host=%s" % [days.call("stage"), (tale.get("host") as Node3D).get("id") if tale.get("host") != null else &"-"])


## Back up the street to the train, and home on it; with him, if he asked.
func _do_ride() -> void:
	await walk(Vector2(3.0, 20.0), 1.2)
	await walk(Vector2(2.0, -14.0), 1.5)
	await walk(Vector2(14.5, -23.6), 1.5)
	await walk(Vector2(18.2, -30.9), 1.0)
	await walk(Vector2(30.0, -31.0), 1.2, func() -> bool: return town.call("offer", player.global_position) == "ride home", 10.0)
	mark("train offer=%s" % town.call("offer", player.global_position))
	await press_e(func() -> bool: return bool(town.get("_riding")))
	await until(func() -> bool: return not bool(town.get("inside")) and not Cinematic.is_playing(), 80.0)
	await create_timer(4.0).timeout
	mark("home: brae=%s stage=%s" % [tale.call("flag", "apple_brae"), days.call("stage")])


## All of it that needs looking at in one run: the lever thrown, the lever left, and the names in the shining town.
func _do_all() -> void:
	opts["quick"] = ""
	opts["throw"] = ""
	await _day_of("lever", [])
	await _day_of("names", ["apple_lever", "apple_dust"])
	opts.erase("throw")
	await _day_of("lever", [])
	if not opts.has("short"):
		await _day_of("names", ["apple_lever", "apple_shine"])


func _day_of(what: String, with: Array) -> void:
	tale.call("home")
	for f: String in ["apple_lever", "apple_dust", "apple_shine", "apple_names"]:
		tale.call("_story").call("set_flag", f, f in with)
	await process_frame
	days.call("dress")
	town.set("_day", int(town.get("_day")) + 1)
	ranch.call("_place_player", town.call("at", -3.0, -29.6, 1.0), PI)
	tale.call("arrived")
	mark("DAY OF %s %s" % [what, with])
	# (The first film of the day has been looked at.)
	await create_timer(0.5).timeout
	while Cinematic.is_playing() or bool(tale.get("_busy")):
		Cinematic.shared(self).skip()
		await create_timer(0.3).timeout
	await call("_do_" + what)
