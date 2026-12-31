extends SceneTree
## THE GALA PLAYED (world/gala_story.gd) by a bot with keys, from the mail road to the mail road. A picture
## every `--every` seconds.
##   -- --out=<abs> [--from=road|court|hall|ball|dance|garden|box|after|home|met|again] [--to=<same>] [--every=0.5]
##      [--wide=640] [--bad] [--run] [--sent] [--steward] [--gray] [--sunset] [--skip] [--falls=<n>] [--drop] (the whole cake) [--door] (with either: ends when you are back from it) [--n=<sent up>]
##      [--jar] (keep it) [--knot] (Sunset has seen the knot) [--day] (come by in the morning too)     GALA_DONE
var ev: Object = load("res://test_input/real_input.gd")
const ORDER := ["road", "court", "hall", "ball", "dance", "garden", "box", "after", "home", "met", "again", "sitting", "lamps", "crash", "seat", "smooze"]
const DAY := 16
var out := ""
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var place: Node3D
var tale: Node3D
var every := 0.5
var wide := 640
var bad := false
var _doors := 0
## --rash: runs with the cake.
var rash := false
var _easy := false
var t0 := 0
var _n := 0
var _held := {}
var _worst := 0.0
var _draws := {}
var _ms := 0.0
var _count := 0
var _pressed := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var from := "road"
	var to := "home"
	var args := OS.get_cmdline_user_args()
	var up := 0
	for a in args:
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--from="):
			from = a.substr(7)
		elif a.begins_with("--to="):
			to = a.substr(5)
		elif a.begins_with("--every="):
			every = a.substr(8).to_float()
		elif a.begins_with("--wide="):
			wide = a.substr(7).to_int()
		elif a.begins_with("--n="):
			up = a.substr(4).to_int()
	bad = "--bad" in args
	rash = "--rash" in args
	DirAccess.make_dir_recursive_absolute(out)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	rig = ranch.get("_rig")
	ranch.set("_interactive", true)
	place = ranch.call("canterlot")
	tale = place.get("story")
	var gone := ["berrypunch", "minuette", "lyra", "caramel", "cheerilee"].slice(0, up)
	if "--sent" in args:
		gone.append("rarity")
	if not gone.is_empty():
		tale.call("set_val", ranch.get("DELIVERED_IDS_VAR"), gone)
	if "--steward" in args:
		tale.call("set_val", "reveal_route", "steward")
	if "--gray" in args:
		tale.call("set_flag", "heist_end")
	if "--sunset" in args:
		tale.call("set_flag", "beach_hers")
		tale.call("set_flag", "beach_laid")
		_own(&"sunsetshimmer")
	# The other tales of a Day 7 are not on.
	for f in ["show_done", "ink_done", "set_done", "sick_done", "tune_done", "dead_done", "tail_done", "aj_done", "kite_done", "thread_done", "rec_met", "rec_done", "lz_done", "saw_done", "sight_done", "cloud_met"]:
		tale.call("set_flag", f)
	for a in args:
		if a.begins_with("--falls="):
			# Shown out this many times already: which door it is next.
			_doors = a.substr(8).to_int()
			tale.set("falls", _doors)
	if "--drop" in args:
		_drop()
	if "--door" in args:
		_one_door()
	if "--skip" in args:
		_skipper()
	if "--knot" in args:
		tale.call("set_flag", "beach_knot")
	# It has had its turn, and nothing else is due (systems/story_calendar.gd).
	tale.call("set_val", "cal_canterlot", DAY)
	tale.call("set_val", "cal_day", DAY)
	# Day 15's dusk, or its morning.
	(ranch.get("_world") as Object).call("set_elapsed", DAY * 1200.0 + (400.0 if "--day" in args and from == "road" else 690.0))
	await create_timer(1.0).timeout
	t0 = Time.get_ticks_msec()
	_film()
	_manners()
	var i := ORDER.find(from)
	if i > 0:
		await _jump_in(from)
	while i < ORDER.size():
		mark("BEGIN " + ORDER[i])
		await call("_" + ORDER[i])
		if ORDER[i] == to:
			break
		i += 1
	if "--stay" in args:
		# The coach goes home.
		for k in 9:
			await create_timer(2.0).timeout
			var c: Node3D = place.get("coach")
			mark("COACH %s %.0f m off, leaving %s, lady %s" % ["seen" if c.visible else "gone", c.global_position.distance_to((ranch.get("player") as Node3D).global_position), tale.get("_leaving"), (tale.get("guide") as Node3D).visible])
	mark("END")
	for a: StringName in _held.keys():
		hold(a, false)
	print("GALA worst frame %.0f ms, mean %.1f, most draws %s" % [_worst, _ms / maxf(_count, 1), _draws])
	print("GALA flags %s n=%s day=%s falls=%s" % [["gala_met", "gala_hall", "gala_ball", "gala_done", "gala_luna", "gala_hers", "gala_sunset", "gala_dab", "gala_jar", "gala_smooze", "gala_dark", "gala_crash", "gala_sat"].filter(func(f: String) -> bool: return tale.call("flag", f)), tale.call("val", "gala_n"), tale.call("val", "gala_day"), tale.get("falls")])
	print("GALA_DONE")
	quit()


func _own(id: StringName) -> void:
	var spawner: Object = ranch.get("spawner")
	var g: Node3D = spawner.call("spawn_guest", load("res://data/ponies/%s.tres" % id), {}, player.global_position + Vector3(3, 0.1, 0), 4.0)
	(ranch.get("hunt") as Object).call("_win", g)


func _jump_in(at: String) -> void:
	if at in ["again", "sitting"]:
		tale.call("set_flag", "gala_met")
		tale.call("set_flag", "gala_done")
		tale.call("set_flag", "gala_hers")
		tale.call("set_val", "gala_n", 1 if at == "again" else 2)
		tale.call("set_val", "gala_day", 2)
		if at == "sitting":
			tale.call("set_flag", "gala_dark")
		return
	tale.call("tick", 2, DAY)
	place.call("stand_coach")
	if tale.get("guide") == null:
		tale.call("_wait_by_the_road")
	if at == "met":
		_own(&"moondancer")
		for f in ["gala_met", "gala_done", "gala_hers"]:
			tale.call("set_flag", f)
		tale.call("set_val", "gala_day", DAY)
		return
	tale.call("set_flag", "gala_met")
	if at in ["lamps", "crash", "seat", "smooze"]:
		# Straight to what comes after the dance.
		tale.call("set_flag", "gala_done")
		tale.call("set_flag", "gala_hers")
		tale.call("set_val", "gala_n", 1 if at in ["lamps", "smooze"] else 2)
	tale.call("_over_there")
	tale.call("_arrive")
	match at:
		"lamps", "crash", "seat", "smooze":
			place.call("go", &"ball")
			tale.call("_fill_ball")
			tale.set("_busy", true)
			(func() -> void:
				await (tale.get({"lamps": "lamps", "crash": "crash", "seat": "sitting", "smooze": "smooze"}[at]) as Node).call("play")
				tale.call("_no_lens")
				tale.call("_gift")).call()
		"hall":
			tale.call("_into_hall")
		"ball":
			tale.call("_into_ball")
		"dance":
			place.call("go", &"ball")
			tale.call("_fill_ball")
			tale.call("_dance", 0)
		"garden":
			tale.call("_into_garden")
		"box":
			place.call("go", &"garden")
			tale.call("_fill_garden")
			(tale.get("cake") as Object).call("load")
			tale.call("delivered", 3)
		"after", "home":
			place.call("go", &"garden")
			tale.call("_fill_garden")
			tale.call("_after_box")
	await create_timer(0.3).timeout


func mark(s: String) -> void:
	print("GALA %6.1f s  #%d %s" % [(Time.get_ticks_msec() - t0) / 1000.0, _n, s])


func _film() -> void:
	var next := 0
	while true:
		await process_frame
		var d := root.get_process_delta_time() * 1000.0
		if d > 90.0:
			mark("slow frame %.0f ms in %s/%s" % [d, tale.get("mode"), place.get("room")])
		_worst = maxf(_worst, d)
		_ms += d
		_count += 1
		if DisplayServer.get_name() == "headless" and Engine.get_process_frames() % 24 == 0:
			var w: Object = ranch.get("_world")
			tale.call("tick", w.call("phase"), w.call("cycle_index"))
		if bool(place.get("inside")):
			var r := String(place.get("room"))
			_draws[r] = maxi(int(_draws.get(r, 0)), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		if every > 0.0 and Time.get_ticks_msec() >= next and DisplayServer.get_name() != "headless":
			next = Time.get_ticks_msec() + int(every * 1000.0)
			var img := root.get_texture().get_image()
			img.resize(wide, wide * 9 / 16)
			img.save_jpg(out.path_join("f_%04d.jpg" % _n), 0.85)
			_n += 1


## The whole cake, on the lawn.
func _drop() -> void:
	while tale.get("mode") != "garden":
		await process_frame
	await create_timer(4.0).timeout
	tale.call("dropped")


func _one_door() -> void:
	while int(tale.get("falls")) <= _doors or tale.get("mode") == "out":
		await process_frame
	await create_timer(2.0).timeout
	print("GALA_DONE")
	quit()


func _skipper() -> void:
	while true:
		await create_timer(0.4).timeout
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()


## Whatever is on its way to the ring, pressed as it lands. With --bad the first fall is on purpose.
func _manners() -> void:
	while true:
		await process_frame
		var m: Object = tale.get("manners")
		if m == null or not bool(m.get("on")):
			continue
		if bad and int(tale.get("falls")) <= _doors and tale.get("mode") != "door":
			continue
		var t: float = (m.get("clock") as Callable).call()
		for n: Dictionary in m.get("notes"):
			if int(n.state) == 0 and t >= float(n.t) - 0.03 and not n.has("bot"):
				n["bot"] = true
				tap(m.get("KEYS")[n.id])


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
	await physics_frame
	await physics_frame
	ev.release(a)


func aim(to: Vector3) -> void:
	var d := to - player.global_position
	rig.call("reset_look", atan2(-d.x, -d.z))


func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func go_to(goal: Vector3, near := 0.9, limit := 20.0, stop := Callable()) -> bool:
	var end := Time.get_ticks_msec() + int(limit * 1000.0)
	while Time.get_ticks_msec() < end:
		await physics_frame
		if stop.is_valid() and bool(stop.call()):
			hold(&"move_forward", false)
			return true
		if not idle():
			hold(&"move_forward", false)
			continue
		if flat(goal, player.global_position) < near:
			hold(&"move_forward", false)
			return true
		aim(goal)
		# Still for the fanfare.
		var h: float = (tale.get("cake") as Object).get("_hush") if tale.get("cake") != null else -1.0
		# And whenever the cake says so.
		if tale.get("mode") == "garden" and not rash:
			var l: float = ((tale.get("cake") as Object).get("lean") as Vector2).length()
			_easy = l > 0.5 or _easy and l > 0.2
		else:
			_easy = false
		hold(&"move_forward", (h < 0.6 or h > 3.2) and not _easy)
	hold(&"move_forward", false)
	mark("STUCK going to %s at %s, me %s, against %s" % [goal, place.call("here"), player.global_position, range(player.get_slide_collision_count()).map(func(i: int) -> String: return str((player.get_slide_collision(i).get_collider() as Node).get_path()))])
	return false


func walk(x: float, z: float, near := 0.9, limit := 20.0, stop := Callable()) -> bool:
	return await go_to(place.call("at", x, z), near, limit, stop)


func until(f: Callable, limit := 90.0) -> bool:
	# (By the clock on the wall: a film being taken runs slower than play.)
	var end := Time.get_ticks_msec() + int(limit * 3000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
		if bool(f.call()):
			return true
	mark("_TIMEOUT waiting, mode=%s busy=%s at %s" % [tale.get("mode"), tale.get("_busy"), place.call("here")])
	quit(1)
	return false


func idle() -> bool:
	return not Cinematic.is_playing() and not bool(tale.get("_busy"))


func in_mode(m: String) -> Callable:
	return func() -> bool: return tale.get("mode") == m and idle()


func press_e() -> void:
	mark("offer=%s" % place.call("offer", player.global_position))
	await tap(&"interact")
	await create_timer(0.3).timeout


func _road() -> void:
	if "--day" in OS.get_cmdline_user_args() and not tale.call("flag", "gala_met"):
		await _morning()
	var s: Vector2 = place.get("STAND")
	var y := float((ranch.get("rnl_world") as Object).call("surface_at", s.x + 18.0, s.y - 1.0))
	ranch.call("_place_player", Vector3(s.x + 18.0, y + 0.3, s.y - 1.0), PI * 0.5)
	# Other tales' films are not this one's.
	while Cinematic.is_playing():
		Cinematic.shared(self).skip()
		await create_timer(0.3).timeout
	await until(func() -> bool: return place.get("coach") != null and (place.get("coach") as Node3D).visible, 8.0)
	await create_timer(1.0).timeout
	await until(func() -> bool: return not bool(tale.get("_rolling")), 12.0)
	mark("a coach on the road; lead=%s" % (tale.call("lead") != null))
	var c: Node3D = place.get("coach")
	await go_to(c.global_position + Vector3(1.6, 0, -3.0), 1.2, 12.0)
	await create_timer(0.8).timeout
	await press_e()
	await until(in_mode("court"), 60.0)


func _court() -> void:
	await create_timer(1.0).timeout
	await walk(-3.4, 52.0)
	await walk(-6.6, 43.0)
	await walk(-3.0, 38.0)
	await walk(0.0, 33.8, 0.5, 12.0, func() -> bool: return tale.get("mode") != "court")
	await until(func() -> bool: return tale.get("mode") == "hall", 60.0)


func _hall() -> void:
	await until(func() -> bool: return tale.get("mode") == "ball", 120.0)


func _ball() -> void:
	await until(in_mode("ball"))
	await create_timer(0.8).timeout
	await walk(-8.4, -14.0)
	await walk(-8.2, -16.4, 0.8, 8.0, func() -> bool: return bool(tale.get("_asked_bar")))
	await until(idle)
	await walk(-9.8, -23.0, 0.8)
	await create_timer(0.6).timeout
	await press_e()
	await until(func() -> bool: return tale.get("mode") == "dance", 60.0)


func _dance() -> void:
	await until(func() -> bool: return tale.get("mode") in ["garden", "after"] and idle(), 180.0)


func _garden() -> void:
	await until(in_mode("garden"))
	await create_timer(0.8).timeout
	var g: float = place.get("GZ")
	for p: Array in [[-8.5, g + 17.0], [-8.5, g + 12.0], [8.5, g + 11.4], [8.5, g + 6.0], [-8.5, g + 5.4], [-8.5, g + 0.0], [8.5, g - 1.0], [8.5, g - 7.0], [0.0, g - 8.0]]:
		await walk(p[0], p[1], 0.8, 14.0)
		mark("tiers %s row %s lean %.2f" % [(tale.get("cake") as Object).get("left"), (tale.get("cake") as Object).get("row"), ((tale.get("cake") as Object).get("lean") as Vector2).length()])
	var by: Node = tale.get_node(^"GalaSights")
	mark("by the way: aj %s soarin %s pie down %s spike %s" % [by.get("aj") != null, by.get("so") != null, float(by.get("_pie_t")) > 1.0, by.get("spike") != null])
	await walk(0.0, g - 11.0, 0.5, 8.0, func() -> bool: return not idle())


## She is there to say when; and then the coach comes for whoever stands about for it.
func _morning() -> void:
	var s: Vector2 = place.get("STAND")
	var y := float((ranch.get("rnl_world") as Object).call("surface_at", s.x + 26.0, s.y - 1.0))
	ranch.call("_place_player", Vector3(s.x + 26.0, y + 0.3, s.y - 1.0), PI * 0.5)
	await until(func() -> bool: return tale.get("guide") != null and (tale.get("guide") as Node3D).visible, 12.0)
	mark("by day: lead=%s" % tale.call("lead"))
	await go_to((tale.get("guide") as Node3D).global_position, 4.0, 14.0)
	await create_timer(3.0).timeout
	mark("told=%s lead=%s" % [tale.call("val", "gala_told"), tale.call("lead")])
	(ranch.get("_world") as Object).call("set_elapsed", DAY * 1200.0 + 700.0)
	await until(func() -> bool: return place.get("coach") != null and (place.get("coach") as Node3D).visible, 12.0)
	mark("it comes: rolling=%s" % tale.get("_rolling"))
	await until(func() -> bool: return not bool(tale.get("_rolling")), 12.0)


func _box() -> void:
	await until(func() -> bool: return tale.get("mode") in ["box", "after"] and idle(), 90.0)
	if tale.get("mode") == "box":
		var jar: Node3D = tale.get("box")
		await create_timer(1.0).timeout
		await go_to((jar.get("stand") as Node3D).global_position, 1.9, 10.0)
		await press_e()
		await create_timer(3.4).timeout
		if "--jar" in OS.get_cmdline_user_args():
			await go_to((tale.get("her") as Node3D).global_position + Vector3(-1.0, 0, 1.6), 1.0, 10.0)
			await press_e()
		else:
			await go_to((tale.get("celestia") as Node3D).global_position, 3.0, 10.0)
			for i in 3:
				await press_e()
				await create_timer(0.7).timeout
	await until(in_mode("after"), 90.0)


func _after() -> void:
	await until(in_mode("after"))
	var g: float = place.get("GZ")
	await walk(8.0, g - 7.6)
	await walk(8.0, g - 1.6)
	await walk(11.6, g - 0.4)
	await walk(20.0, g + 0.4)
	await walk(24.0, g + 0.4)
	await press_e()
	await until(idle)
	mark("luna=%s" % tale.call("flag", "gala_luna"))


func _home() -> void:
	await until(in_mode("after"))
	var gd: Node3D = tale.get("guide")
	if tale.call("flag", "gala_luna"):
		await walk(20.0, float(place.get("GZ")) + 0.2)
		await walk(11.6, float(place.get("GZ")) - 0.4)
		await walk(8.0, float(place.get("GZ")) - 1.6)
		await walk(8.0, float(place.get("GZ")) - 7.6)
	await go_to(gd.global_position, 2.6, 16.0)
	await press_e()
	await until(func() -> bool: return tale.get("mode") == "" and idle(), 120.0)
	await create_timer(3.0).timeout


## The two of them, by the mail road, on some later evening.
func _met() -> void:
	if tale.call("flag", "gala_sunset"):
		return
	(ranch.get("_world") as Object).call("set_elapsed", (DAY + 1) * 1200.0 + 690.0)
	ranch.call("_place_player", tale.call("_road", 6.0, -2.0, 0.3), PI)
	await until(func() -> bool: return tale.get("sunset") != null, 30.0)
	await go_to((tale.get("sunset") as Node3D).global_position, 6.0, 12.0, func() -> bool: return Cinematic.is_playing())
	await until(func() -> bool: return bool(tale.call("flag", "gala_sunset")) and idle(), 60.0)
	await create_timer(1.0).timeout


func _again() -> void:
	(ranch.get("_world") as Object).call("set_elapsed", (DAY + 3 * int(tale.call("val", "gala_n"))) * 1200.0 + 690.0)
	await create_timer(0.6).timeout
	await _road()
	await _court()
	await until(in_mode("ball"), 90.0)
	await go_to((tale.get("prince") as Node3D).global_position, 2.4, 12.0)
	await press_e()
	await until(func() -> bool: return tale.get("mode") in ["after", "dark", "sit", "crash", "smooze"] and idle(), 240.0)
	if tale.get("mode") == "dark":
		await _put_out()
	elif tale.get("mode") == "sit":
		await _sit()
	elif tale.get("mode") == "smooze":
		await _ooze()
	elif tale.get("mode") == "crash":
		await _come_down()
	await until(in_mode("after"), 120.0)
	await go_to((tale.get("guide") as Node3D).global_position, 2.6, 16.0)
	await press_e()
	await until(func() -> bool: return tale.get("mode") == "" and idle(), 90.0)
	mark("bits %s decor %s" % [ranch.call("_current_bits"), tale.call("val", "decor", [])])


func _sitting() -> void:
	await _again()


## The nearest lamp that burns, by the gaps; his taper when he is on the way.
func _lamps() -> void:
	await _lamps_or_seat("dark")


func _put_out() -> void:
	var g: Node3D = tale.get("lamps")
	var rows: Array = place.get("ROWS")
	var from := Time.get_ticks_msec()
	while tale.get("mode") == "dark" and idle() and Time.get_ticks_msec() - from < 300000:
		var here: Vector2 = place.call("here")
		var hit := -1
		var spots: Array = g.get("at")
		var burns: Array = g.get("out")
		for i in spots.size():
			if float(burns[i]) < 0.0 and (hit < 0 or float(g.call("far", here, spots[i], rows)) < float(g.call("far", here, spots[hit], rows))):
				hit = i
		if hit < 0:
			break
		var ask := func() -> bool: return String(g.call("offer", player.global_position)) != ""
		for p: Vector2 in g.call("way", here, spots[hit], rows):
			await walk(p.x, p.y, 0.8, 8.0, ask)
			if bool(ask.call()):
				break
		if bool(ask.call()):
			mark("%s, %d dark" % [g.call("offer", player.global_position), g.call("dark")])
			await tap(&"interact")
			await create_timer(0.25).timeout
	mark("lamps out in %.0f s" % ((Time.get_ticks_msec() - from) / 1000.0))


## As a person would: a fifth of a second late, and no finer than on or off.
func _sit() -> void:
	var g: Node3D = tale.get("sitting")
	var seen: Array = []
	var now := 0
	while tale.get("mode") == "sit" and idle():
		await process_frame
		# (The game's own time: a run may go faster than the clock.)
		now += int(root.get_process_delta_time() * 1000.0)
		seen.append([now, float(g.get("lean")) + 0.35 * float(g.get("speed"))])
		while seen.size() > 1 and now - int(seen[1][0]) >= 200:
			seen.pop_front()
		var l: float = seen[0][1]
		hold(&"move_left", l > 0.07)
		hold(&"move_right", l < -0.07)
	hold(&"move_left", false)
	hold(&"move_right", false)
	mark("sat, falls %s" % g.get("falls"))


func _seat() -> void:
	await _lamps_or_seat("sit")


func _lamps_or_seat(what: String) -> void:
	await until(in_mode(what), 60.0)
	if what == "dark":
		await _put_out()
	elif what == "crash":
		await _come_down()
	elif what == "smooze":
		await _ooze()
	else:
		await _sit()
	await until(in_mode("after"), 60.0)
	await create_timer(2.0).timeout


func _smooze() -> void:
	await _lamps_or_seat("smooze")


## Goes round by the others with the tray, waits for it, and does each thing a tenth of a second after it is told. --bad: straight
## for the door without a look behind, and then nothing at all. --lazy: stands there for a while first.
func _ooze() -> void:
	var g: Node3D = tale.get("smooze")
	var was := ""
	var keys: Array[StringName] = [&"move_left", &"move_right", &"move_back", &"move_forward", &"jump", &"sprint"]
	var late := []
	var said := 0.0
	while tale.get("mode") == "smooze":
		await process_frame
		var part: String = g.get("part")
		if part != was:
			mark("part %s: eaten %s licks %s bumps %s most %s good %s steps %s" % [part, g.get("eaten"), g.get("licks"), g.get("bumps"), g.get("most"), g.get("good"), g.get("_step")])
			was = part
			late.clear()
			for a in keys:
				hold(a, false)
		if not idle():
			continue
		said += root.get_process_delta_time()
		if "--lazy" in OS.get_cmdline_user_args() and said < 9.0 and part == "lead":
			continue
		match part:
			"lead":
				var here: Vector2 = place.call("here")
				var it: Vector2 = g.get("_p")
				var door: Vector2 = g.get("DOOR") + Vector2(0, -2.2)
				var goal := door
				if not bad:
					# Between the wall and them, or up the middle.
					for p: Vector2 in [Vector2(9.4, -24.0), Vector2(10.2, -13.0), Vector2(3.4, -7.8)]:
						if it.y < p.y - 1.5:
							goal = p
							break
				var far := goal.distance_to(here) > 0.8 and (bad or here.distance_to(it) < 4.6)
				aim(place.call("at", goal.x, goal.y))
				hold(&"move_forward", far)
			"surf":
				late.append(g.get("_shown"))
				var want: StringName = late[0] if late.size() > 6 else &""
				if late.size() > 6:
					late.pop_front()
				for a in keys:
					hold(a, a == want and not bad)
			"rock":
				var side: int = (g.get("SWAYS") as Array)[int(g.get("_step")) % 10]
				var on: bool = float(g.get("t")) > 0.35 and float(g.get("t")) < 1.5 and not (bad and int(g.get("_step")) < 2)
				hold(&"move_left", on and side < 0)
				hold(&"move_right", on and side > 0)
	for a in keys:
		hold(a, false)
	mark("out: eaten %s licks %s bumps %s most %s good %s" % [g.get("eaten"), g.get("licks"), g.get("bumps"), g.get("most"), g.get("good")])


func _crash() -> void:
	await _lamps_or_seat("crash")


## Holds it a fifth of a second late; pushes who is in the way and stays off the dark; runs. --bad: stands there.
func _come_down() -> void:
	var g: Node3D = tale.get("crash")
	var seen: Array = []
	var now := 0
	var was := ""
	while tale.get("mode") == "crash":
		await process_frame
		now += int(root.get_process_delta_time() * 1000.0)
		var part: String = g.get("part")
		if part != was:
			mark("part %s, falls %s saved %s hits %s" % [part, g.get("falls"), g.get("saved"), g.get("hits")])
			was = part
			for a: StringName in [&"move_left", &"move_right", &"move_forward", &"sprint"]:
				if InputMap.has_action(a):
					hold(a, false)
		if not idle() or bad:
			continue
		match part:
			"hold":
				seen.append([now, float(g.get("lean")) + 0.35 * float(g.get("speed"))])
				while seen.size() > 1 and int(seen[1][0]) <= now - 200:
					seen.pop_front()
				hold(&"move_left", float(seen[0][1]) > 0.07)
				hold(&"move_right", float(seen[0][1]) < -0.07)
			"fall":
				var here: Vector2 = place.call("here")
				var goal := here
				# The next one in the way who can still be reached.
				for i in (g.get("FALLS") as Array).size():
					var f: Array = g.get("FALLS")[i]
					var left: float = float(g.call("lands", i)) - float(g.get("t"))
					var at := Vector2(float(f[0]) * 5.6, (g.get("COL_Z") as Array)[f[1]])
					if int(f[2]) >= 0 and not (-1 - i) in (g.get("_done") as Array) and left > at.distance_to(here) / 5.0 + 0.3:
						goal = at
						break
				for i in (g.get("FALLS") as Array).size():
					var f: Array = g.get("FALLS")[i]
					var left: float = float(g.call("lands", i)) - float(g.get("t"))
					var z: float = (g.get("COL_Z") as Array)[f[1]]
					if left > 0.0 and left < 1.1 and (g.call("strip", f[0], f[1]) as Rect2).grow(0.4).has_point(here):
						goal = Vector2(here.x, z + (2.6 if here.y > z else -2.6))
				var far := goal.distance_to(here) > 0.7
				if far:
					aim(place.call("at", goal.x, goal.y))
				hold(&"move_forward", far)
				hold(&"sprint", far)
			"run":
				aim(place.call("at", 0.0, 60.0))
				hold(&"move_forward", true)
				hold(&"sprint", true)
	for a: StringName in [&"move_left", &"move_right", &"move_forward", &"sprint"]:
		if InputMap.has_action(a):
			hold(a, false)
	mark("out: falls %s saved %s hits %s" % [g.get("falls"), g.get("saved"), g.get("hits")])
