extends SceneTree
## CLOUDSDALE PLAYED (world/cloud_shift.gd) by a bot with keys: the field, the ride, the steps, the three
## yards, the chute, the evening, home, and the morning after. A picture every `--every` seconds.
##   -- --out=<abs> [--from=field|climb|snow|storm|wind|load|home|morning|daily] [--to=<same>] [--every=0.5]
##      [--wide=640] [--load=snow|rain|storm|white] [--sent] [--free] [--skip]     CLOUD_DONE
var ev: Object = load("res://test_input/real_input.gd")
const ORDER := ["field", "climb", "snow", "storm", "wind", "load", "home", "morning", "daily"]
const LOADS := ["snow", "rain", "storm", "white"]
var out := ""
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var city: Node3D
var tale: Node3D
var work: Node3D
var feel: Node3D
var every := 0.5
var wide := 640
var what := "snow"
var t0 := 0
var _n := 0
var _held := {}
var _worst := 0.0
var _draws := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var from := "field"
	var to := "daily"
	var args := OS.get_cmdline_user_args()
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
		elif a.begins_with("--load="):
			what = a.substr(7)
	DirAccess.make_dir_recursive_absolute(out)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	# (Without a picture the ranch hears no keys unless told to.)
	ranch.set("_interactive", true)
	player = ranch.get("player")
	rig = ranch.get("_rig")
	city = ranch.call("cloudsdale")
	tale = city.get("shift")
	work = tale.get("stations")
	city.set("force_open", true)
	if "--sent" in args:
		tale.call("set_val", ranch.get("DELIVERED_IDS_VAR"), ["rainbowdash", "berrypunch"])
	if "--free" in args:
		tale.call("set_flag", "heist_end")
	if "--skip" in args:
		_skipper()
	(ranch.get("_world") as Object).call("set_elapsed", 4 * 1200.0 + 200.0)
	await create_timer(1.0).timeout
	t0 = Time.get_ticks_msec()
	_film()
	var i := ORDER.find(from)
	if i > 0:
		await _jump_in(i)
	while i < ORDER.size():
		mark("BEGIN " + ORDER[i])
		await call("_" + ORDER[i])
		if ORDER[i] == to:
			break
		i += 1
	mark("END")
	for a: StringName in _held.keys():
		hold(a, false)
	print("CLOUD worst frame %.0f ms, most draws %d" % [_worst, _draws])
	print("CLOUD flags met=%s snow=%s storm=%s wind=%s done=%s hers=%s who=%s order=%s flakes=%s best bounce=%s" % (["cloud_met", "cloud_snow", "cloud_storm", "cloud_wind", "cloud_done", "cloud_hers"].map(func(f: String) -> bool: return tale.call("flag", f)) + [tale.call("val", "cloud_her", ""), tale.call("val", "cloud_order", []), tale.call("val", "cloud_flakes", []), feel.get("best") if feel != null else 0]))
	print("CLOUD_DONE")
	quit()


## Straight to a station, as if the rest had been done.
func _jump_in(i: int) -> void:
	if ORDER[i] in ["morning", "daily"]:
		tale.call("set_flag", "cloud_met")
		tale.call("set_flag", "cloud_done")
		tale.call("set_flag", "cloud_hers")
		tale.call("set_val", "cloud_flakes", ["00-01-12-21-31", "10-22-31-42", "02-11-20-32"])
		tale.call("set_val", "cloud_day", 4)
		if ORDER[i] == "morning":
			tale.call("order", StringName(what))
		return
	city.call("show_for_probe")
	feel = city.get("feel")
	for k in i:
		if ORDER[k] in ["snow", "storm", "wind"]:
			tale.call("set_flag", "cloud_" + ORDER[k])
	var seat := (load("res://world/game_props.gd") as Script).call("make_cloud", &"cl_step") as Node3D
	tale.add_child(seat)
	tale.set("_lift", seat)
	seat.global_position = tale.call("_dock_at")
	tale.set("guide", tale.call("_actor", null, tale.call("guide_id")))
	(tale.get("guide") as StageActor).flight.take_off(0.1)
	tale.call("_show_folk", true)
	tale.call("tick", 1, 4)
	await tale.call("_arrive", false)
	if i > 1:
		tale.set("mode", "shift")
		place(Vector3(0, 9, 16), 0.0)
	await create_timer(0.6).timeout


func place(p: Vector3, yaw: float) -> void:
	ranch.call("_place_player", city.call("at", p), yaw)


func mark(s: String) -> void:
	print("CLOUD %6.1f s  #%d %s" % [(Time.get_ticks_msec() - t0) / 1000.0, _n, s])


## Is she between the lens and you while you play? COVER <mode> <share of the time> of how many frames, once a mode ends.
var _cov := {}
func _covered() -> void:
	var g := tale.get("guide") as StageActor
	var lens := root.get_viewport().get_camera_3d()
	if g == null or not g.visible or lens == null or Cinematic.is_playing() or not bool(city.get("inside")):
		return
	var you: Vector3 = ranch.get("player").global_position + Vector3(0, 0.9, 0)
	var her := g.global_position + Vector3(0, 0.8, 0)
	var way := you - lens.global_position
	var k := clampf((her - lens.global_position).dot(way) / way.length_squared(), 0.0, 1.0)
	var c: Array = _cov.get_or_add(String(tale.get("mode")), [0, 0, 99.0])
	c[1] += 1
	var near := her.distance_to(lens.global_position + way * k)
	c[2] = minf(c[2], near)
	if near < 1.3 and k > 0.05:
		c[0] += 1
	if c[1] % 600 == 0:
		print("COVER %s %.1f %% of %d, nearest %.1f m" % [tale.get("mode"), 100.0 * c[0] / c[1], c[1], c[2]])


func _film() -> void:
	var next := 0
	while true:
		await process_frame
		_worst = maxf(_worst, root.get_process_delta_time() * 1000.0)
		# With nopony at the screen the ranch leaves its slow round of the places out.
		if DisplayServer.get_name() == "headless" and Engine.get_process_frames() % 24 == 0:
			var w: Object = ranch.get("_world")
			tale.call("tick", w.call("phase"), w.call("cycle_index"))
		_covered()
		if bool(city.get("inside")):
			var d := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			if d > _draws + 40:
				mark("draws %d" % d)
			_draws = maxi(_draws, d)
		if every > 0.0 and Time.get_ticks_msec() >= next and DisplayServer.get_name() != "headless":
			next = Time.get_ticks_msec() + int(every * 1000.0)
			var img := preload("res://scenes/test/shot_image.gd").of(root)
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
	await physics_frame
	await physics_frame
	ev.release(a)


func here() -> Vector3:
	return player.global_position - (city.get("o") as Vector3)


func aim(to: Vector3) -> void:
	var d := to - player.global_position
	rig.call("reset_look", atan2(-d.x, -d.z))


func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Hold forward toward a place in the city until there.
func walk(to: Vector3, near := 0.9, limit := 20.0, hop := false, stop := Callable()) -> bool:
	var goal: Vector3 = city.call("at", to)
	var end := Time.get_ticks_msec() + int(limit * 1000.0)
	while Time.get_ticks_msec() < end:
		await physics_frame
		if stop.is_valid() and bool(stop.call()):
			break
		if Cinematic.is_playing():
			hold(&"move_forward", false)
			continue
		if flat(goal, player.global_position) < near:
			hold(&"move_forward", false)
			hold(&"jump", false)
			return true
		aim(goal)
		hold(&"move_forward", true)
		hold(&"jump", hop)
	hold(&"move_forward", false)
	hold(&"jump", false)
	if limit > 3.0 and not stop.is_valid():
		mark("STUCK going to %s at %s" % [to, here()])
	return false


func until(f: Callable, limit := 60.0) -> bool:
	var end := Time.get_ticks_msec() + int(limit * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
		if bool(f.call()):
			return true
	mark("GAVE UP waiting, mode=%s busy=%s at %s" % [tale.get("mode"), tale.get("_busy"), here()])
	return false


func idle() -> bool:
	return not Cinematic.is_playing() and not bool(tale.get("_busy")) and not bool(tale.get("_riding"))


func _field() -> void:
	var f: Vector2 = city.get("FIELD")
	var y := func(x: float, z: float) -> float: return float((ranch.get("rnl_world") as Object).call("surface_at", x, z))
	ranch.call("_place_player", Vector3(f.x + 16.0, y.call(f.x + 16.0, f.y + 2.0) + 0.3, f.y + 2.0), PI * 0.5)
	await until(func() -> bool: return tale.get("_wait") != null, 6.0)
	await create_timer(1.5).timeout
	mark("a cloud in the field; lead=%s" % (tale.call("lead") != null))
	var end := Time.get_ticks_msec() + 9000
	while flat(player.global_position, Vector3(f.x, 0, f.y)) > 4.0 and Time.get_ticks_msec() < end:
		await physics_frame
		aim(Vector3(f.x, 0, f.y))
		hold(&"move_forward", true)
	hold(&"move_forward", false)
	mark("offer=%s" % city.call("offer", player.global_position))
	await create_timer(1.6).timeout
	await tap(&"interact")
	if not await until(func() -> bool: return Cinematic.is_playing(), 4.0):
		mark("E did nothing")
		city.call("use")
	await until(func() -> bool: return tale.get("mode") == "climb" and idle(), 90.0)
	feel = city.get("feel")


func _climb() -> void:
	var way: Array = (city.get("STEPS") as Array).duplicate()
	way.append(Vector3(0, 8, 21))
	await walk(Vector3(0.4, 0, 54.0), 0.8, 9.0)
	for i in way.size():
		await up_to(way[i], way[i - 1] if i > 0 else Vector3(0.4, 0, 54.0))
	mark("up at %s" % here())
	await until(func() -> bool: return tale.get("mode") == "shift" and idle(), 30.0)


## Bounce on the spot with the key held until it throws her high, then go.
func up_to(to: Vector3, from: Vector3) -> void:
	for go in 6:
		var end := Time.get_ticks_msec() + 5000
		hold(&"jump", true)
		var ups := 0
		var was := 0.0
		while Time.get_ticks_msec() < end:
			await physics_frame
			var v: float = player.velocity.y
			if v > was + 4.0:
				ups += 1
				if ups >= 2:
					break
			was = v
			var g: Vector3 = city.call("at", from)
			aim(g)
			hold(&"move_forward", flat(g, player.global_position) > 0.7)
		await walk(to, 0.8, 2.6, true)
		if absf(here().y - to.y) < 3.5 and flat(player.global_position, city.call("at", to)) < 2.2 and here().y > to.y - 0.6:
			return
		await create_timer(2.0).timeout
	mark("STUCK under %s at %s" % [to, here()])


## Bounce where she is, on the beat, until `stop`.
func bounce(stop: Callable, limit := 20.0, over := Vector3.INF) -> void:
	var end := Time.get_ticks_msec() + int(limit * 1000.0)
	while Time.get_ticks_msec() < end and not bool(stop.call()):
		await physics_frame
		if over != Vector3.INF:
			var g: Vector3 = city.call("at", over)
			aim(g)
			hold(&"move_forward", flat(g, player.global_position) > 0.45)
		var y: float = player.global_position.y - (city.call("at", over).y if over != Vector3.INF else player.global_position.y)
		if player.is_on_floor() or player.velocity.y < -1.0 and y < -player.velocity.y * 0.09:
			await tap(&"jump")
	hold(&"move_forward", false)


func _snow() -> void:
	await walk(Vector3(-13, 8, 8), 1.0, 12.0)
	await walk(Vector3(-24, 8, 8), 1.0, 12.0)
	mark("snow yard")
	await create_timer(1.0).timeout
	for i: int in [1, 3, 2]:
		var pad: Node3D = (work.get("_pads") as Array)[i]
		await until(func() -> bool: return work.get("_flake") != null, 8.0)
		var made: int = (work.get("_made") as Array).size()
		await walk(pad.position, 0.6, 6.0, true)
		await bounce(func() -> bool: return (work.get("_made") as Array).size() > made or bool(work.call("is_done", &"snow")), 25.0, pad.position)
		mark("flakes %d %s" % [(work.get("_made") as Array).size(), tale.call("val", "cloud_flakes", [])])
	# The first one over again: it will not have it.
	await create_timer(3.0).timeout
	mark("snow done=%s" % work.call("is_done", &"snow"))


func _storm() -> void:
	await walk(Vector3(-13, 8, 8), 1.0, 10.0)
	await walk(Vector3(13, 8, 5), 1.0, 12.0)
	await walk(Vector3(22, 8, 8), 1.0, 12.0)
	mark("storm yard")
	await create_timer(1.0).timeout
	var end := Time.get_ticks_msec() + 170000
	var said := -1
	while not bool(work.call("is_done", &"storm")) and Time.get_ticks_msec() < end:
		await physics_frame
		var g: int = work.get("_goal")
		if g != said:
			said = g
			mark("chain of %d" % [3, 5, 7][g])
		if bool(work.get("_striking")):
			hold(&"move_forward", false)
			continue
		var them: Array = work.get("_storm")
		var c: Vector3 = city.call("at", city.get("THUNDER"))
		var at: Array = work.call("_live")
		var best := 0
		var group: Array = []
		for i in at.size():
			if (at[i] as Vector3).y > -999.0:
				var l: Array = work.call("linked", at, i, 4.3)
				if l.size() > group.size():
					group = l
					best = i
		if group.size() >= [3, 5, 7][g]:
			var l: Node3D = them[best]
			await walk(l.global_position - (city.get("o") as Vector3), 2.5, 5.0)
			mark("bucking, %d linked" % group.size())
			city.call("use")
			await create_timer(0.8).timeout
			continue
		# The nearest one not in it: from behind, toward the middle of it.
		var mid := Vector3.ZERO
		for i: int in group:
			mid += (at[i] as Vector3) / group.size()
		if group.is_empty():
			mid = c
		var pick := -1
		var bd := INF
		for i in at.size():
			if not group.has(i) and (at[i] as Vector3).y > -999.0 and flat(at[i], player.global_position) < bd:
				bd = flat(at[i], player.global_position)
				pick = i
		if pick < 0:
			continue
		var l: Node3D = them[pick]
		var t1 := Time.get_ticks_msec() + 7000
		while Time.get_ticks_msec() < t1 and not bool(work.get("_striking")) and flat(l.global_position, mid) > 3.6:
			await physics_frame
			var way := (l.global_position - mid)
			way.y = 0.0
			way = way.normalized()
			var p := player.global_position - l.global_position
			p.y = 0.0
			var goal := l.global_position + way * 2.2
			if p.length() > 0.1 and p.normalized().dot(way) > 0.8:
				goal = mid
			elif p.length() < 2.6 and p.normalized().dot(way) < 0.3:
				var side := Vector3(-way.z, 0, way.x)
				goal = l.global_position + side * 3.0 * (1.0 if p.dot(side) > 0.0 else -1.0) + way
			aim(goal)
			hold(&"move_forward", true)
		hold(&"move_forward", false)
	mark("storm done=%s" % work.call("is_done", &"storm"))
	await create_timer(1.5).timeout


func _wind() -> void:
	await walk(Vector3(21, 8, 8), 1.2, 14.0)
	await walk(Vector3(12, 8, 7), 1.2, 14.0)
	await walk(Vector3(5.0, 8, 0.0), 1.2, 14.0)
	await walk(Vector3(0, 8, -5.0), 1.0, 14.0)
	await walk(Vector3(0.0, 8, -10.0), 1.0, 14.0)
	await walk(Vector3(11, 8, -21), 1.2, 14.0)
	await walk(Vector3(15.5, 8, -27.5), 1.0, 14.0)
	await _get_on()
	var end := Time.get_ticks_msec() + 150000
	var said := 0
	var g: Vector3 = city.call("at", city.get("GATE"))
	while not bool(work.call("is_done", &"wind")) and Time.get_ticks_msec() < end:
		await physics_frame
		var ride: Node3D = feel.get("riding")
		if ride == null:
			await _get_on()
			continue
		if int(work.get("_home")) != said:
			said = work.get("_home")
			mark("in: %d" % said)
		var pick: Node3D = null
		var bd := INF
		for l: Node3D in work.get("_herd"):
			var d := flat(l.global_position, g) + 0.6 * flat(l.global_position, ride.global_position)
			if d < bd:
				bd = d
				pick = l
		if pick == null:
			continue
		var way := pick.global_position - g
		way.y = 0.0
		way = way.normalized()
		var goal := pick.global_position + way * 5.0
		if flat(goal, ride.global_position) < 2.6:
			goal = pick.global_position
		aim(goal)
		hold(&"move_forward", true)
	hold(&"move_forward", false)
	mark("wind done=%s" % work.call("is_done", &"wind"))


func _get_on() -> void:
	for l: Node3D in work.get("_mounts"):
		if flat(l.global_position, player.global_position) < 14.0:
			await walk(l.global_position - (city.get("o") as Vector3), 0.4, 5.0, true, func() -> bool: return feel.get("riding") != null)
			break
	await create_timer(0.3).timeout
	mark("riding=%s at %s" % [feel.get("riding") != null, here()])
	if feel.get("riding") == null and here().z > -6.0:
		await walk(Vector3(15.5, 8, -27.5), 1.0, 14.0)


func _load() -> void:
	if tale.get("mode") != "load":
		await until(func() -> bool: return tale.get("mode") == "load", 20.0)
	await until(func() -> bool: return idle(), 30.0)
	await create_timer(1.8).timeout
	var i := LOADS.find(what)
	await walk(Vector3(-6.8, 8, -26.0 - 4.4 + 4.4 * i), 0.8, 10.0)
	if city.call("offer", player.global_position) == "":
		mark("  nothing: on=%s held=%s bucking=%s scoop=%s riding=%s loads=%s" % [feel.get("on"), feel.get("held"), feel.get("_bucking"), feel.get("_scooping"), feel.get("riding"), (feel.get("loose") as Array).map(func(l: Node3D) -> String: return "%s %s %s" % [l.get("kind"), (l.global_position - (city.get("o") as Vector3)).round(), l.get("tag")])])
	mark("at the %s; offer=%s" % [what, city.call("offer", player.global_position)])
	await tap(&"interact")
	if not await until(func() -> bool: return tale.get("mode") != "load", 4.0):
		mark("E did nothing")
		city.call("use")
	await until(func() -> bool: return tale.get("mode") in ["home", "vat"] and idle(), 150.0)
	if tale.get("mode") == "vat":
		# From the second shift on the vat is hers (world/cloud_vat.gd): up to the front of it, and the lid.
		await create_timer(1.0).timeout
		var vat: Vector3 = (tale.get("vat") as Node3D).global_position - (city.get("o") as Vector3)
		await walk(Vector3(4.6, 8, vat.z + 5.0), 1.0, 14.0)
		await walk(Vector3(vat.x, 8, vat.z + 2.2), 0.7, 10.0, false, func() -> bool: return city.call("offer", player.global_position) == "lift the lid")
		mark("the vat: offer=%s at %s" % [city.call("offer", player.global_position), here()])
		await tap(&"interact")
		await until(func() -> bool: return tale.get("mode") == "home" and idle(), 90.0)
		mark("poured %s times" % tale.call("val", "cloud_poured", 0))
	mark("the evening is over")


func _home() -> void:
	await walk(Vector3(-4.5, 8, -13.0), 1.2, 12.0)
	await walk(Vector3(0.0, 8, -10.0), 1.0, 12.0)
	await walk(Vector3(0.0, 8, -5.0), 1.0, 12.0)
	await walk(Vector3(-4.0, 8, 0.0), 1.2, 12.0)
	await walk(Vector3(-4.0, 8, 6.0), 1.4, 12.0)
	await walk(Vector3(0.0, 8, 19.0), 1.2, 12.0)
	await walk(Vector3(2.4, 8, 24.0), 0.8, 14.0, false, func() -> bool: return city.call("offer", player.global_position) == "ride home")
	mark("offer=%s at %s" % [city.call("offer", player.global_position), here()])
	await tap(&"interact")
	if not await until(func() -> bool: return Cinematic.is_playing(), 4.0):
		mark("E did nothing")
		city.call("use")
	await until(func() -> bool: return not bool(city.get("inside")) and idle(), 60.0)
	mark("home at %s phase=%d hers=%s" % [player.global_position, (ranch.get("_world") as Object).call("phase"), tale.call("flag", "cloud_hers")])
	await create_timer(5.0).timeout


func _morning() -> void:
	(ranch.get("_world") as Object).call("set_elapsed", 5 * 1200.0 + 110.0)
	ranch.call("_place_player", Vector3(-108.0, float((ranch.get("rnl_world") as Object).call("surface_at", -108.0, 2.0)) + 0.3, 2.0), -PI * 0.5)
	tale.call("tick", 0, 5)
	await create_timer(1.0).timeout
	mark("weather=%d snowing=%s" % [(ranch.get("_world") as Object).call("weather"), (ranch.get("_world") as Object).call("snowing")])
	var snow: Node3D = tale.get("_snow_day")
	if "--fast" in OS.get_cmdline_user_args() and (ranch.get("_world") as Object).call("snowing"):
		snow.set("deep", 0.85)
	await create_timer(6.0).timeout
	for p: Vector3 in [Vector3(-75, 0, 6), Vector3(-60, 0, 20), Vector3(-20, 0, 6)]:
		ranch.call("_place_player", Vector3(p.x, float((ranch.get("rnl_world") as Object).call("surface_at", p.x, p.z)) + 0.3, p.z), -PI * 0.5)
		await create_timer(4.0).timeout
	mark("the morning after")


func _daily() -> void:
	(ranch.get("_world") as Object).call("set_elapsed", 5 * 1200.0 + 200.0)
	await _field_again()
	mark("today: %s" % [tale.get("want")])
	for s: StringName in tale.get("want"):
		if s == &"wind":
			place(Vector3(15.5, 9, -27.5), 0.0)
		elif s == &"storm":
			place(Vector3(22, 9, 8), 0.0)
		else:
			place(Vector3(-20, 9, 8), 0.0)
		await call("_" + String(s))
	await _load()
	await _home()


func _field_again() -> void:
	var f: Vector2 = city.get("FIELD")
	ranch.call("_place_player", Vector3(f.x + 16.0, float((ranch.get("rnl_world") as Object).call("surface_at", f.x + 16.0, f.y + 2.0)) + 0.3, f.y + 2.0), PI * 0.5)
	await until(func() -> bool: return tale.get("_wait") != null, 6.0)
	await create_timer(1.0).timeout
	var end := Time.get_ticks_msec() + 9000
	while flat(player.global_position, Vector3(f.x, 0, f.y)) > 4.0 and Time.get_ticks_msec() < end:
		await physics_frame
		aim(Vector3(f.x, 0, f.y))
		hold(&"move_forward", true)
	hold(&"move_forward", false)
	await create_timer(2.5).timeout
	city.call("use")
	await until(func() -> bool: return Cinematic.is_playing(), 4.0)
	await until(func() -> bool: return bool(city.get("inside")) and idle(), 90.0)
	feel = city.get("feel")


## Every scene let go of after most of a second, as a held Esc does.
func _skipper() -> void:
	while true:
		await process_frame
		if tale != null and Cinematic.is_playing():
			await create_timer(0.7).timeout
			if Cinematic.is_playing():
				Cinematic.shared(self).skip()
