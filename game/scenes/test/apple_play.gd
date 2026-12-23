extends SceneTree
## APPLELOOSA PLAYED (world/apple_story.gd) by a bot with keys: ticket, street, duel, the 4:10, the
## handcar, the roofs, the pin, home. A picture every `--every` seconds, and what took how long.
##   -- --out=<abs> [--from=ticket|duel|run|cart|roofs|end|back] [--to=<same>] [--every=0.5] [--wide=640] [--clumsy]   APP_DONE
var ev: Object = load("res://test_input/real_input.gd")
var out := ""
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var town: Node3D
var tale: Node3D
var chase: Node3D
var every := 0.5
var wide := 640
var clumsy := false
var t0 := 0
var _n := 0
var _held := {}
var _until := "back"
var _worst := 0.0
var _draws := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var from := "ticket"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--from="):
			from = a.substr(7)
		elif a.begins_with("--to="):
			_until = a.substr(5)
		elif a.begins_with("--every="):
			every = a.substr(8).to_float()
		elif a.begins_with("--wide="):
			wide = a.substr(7).to_int()
		clumsy = clumsy or a == "--clumsy"
		if a == "--skip":
			_skipper()
	DirAccess.make_dir_recursive_absolute(out)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	rig = ranch.get("_rig")
	town = ranch.call("appleloosa")
	tale = town.get("story")
	chase = tale.get("chase")
	town.set("force_open", true)
	town.call("tick", 0, 3)
	(ranch.get("_economy") as Object).call("grant", 1000)
	await create_timer(1.0).timeout
	t0 = Time.get_ticks_msec()
	_film()
	var order := ["ticket", "duel", "run", "cart", "roofs", "end", "back"]
	var i := order.find(from)
	if i > 0:
		town.call("show_for_probe")
		await create_timer(0.5).timeout
		for k in i + 1:
			tale.call("set_flag", ["apple_ticket", "apple_met", "apple_duel", "apple_tags", "apple_tags", "apple_tags", "apple_done"][k])
		ranch.call("_place_player", town.call("at", 7.4, -27.0, 1.2), PI)
		tale.call("arrived")
	if "--count" in OS.get_cmdline_user_args():
		await _count()
	while i < order.size():
		mark("BEGIN " + order[i])
		await call("_the_run" if order[i] == "run" else "_" + order[i])
		if order[i] == _until:
			break
		i += 1
	mark("END")
	for a: StringName in _held.keys():
		hold(a, false)
	print("APP worst frame %.0f ms, most draws %d" % [_worst, _draws])
	print("APP bits=%s ticket=%s hers=%s" % [(ranch.get("_economy") as Object).get("bits"), tale.call("flag", "apple_ticket"), tale.call("flag", "apple_hers")])
	print("APP_DONE")
	quit()


func mark(s: String) -> void:
	print("APP %6.1f s  #%d %s" % [(Time.get_ticks_msec() - t0) / 1000.0, _n, s])


func _film() -> void:
	var next := 0
	while true:
		await process_frame
		_worst = maxf(_worst, root.get_process_delta_time() * 1000.0)
		if bool(town.get("inside")):
			var d := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			if d > _draws + 40:
				mark("draws %d" % d)
			_draws = maxi(_draws, d)
		if every > 0.0 and Time.get_ticks_msec() >= next:
			next = Time.get_ticks_msec() + int(every * 1000.0)
			var img := root.get_texture().get_image()
			img.resize(wide, wide * 9 / 16)
			img.save_jpg(out.path_join("f_%04d.jpg" % _n), 0.85)
			_n += 1


func hold(a: StringName, on: bool) -> void:
	if bool(_held.get(a, false)) == on:
		return
	_held[a] = on
	if on:
		ev.press(a)
	else:
		ev.release(a)


func tap(a: StringName) -> void:
	ev.press(a)
	await process_frame
	await process_frame
	ev.release(a)


func here() -> Vector2:
	return tale.call("here")


## Hold forward toward a place in the town until there (or `stop` says so).
func walk(to: Vector2, near := 0.8, stop := Callable(), limit := 40.0, sprint := false) -> bool:
	var end := Time.get_ticks_msec() + int(limit * 1000.0)
	var o: Vector3 = town.get("o")
	while Time.get_ticks_msec() < end:
		await physics_frame
		if stop.is_valid() and bool(stop.call()):
			hold(&"move_forward", false)
			return true
		if Cinematic.is_playing():
			hold(&"move_forward", false)
			continue
		var d := Vector3(o.x + to.x, 0, o.z + to.y) - player.global_position
		if Vector2(d.x, d.z).length() < near:
			hold(&"move_forward", false)
			return true
		rig.call("reset_look", atan2(-d.x, -d.z))
		hold(&"sprint", sprint)
		hold(&"move_forward", true)
	if limit > 2.0:
		mark("STUCK going to %s at %s y=%.2f" % [to, here(), player.global_position.y - o.y])
	hold(&"move_forward", false)
	return false


func until(f: Callable, limit := 60.0) -> bool:
	var end := Time.get_ticks_msec() + int(limit * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
		if bool(f.call()):
			return true
	mark("GAVE UP waiting, mode=%s busy=%s" % [tale.get("mode"), tale.get("_busy")])
	return false


func _ticket() -> void:
	ranch.call("_place_player", Vector3(-52.0, float((ranch.get("rnl_world") as Object).call("surface_at", -52.0, -27.0)) + 0.2, -27.0), 0.0)
	var goal := Vector2(-61.0, -40.4) - Vector2((town.get("o") as Vector3).x, (town.get("o") as Vector3).z)
	await walk(goal, 1.2, Callable(), 6.0)
	goal.x -= 5.0
	await walk(goal, 1.0, Callable(), 8.0)
	mark("on the platform y=%.2f offer=%s" % [player.global_position.y, town.call("offer", player.global_position)])
	await create_timer(0.8).timeout
	await tap(&"interact")
	if not await until(func() -> bool: return Cinematic.is_playing(), 4.0):
		town.call("use")
	mark("riding")
	await until(func() -> bool: return not Cinematic.is_playing() and not bool(town.get("_riding")), 70.0)
	mark("there")
	await until(func() -> bool: return tale.get("mode") == "lead", 30.0)


func _duel() -> void:
	await walk(Vector2(9.5, -26.6), 0.9)
	await walk(Vector2(9.5, -21.0), 0.9)
	for p: Vector2 in [Vector2(5.0, -17.0), Vector2(1.0, -9.0), Vector2(-3.0, 1.6)]:
		await walk(p, 0.9)
		await create_timer(1.2).timeout
	# In at the batwings for the salt.
	await walk(Vector2(-11.8, 1.6), 0.9, Callable(), 8.0)
	mark("salt offer=%s" % town.call("offer", player.global_position))
	await tap(&"interact")
	await create_timer(2.2).timeout
	await walk(Vector2(-3.0, 1.6), 0.9)
	await walk(Vector2(0.5, 4.0), 0.9)
	await create_timer(1.0).timeout
	await walk(Vector2(0.0, 9.0), 0.8, func() -> bool: return tale.get("mode") == "duel")
	mark("duel")
	var early := clumsy
	while tale.get("mode") == "duel":
		await process_frame
		if early and bool(tale.get("_can_throw")) and not bool(tale.get("bell_on")):
			early = false
			await create_timer(0.6).timeout
			await tap(&"interact")
		if bool(tale.get("bell_on")):
			await create_timer(0.28).timeout
			await tap(&"interact")
			await create_timer(0.4).timeout
	mark("duel over %d:%d" % [tale.get("you_won"), tale.get("he_won")])


func _the_run() -> void:
	await walk(Vector2(3.0, -14.5), 1.0, Callable(), 40.0, true)
	await walk(Vector2(-9.5, -21.5), 1.0, Callable(), 20.0, true)
	await walk(Vector2(-20.0, -29.5), 1.0, func() -> bool: return tale.get("mode") == "run", 20.0)
	await until(func() -> bool: return tale.get("mode") == "run", 20.0)
	mark("the 4:10")
	var o: Vector3 = town.get("o")
	while tale.get("mode") == "run":
		await physics_frame
		if Cinematic.is_playing():
			hold(&"move_forward", false)
			continue
		var best := Vector2(-20, -29.5)
		for f: Dictionary in tale.get("falling"):
			if f.n != null:
				best = Vector2(f.to.x - o.x, f.to.z - o.z)
				break
		# Up the steps at its end, not over its edge.
		if best.x > -14.0 and here().x < -14.6 and absf(here().y + 28.0) > 1.2:
			best = Vector2(-16.6, -28.0)
		await walk(best, 0.6, func() -> bool: return Cinematic.is_playing() or tale.get("mode") != "run", 1.2, true)
	hold(&"sprint", false)
	mark("got %d" % tale.get("got"))
	await until(func() -> bool: return tale.get("mode") == "ready", 40.0)


func _cart() -> void:
	await walk(Vector2(7.4, -28.9), 0.8, Callable(), 6.0)
	await walk(Vector2(-14.5, -28.9), 0.8, Callable(), 12.0)
	await walk(Vector2(-17.0, -31.0), 1.0, func() -> bool: return tale.call("offer", player.global_position) != "", 10.0)
	mark("cart offer=%s" % town.call("offer", player.global_position))
	await create_timer(1.0).timeout
	await tap(&"interact")
	if not await until(func() -> bool: return Cinematic.is_playing(), 4.0):
		town.call("use")
	await until(func() -> bool: return tale.get("mode") == "cart" and not bool(tale.get("_busy")), 20.0)
	mark("pumping")
	var bumps := 0
	while tale.get("mode") == "cart" and not Cinematic.is_playing():
		await process_frame
		if bool(chase.call("beam_up")):
			await create_timer(0.35 if clumsy else 0.1).timeout
			await tap(&"jump")
		# Something on our rails, near?
		var hc: Node3D = chase.get("handcar")
		var tr := int(chase.get("track"))
		var danger := false
		for t: Dictionary in chase.get("things"):
			var n: Node3D = t.n
			var dx := n.global_position.x - hc.global_position.x
			var z: float = float(t.z) - (chase.get("line") as Node3D).global_position.z
			if dx > 0.0 and dx < 20.0 and absf(z - (0.0 if tr == 0 else 5.0)) < 1.0:
				danger = true
		if danger and not clumsy:
			var a := &"move_right" if tr == 0 else &"move_left"
			ev.press(a)
			await create_timer(0.1).timeout
			ev.release(a)
	mark("caught it, pushes=%d" % chase.get("_pushes"))
	await until(func() -> bool: return tale.get("mode") == "roofs" and not bool(tale.get("_busy")), 20.0)


func _roofs() -> void:
	if tale.get("mode") != "roofs":
		tale.get("_folk")
		chase.set("gap", 3.0)
		town.call("on_line", true)
		(tale.get("freight") as Node3D).visible = true
		(chase.get("handcar") as Node3D).visible = true
		(tale.get("freight") as Node3D).global_position = (town.get("line") as Node3D).global_position
		tale.call("_host_at", 0.0, 0.0, 0.0)
		player.set_physics_process(false)
		chase.call("_catch_up")
		await until(func() -> bool: return tale.get("mode") == "roofs" and not bool(tale.get("_busy")), 20.0)
	var L: Vector3 = (town.get("line") as Node3D).global_position
	var end := Time.get_ticks_msec() + 150000
	var car := 0
	var falls := 0
	var was := false
	while not bool(chase.call("at_pin")) and Time.get_ticks_msec() < end:
		await physics_frame
		var p := player.global_position - L
		if bool(chase.get("_down")) != was:
			was = not was
			if was:
				falls += 1
				mark("fell at x=%.1f (car %.2f)" % [p.x, p.x / 10.4])
		if int(chase.get("_car_now")) != car:
			car = int(chase.get("_car_now"))
			mark("car %d" % car)
		var i := roundi(p.x / 10.4)
		var in_car := p.x - i * 10.4
		var z := 0.0
		var kind: StringName = tale.get("CARS")[clampi(i, 0, 10)]
		var flat := kind == &"ap_flat"
		if flat:
			z = 0.75 if in_car < 2.6 and p.y < 2.0 else -0.66
		var jump := false
		for t: Dictionary in chase.get("things"):
			var dx := (t.n as Node3D).global_position.x - player.global_position.x
			if dx > 0.0 and dx < 40.0 and not bool(t.arm):
				z = -0.45 * float(t.side)
			if dx > 0.0 and dx < 5.6 and bool(t.arm) and p.y > 2.2:
				jump = true
		# The gaps, the way up off the flat, the hump on the tank.
		if in_car > (3.0 if kind == &"ap_tank" else 3.6) and not flat and i < 10:
			jump = true
		if flat and (in_car > 3.5 if p.y > 2.4 else absf(in_car - 1.6) < 0.5 or in_car < -4.0):
			jump = true
		var want := Vector3(1.6, 0, z - p.z)
		rig.call("reset_look", atan2(-want.x, -want.z))
		# Not into the steam.
		var steam := i in [3, 6, 9] and in_car > -2.6 and in_car < 0.0 and (bool(chase.call("steam_on")) or fmod(float(chase.get("_vent_t")), 3.2) > 2.7)
		hold(&"move_forward", not steam)
		if "--jumps" in OS.get_cmdline_user_args() and car == 8 and Engine.get_physics_frames() % 6 == 0:
			mark("  at %.2f %.2f %.2f v %.1v %s" % [p.x - 83.2, p.y, p.z, player.velocity, player.is_on_floor()])
		if jump and player.is_on_floor():
			if "--jumps" in OS.get_cmdline_user_args():
				mark("jump at %.2f y %.2f z %.2f v %s" % [p.x / 10.4, p.y, p.z, player.velocity])
			ev.press(&"jump")
			await physics_frame
			await physics_frame
			ev.release(&"jump")
	hold(&"move_forward", false)
	mark("at the pin, falls=%d offer=%s" % [falls, town.call("offer", player.global_position)])


func _end() -> void:
	if tale.get("mode") != "roofs":
		await _roofs()
	await create_timer(1.0).timeout
	await tap(&"interact")
	if not await until(func() -> bool: return Cinematic.is_playing(), 4.0):
		town.call("use")
	await until(func() -> bool: return tale.call("flag", "apple_done") and not bool(tale.get("_busy")) and not Cinematic.is_playing(), 90.0)
	mark("she is out")


func _back() -> void:
	await walk(Vector2(3.0, -14.0), 1.5)
	await walk(Vector2(14.5, -20.5), 1.5)
	await walk(Vector2(18.0, -29.5), 1.5)
	await walk(Vector2(24.5, -30.4), 1.2, func() -> bool: return town.call("offer", player.global_position) == "ride home", 10.0)
	mark("train offer=%s" % town.call("offer", player.global_position))
	await create_timer(1.0).timeout
	await tap(&"interact")
	if not await until(func() -> bool: return Cinematic.is_playing(), 4.0):
		town.call("use")
	await until(func() -> bool: return not bool(town.get("inside")) and not Cinematic.is_playing(), 60.0)
	mark("home at %s" % player.global_position)
	await create_timer(4.0).timeout


## Every scene let go of after most of a second, as a held Esc does.
func _skipper() -> void:
	while true:
		await process_frame
		if tale != null and Cinematic.is_playing():
			await create_timer(0.7).timeout
			if Cinematic.is_playing():
				Cinematic.shared(self).skip()


## Who costs what: the draws with one thing at a time taken away.
func _count() -> void:
	ranch.call("_place_player", town.call("at", 1.0, -17.0, 0.3), PI)
	await create_timer(1.0).timeout
	var them := {"all": null, "you": player, "town": town.get("_root"), "train": town.get("train"), "host": tale.get("host"), "sky": ranch.get_node_or_null(^"SkyDome")}
	for i in (tale.get("_folk") as Array).size():
		them["folk%d" % i] = tale.get("_folk")[i].n
	for c in ranch.get_children():
		if c is Node3D and c != town and c != player and (c as Node3D).visible:
			them["ranch/" + c.name] = c
	for id: String in them:
		var n: Node3D = them[id]
		if n != null:
			n.visible = false
		for k in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		print("APP draws without %s: %d" % [id, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		if n != null:
			n.visible = true
