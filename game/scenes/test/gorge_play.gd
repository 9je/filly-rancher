extends SceneTree
## GHASTLY GORGE PLAYED by a bot with keys: over the field and in, the first look, the race, the rock, the slide, the end; the nest,
## home; and one run against the clock.
##   -- --out=<abs> [--from=walk|race|flee|nest|timed|home|maud] [--to=<same>] [--every=0.5] [--wide=640] [--careless] (runs into all of it)
##      [--skip] (no films)     GORGE_PLAY_DONE
##   --from=edge: only what is not meant to happen: down the gap on both sides, off in the middle of the race, off with her still
##      pinned, night, her sent away, put home by something else (--dig: Maud's morning broken off instead).  Prints GORGE_EDGE ok / BAD.
var ev: Object = load("res://test_input/real_input.gd")
const ORDER := ["walk", "race", "flee", "nest", "timed", "home"]
var out := ""
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var gorge: Node3D
var tale: Node3D
var race: Node3D
var every := 0.5
var wide := 640
var careless := false
var t0 := 0
var bites := 0
var _n := 0
var _held := {}
var _slow := []
var _draws := 0
var _low := 1e9


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var from := "walk"
	var to := "home"
	for a in OS.get_cmdline_user_args():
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
		careless = careless or a == "--careless"
	DirAccess.make_dir_recursive_absolute(out)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	rig = ranch.get("_rig")
	gorge = ranch.call("ghastly_gorge")
	tale = gorge.get("story")
	race = gorge.get("race")
	race.connect("caught", func() -> void:
		bites += 1
		mark("BITTEN at %s" % here()))
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 * 2 + 330.0)
	await create_timer(1.0).timeout
	t0 = Time.get_ticks_msec()
	_film()
	if "--skip" in OS.get_cmdline_user_args():
		_skipper()
	var i := ORDER.find(from)
	if i > 0 or from == "edge":
		tale.call("set_flag", "gorge_seen")
		if i > 2:
			tale.call("set_flag", "gorge_met")
			tale.call("set_flag", "gorge_done")
		gorge.call("show_for_probe", 0.0, 44.0)
		await create_timer(1.0).timeout
	if from == "edge":
		await _edge()
		i = ORDER.size()
	if from == "maud":
		await _maud()
		i = ORDER.size()
	while i < ORDER.size():
		mark("BEGIN " + ORDER[i])
		await call("_" + String(ORDER[i]))
		if ORDER[i] == to:
			break
		i += 1
	mark("END")
	for a: StringName in _held.keys():
		hold(a, false)
	_slow.sort()
	_slow.reverse()
	print("GORGE_PLAY frames over 33 ms: %d, worst %s, most draws %d, lowest she was %.1f, bites %d" % [_slow.size(), str(_slow.slice(0, 8)), _draws, _low, bites])
	if every > 0.0 and DisplayServer.get_name() != "headless":
		# (What gpu_run.sh waits for.)
		preload("res://scenes/test/shot_image.gd").of(root).save_jpg(out.path_join("end.jpg"), 0.86)
	print("GORGE_PLAY_DONE")
	quit()


func _skipper() -> void:
	while true:
		await create_timer(0.4).timeout
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()


func mark(s: String) -> void:
	print("GORGE %6.1f f%04d  %s" % [(Time.get_ticks_msec() - t0) / 1000.0, _n, s])


func _film() -> void:
	var next := 0.0
	var t := 0.0
	var last := Time.get_ticks_usec()
	var shot := false
	while true:
		await process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		# (A frame that saved a picture is the probe's own.)
		if ms > 33.4 and not shot:
			_slow.append(roundi(ms))
			if ms > 60.0:
				mark("frame %.0f ms" % ms)
		shot = false
		t += root.get_process_delta_time()
		if bool(gorge.get("inside")):
			_draws = maxi(_draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			_low = minf(_low, float(gorge.call("local", player.global_position).y))
		if every > 0.0 and t >= next and DisplayServer.get_name() != "headless":
			next = t + every
			shot = true
			var img: Image = preload("res://scenes/test/shot_image.gd").of(root)
			if img == null:
				continue
			img.resize(wide, wide * 9 / 16, Image.INTERPOLATE_BILINEAR)
			img.save_jpg(out.path_join("f_%04d.jpg" % _n), 0.86)
			_n += 1


func hold(a: StringName, on: bool) -> void:
	if bool(_held.get(a, false)) == on:
		return
	_held[a] = on
	if DisplayServer.get_name() == "headless":
		if on:
			Input.action_press(a)
		else:
			Input.action_release(a)
	elif on:
		ev.press(a)
	else:
		ev.release(a)


func tap() -> void:
	if DisplayServer.get_name() == "headless":
		tale.call("use")
		await create_timer(0.2).timeout
		return
	ev.press(&"interact")
	await process_frame
	await process_frame
	ev.release(&"interact")
	await create_timer(0.12).timeout


func here() -> Vector2:
	return gorge.call("here")


func walk(to: Vector2, near := 0.8, stop := Callable(), limit := 30.0, sprint := false) -> bool:
	return await walk_w(gorge.call("place", Vector3(to.x, 0, to.y)), near, stop, limit, sprint)


## Hold forward toward a place till she is there. In the race she looks where she is going: waits for a wind, and for an eel.
func walk_w(goal: Vector3, near := 0.8, stop := Callable(), limit := 30.0, sprint := false) -> bool:
	var end := Time.get_ticks_msec() + int(limit * 1000.0)
	var was := player.global_position
	var still := 0
	var dodge := 0
	var side := 1.0
	while Time.get_ticks_msec() < end:
		await physics_frame
		still = still + 1 if was.distance_to(player.global_position) < 0.02 and _held.get(&"move_forward", false) else 0
		was = player.global_position
		if stop.is_valid() and bool(stop.call()):
			hold(&"move_forward", false)
			return true
		if Cinematic.is_playing() or bool(race.call("is_held")):
			hold(&"move_forward", false)
			continue
		var d := goal - player.global_position
		if Vector2(d.x, d.z).length() < near:
			hold(&"move_forward", false)
			return true
		if not careless and _wait_for_it():
			hold(&"move_forward", false)
			continue
		if still > 40:
			still = 0
			dodge = 45
			side = -side
		dodge -= 1
		rig.call("reset_look", atan2(-d.x, -d.z) + (1.3 * side if dodge > 0 else 0.0))
		hold(&"sprint", sprint)
		hold(&"move_forward", true)
	hold(&"move_forward", false)
	if limit > 2.0:
		mark("STUCK going to %s, at %s y=%.2f" % [gorge.call("local", goal), here(), player.global_position.y])
		for c in player.get_slide_collision_count():
			print("GORGE    against %s" % ranch.get_path_to(player.get_slide_collision(c).get_collider() as Node))
	return false


## An eel just ahead that shows its eyes or is out.
func _wait_for_it() -> bool:
	if not bool(gorge.get("inside")):
		return false
	var q := here()
	for e: Node3D in race.get("eels"):
		var dz := e.position.z - q.y
		if dz > 1.6 and dz < 3.6 and e.get("state") in [&"warn", &"lunge", &"hold"]:
			return true
	return false


func until(f: Callable, limit := 60.0) -> bool:
	var end := Time.get_ticks_msec() + int(limit * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
		if bool(f.call()):
			return true
	mark("GAVE UP waiting: state=%s busy=%s at %s" % [tale.get("state"), tale.get("_busy"), here()])
	return false


func free_() -> bool:
	return not Cinematic.is_playing() and not bool(tale.get("_busy"))


func _through(away: bool) -> void:
	var m: Vector3 = gorge.get("MOUTH")
	var t: Array = gorge.get("TUNNEL")
	for k in t.size():
		var i := k if away else t.size() - 1 - k
		var add: Vector3 = gorge.get("AWAY") if bool(gorge.get("inside")) else Vector3.ZERO
		var was: bool = gorge.get("inside")
		await walk_w(m + add + Vector3(t[i].y, 0, -t[i].x), 0.8, func() -> bool: return bool(gorge.get("inside")) != was, 10.0)


func _walk() -> void:
	var rnl: Object = ranch.get("rnl_world")
	ranch.call("_place_player", Vector3(70.0, float(rnl.call("surface_at", 70.0, 30.0)) + 0.2, 30.0), -PI * 0.5)
	await create_timer(1.0).timeout
	await walk_w(Vector3(118.0, 0, 30.0), 1.0)
	mark("at the mouth, built=%s" % gorge.get("_built"))
	await _through(true)
	mark("through at %s" % here())
	await walk(Vector2(0.0, 9.0), 0.8, func() -> bool: return Cinematic.is_playing())
	await create_timer(0.6).timeout
	await until(free_, 30.0)
	await create_timer(1.5).timeout
	await _down()


func _down() -> void:
	for q: Vector2 in [Vector2(-5, 11), Vector2(-9, 17), Vector2(-10.2, 34), Vector2(-7.6, 49)]:
		await walk(q, 1.2, Callable(), 14.0)
	mark("down at %s, y %.2f" % [here(), gorge.call("local", player.global_position).y])


func _race() -> void:
	await walk(Vector2(1.6, 49.6), 0.9)
	await until(func() -> bool: return tale.call("offer", player.global_position) != "", 6.0)
	mark("offer '%s'" % tale.call("offer", player.global_position))
	await create_timer(1.6).timeout
	await tap()
	await until(func() -> bool: return int(race.get("on")) == 2, 60.0)
	mark("go")
	await _course(false)
	mark("place %d, %.1f s, bites %d" % [race.get("place"), race.get("secs"), bites])
	await until(func() -> bool: return int(tale.get("state")) == 2 and free_(), 40.0)


const COURSE: Array[Vector2] = [Vector2(4.4, 73.5), Vector2(10.5, 81.0), Vector2(2.0, 89.5), Vector2(-6.4, 96.0), Vector2(-5.6, 104.0), Vector2(1.5, 109.0), Vector2(8.0, 116.6), Vector2(1.0, 124.0), Vector2(-2.0, 134.0),
	Vector2(-0.5, 138.0), Vector2(-2.0, 142.0), Vector2(-2.0, 147.0), Vector2(1.6, 150.0), Vector2(0.0, 153.4), Vector2(1.0, 157.5), Vector2(1.6, 162.0), Vector2(2.6, 167.0), Vector2(2.0, 174.0)]


func _course(whole: bool) -> void:
	var done := func() -> bool: return (int(race.get("on")) != 2 if whole else int(tale.get("state")) != 1)
	for q in COURSE:
		if q.y > here().y:
			if not await walk(q, 1.3, done, 16.0, true):
				mark("missed %s" % q)
	mark("out of the thorns %.1f s" % race.get("secs"))
	# Down the middle of the way, a few meters at a time (and again, if one of them sent her back).
	var end := Time.get_ticks_msec() + 90000
	while not bool(done.call()) and Time.get_ticks_msec() < end:
		var m: float = float(gorge.call("along", here())) + 4.0
		await walk(gorge.call("way", m), 1.0, done, 1.0, true)


func _flee() -> void:
	if int(tale.get("state")) != 2:
		mark("(straight to the rock)")
		tale.call("set_flag", "gorge_met")
		tale.call("_call_her")
		await create_timer(0.3).timeout
		tale.set("state", 1)
		race.call("line_up", [])
		race.set("with_others", true)
		tale.call("_fall")
		await create_timer(0.5).timeout
		await until(free_, 40.0)
	var rock := tale.get("_rock") as Node3D
	var her := tale.get("her") as Node3D
	var up := her.global_position.y - (gorge.call("at", -8.8, 254.6) as Vector3).y
	left("the fall", rock.visible and rock.position.z > 200.0 and up < 1.5 and not rock.find_children("*", "StaticBody3D", true, false).is_empty())
	await walk(Vector2(-6.6, 253.4), 0.5, func() -> bool: return bool(tale.call("_near_rock")))
	var k := 0
	while int(tale.get("state")) == 2 and k < 40:
		k += 1
		await tap()
		await create_timer(0.7).timeout
	mark("%d pushes" % k)
	await until(func() -> bool: return int(tale.get("state")) == 3 and free_(), 40.0)
	mark("run!")
	await create_timer(2.0).timeout
	left("the bridge", float((tale.get("_mother") as Node3D).get("out")) > 10.0 and float((tale.get("_wings") as Node).get("influence")) == 0.0)
	for q: Vector2 in [Vector2(-10.4, 262.0), Vector2(-10.0, 274.0), Vector2(-8.6, 283.0), Vector2(-6.4, 293.0)]:
		await walk(q, 1.2, func() -> bool: return int(tale.get("state")) != 3, 12.0, true)
	await until(func() -> bool: return int(tale.get("state")) == 0 and free_(), 60.0)
	mark("won: done=%s bits=%s" % [tale.call("flag", "gorge_done"), (ranch.get("_economy") as Object).get("bits")])
	await create_timer(1.5).timeout


## Skipped or seen, a film leaves the same behind it.
func left(what: String, ok: bool) -> void:
	print("GORGE_FILM %s %s" % [what, "ok" if ok else "BAD"])


func _nest() -> void:
	ranch.call("_place_player", gorge.call("at", -4.0, 157.0, 0.2), 0.0)
	for q: Vector2 in [Vector2(-9.0, 158.0), Vector2(-15.0, 159.8), Vector2(-20.0, 162.0), Vector2(-26.0, 164.4)]:
		await walk(q, 0.9, Callable(), 12.0)
	await create_timer(1.5).timeout
	mark("at the nest %s: flag %s" % [here(), tale.call("flag", "gorge_nest")])
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 * 5 + 330.0)
	await create_timer(2.5).timeout
	mark("three days on: hatched %s, offer '%s'" % [tale.call("flag", "gorge_hatched"), tale.call("offer", player.global_position)])
	await tap()
	await create_timer(1.5).timeout


func _timed() -> void:
	ranch.call("_place_player", gorge.call("at", -2.0, 53.0, 0.2), -PI * 0.5)
	await create_timer(1.0).timeout
	mark("offer '%s'" % tale.call("offer", player.global_position))
	await tap()
	await until(func() -> bool: return int(race.get("on")) == 2, 10.0)
	bites = 0
	await _course(true)
	await create_timer(1.6).timeout
	mark("after it she is %.2f up" % ((tale.get("her") as Node3D).global_position.y - (gorge.call("at", -6.6, 300.0) as Vector3).y))
	mark("the run: %.1f s, bites %d, best %s" % [race.get("secs"), bites, tale.call("get_v", "gorge_best")])
	await create_timer(3.0).timeout


func _home() -> void:
	ranch.call("_place_player", gorge.call("at", -7.6, 47.0, 0.2), PI * 0.5)
	for q: Vector2 in [Vector2(-10.2, 34), Vector2(-9, 17), Vector2(-5, 11), Vector2(0, 7), Vector2(0, 0)]:
		await walk(q, 1.0, Callable(), 14.0)
	await _through(false)
	await walk_w(Vector3(114.0, 0, 30.0), 1.0)
	mark("home at %s, inside=%s, cast left %s" % [player.global_position, gorge.get("inside"), tale.get("_set")])
	await create_timer(1.0).timeout


## Maud's morning (world/gorge_maud.gd). --late: she is not shoved at the first and the third.
func _maud() -> void:
	tale.call("set_flag", "gorge_seen")
	tale.call("set_flag", "gorge_met")
	tale.call("set_flag", "gorge_done")
	tale.call("set_v", "gorge_done_day", 2)
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 * 4 + 330.0)
	gorge.call("show_for_probe", 0.0, 168.0)
	ranch.call("_place_player", gorge.call("at", 2.0, 170.0, 0.2), -PI * 0.5)
	var dig: Node3D = tale.get("dig")
	await until(func() -> bool: return int(dig.get("at")) == 1, 30.0)
	mark("she stands there, at the camp: day %d" % tale.call("day"))
	await create_timer(1.5).timeout
	await walk(Vector2(3.4, 178.0), 0.8, func() -> bool: return tale.call("offer", player.global_position) == "Talk")
	await tap()
	await until(func() -> bool: return int(dig.get("at")) > 1 and free_(), 40.0)
	var late := "--late" in OS.get_cmdline_user_args()
	var end := Time.get_ticks_msec() + 200000
	var was := -1
	while int(dig.get("at")) < 8 and Time.get_ticks_msec() < end:
		await physics_frame
		if bool(race.call("is_held")):
			hold(&"move_forward", false)
			continue
		var now := int(dig.get("at"))
		if now != was:
			was = now
			mark("maud %d, stone %d, got %d, hits %d, at %s" % [now, dig.get("n"), dig.get("got"), dig.get("hits"), here()])
		var her: Node3D = dig.get("maud")
		var p: Vector3 = gorge.call("local", her.global_position)
		var does := String(tale.call("offer", player.global_position))
		if does == "Pull" or does == "Shove" and not (late and int(dig.get("n")) in [0, 2]):
			hold(&"move_forward", false)
			await create_timer(0.5).timeout
			await tap()
			await create_timer(0.3).timeout
			continue
		# (Beside her, on the side she came from; and out of it, if she is to be eaten.)
		var off := 1.9 if not (late and int(dig.get("n")) in [0, 2] and now == 4) else 4.2
		await walk(Vector2(p.x, p.z - off), 0.7, Callable(), 0.25, here().distance_to(Vector2(p.x, p.z)) > 6.0)
	hold(&"move_forward", false)
	mark("the fifth: at %d, bites %d" % [dig.get("at"), bites])
	await walk(Vector2(-6.6, 244.6), 0.8, func() -> bool: return tale.call("offer", player.global_position) == "Pick it up")
	await tap()
	await until(func() -> bool: return int(dig.get("at")) == 9 and free_(), 40.0)
	var t := Time.get_ticks_msec()
	mark("home!")
	end = t + 90000
	while int(dig.get("at")) == 9 and here().y > 177.0 and Time.get_ticks_msec() < end:
		var ma: Node3D = dig.get("_ma")
		var ahead: float = here().y - ma.position.z
		if ahead > 1.0 and ahead < 5.0 and ma.get("state") in [&"warn", &"lunge", &"hold"] and not careless:
			hold(&"move_forward", false)
			await physics_frame
			continue
		if _wait_back():
			hold(&"move_forward", false)
			await physics_frame
			continue
		await walk(gorge.call("way", float(gorge.call("along", here())) - 4.0), 1.0, Callable(), 0.2, true)
	mark("before the thorns: at %d, hits %d, bites %d" % [dig.get("at"), dig.get("hits"), bites])
	for q: Vector2 in [Vector2(2.0, 174.0), Vector2(2.4, 167.0), Vector2(-1.8, 162.4), Vector2(-6.0, 158.6), Vector2(-9.0, 158.0), Vector2(-15.0, 159.8), Vector2(-20.0, 162.0), Vector2(-26.0, 164.4)]:
		await walk(q, 0.9, func() -> bool: return int(dig.get("at")) != 9, 12.0, true)
	await until(func() -> bool: return int(dig.get("at")) == 1 and free_(), 40.0)
	left("maud", int(tale.call("get_v", "gorge_maud")) == 1 and (dig.get("_brought") as Node3D).visible and int(tale.get("state")) == 0 and int(race.get("on")) == 0 and not bool(race.get("homeward")) and (race.get("taken") as Dictionary).is_empty())
	left("the mother is back in her gap", (tale.get("_mother") as Node3D).position.z > 260.0 and float((tale.get("_mother") as Node3D).get("out")) > 10.0)
	mark("done: hits %d, bites %d, bits %s" % [dig.get("hits"), bites, (ranch.get("_economy") as Object).get("bits")])
	await create_timer(2.5).timeout


func _wait_back() -> bool:
	for e: Node3D in race.get("eels"):
		var dz := here().y - e.position.z
		if dz > 1.6 and dz < 3.6 and e.get("state") in [&"warn", &"lunge", &"hold"]:
			return true
	return false


func _is(what: String, ok: bool) -> void:
	print("GORGE_EDGE %s %s" % ["ok  " if ok else "BAD ", what])


func _at(x: float, z: float, secs := 1.0) -> void:
	ranch.call("_place_player", gorge.call("at", x, z, 0.3), -PI * 0.5)
	await create_timer(secs).timeout


## Out by the tunnel and in again.
func _out_and_in(back := true) -> void:
	await _at(0.0, 1.5, 0.3)
	await _through(false)
	await create_timer(0.6).timeout
	_is("out: not inside, cast gone, no clock", not bool(gorge.get("inside")) and tale.get("_set") == null and int(race.get("on")) == 0)
	if back:
		await _through(true)
		await create_timer(1.0).timeout
		_is("in again: idle, cast there", bool(gorge.get("inside")) and int(tale.get("state")) == 0 and tale.get("_set") != null)


func _edge() -> void:
	var world := ranch.get("_world") as Object
	# Something to stand on, all the way out of the tunnel.
	var space := player.get_world_3d().direct_space_state
	var holes := []
	for x: float in [-1.2, -0.6, 0.0, 0.6, 1.2]:
		for k in 80:
			var p: Vector3 = gorge.call("place", Vector3(x, 1.0, -3.0 + k * 0.1))
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 2.0, 1))
			var y: float = (gorge.call("local", hit.position) as Vector3).y if not hit.is_empty() else -9.0
			if absf(y) > 0.35:
				holes.append("%.1f %.1f: %.2f" % [x, -3.0 + k * 0.1, y])
	_is("the tunnel's floor runs on into the shelf %s" % str(holes.slice(0, 12)), holes.is_empty())
	if "--who" in OS.get_cmdline_user_args():
		for k in 8:
			await create_timer(1.0).timeout
			print("GORGE_WHO today=%s visitor=%s todo=%s" % [tale.call("_today"), tale.get("_visitor"), tale.get("_todo")])
		return
	if "--cost" in OS.get_cmdline_user_args():
		var lap := func(what: String, f: Callable) -> void:
			var t := Time.get_ticks_usec()
			f.call()
			print("GORGE_COST %s %.1f ms" % [what, (Time.get_ticks_usec() - t) / 1000.0])
		lap.call("along", func() -> void: gorge.call("along", Vector2(0, 198.5)))
		lap.call("way", func() -> void: gorge.call("way", 150.0))
		lap.call("wall_front", func() -> void: gorge.call("wall_front", 198.5, -14.0, 1.0))
		lap.call("wall_front again", func() -> void: gorge.call("wall_front", 198.5, -14.0, 1.0))
		lap.call("faces", func() -> void: (gorge.call("_only", &"gg_wall_a") as MeshInstance3D).mesh.get_faces())
		return
	if "--dig" in OS.get_cmdline_user_args():
		await _edge_dig()
		return
	# Down the gap, off the middle and from both its sides.
	for x: float in [-14.5, -13.0, -10.0, -7.0, -5.0]:
		for z: float in [264.0, 267.5, 271.5]:
			ranch.call("_place_player", gorge.call("place", Vector3(x, float(gorge.call("way_at", x, z).z) + 1.0, z)), 0.0)
			await create_timer(4.0).timeout
			var y: float = gorge.call("local", player.global_position).y
			var floor_: float = gorge.call("way_at", here().x, here().y).z
			var on := ""
			for c in player.get_slide_collision_count():
				on += str(ranch.get_path_to(player.get_slide_collision(c).get_collider() as Node)).right(60)
			_is("over the gap at %.1f %.1f: at %s, %.1f over the floor, on '%s'" % [x, z, here(), y - floor_, on], absf(y - floor_) < 1.6)
	if "--gap" in OS.get_cmdline_user_args():
		return
	# Off in the middle of the race.
	await _at(1.6, 49.6)
	tale.call("set_flag", "gorge_met")
	await until(func() -> bool: return tale.get("her") != null, 6.0)
	tale.call("_go", true)
	await until(func() -> bool: return int(race.get("on")) == 2, 12.0)
	await _at(0.0, 120.0, 1.5)
	_is("in the race", int(tale.get("state")) == 1)
	await _out_and_in()
	await _at(1.6, 49.6)
	_is("she is on the line again, '%s'" % tale.call("offer", player.global_position), String(tale.call("offer", player.global_position)) == "Race")
	# Off with her under the rock.
	tale.set("state", 1)
	race.call("line_up", [])
	race.set("with_others", true)
	tale.call("_fall")
	await create_timer(0.5).timeout
	await until(func() -> bool: return int(tale.get("state")) == 2 and free_(), 40.0)
	await _at(-8.0, 288.0, 2.0)
	_is("past her: still pinned, no win", int(tale.get("state")) == 2 and not bool(tale.call("flag", "gorge_done")))
	await _out_and_in()
	await _at(1.6, 49.6)
	_is("on the line again, '%s'" % tale.call("offer", player.global_position), String(tale.call("offer", player.global_position)) == "Race")
	# Night: she has gone home, and an unfinished gorge is still one to walk through.
	world.call("set_elapsed", 1200.0 * 3 - 60.0)
	await _out_and_in()
	await _at(1.6, 49.6)
	_is("night %s: nopony on the line, '%s'" % [tale.call("night"), tale.call("offer", player.global_position)], bool(tale.call("night")) and tale.get("her") == null and String(tale.call("offer", player.global_position)) == "")
	# Sent.
	world.call("set_elapsed", 1200.0 * 3 + 330.0)
	((ranch.get("_game_state") as Object).get("story") as Object).call("set_var", "delivered_ids", ["rainbowdash"])
	_is("sent", bool(tale.call("sent", &"rainbowdash")))
	await _out_and_in()
	await _at(1.6, 49.6)
	_is("sent: '%s', Tank at the rock" % tale.call("offer", player.global_position), String(tale.call("offer", player.global_position)) == "Run it" and tale.get("her") == null and tale.get("_tank") != null)
	tale.call("_go", false)
	await until(func() -> bool: return int(race.get("on")) == 2, 12.0)
	await _at(-9.0, 304.0, 2.0)
	_is("sent: the clock stops at the line", int(race.get("on")) == 0)
	# Put home by something else.
	ranch.call("_place_player", Vector3(30.0, float((ranch.get("rnl_world") as Object).call("surface_at", 30.0, 30.0)) + 0.3, 30.0), 0.0)
	await create_timer(1.5).timeout
	_is("put home: not inside, valley there", not bool(gorge.get("inside")) and (gorge.get("rnl") as Node3D).visible and not bool(gorge.get("_hill_open")))


## Maud's morning, broken off: on the way, on the way home, by the night, and once she is sent.
func _edge_dig() -> void:
	var world := ranch.get("_world") as Object
	var dig: Node3D = tale.get("dig")
	tale.call("set_flag", "gorge_met")
	tale.call("set_flag", "gorge_done")
	tale.call("set_v", "gorge_done_day", 2)
	var clean := func(what: String) -> void:
		_is("%s: nothing of it is left" % what, int(dig.get("at")) <= 1 and int(race.get("on")) == 0 and not bool(race.get("homeward")) and (race.get("taken") as Dictionary).is_empty() and dig.get("_egg") == null and (tale.get("_mother") as Node3D).position.z > 260.0 and int(tale.get("state")) in [0, 5] and int(tale.call("get_v", "gorge_maud", 0)) == 0)
	for part in ["on the way", "on the way home", "by night"]:
		world.call("set_elapsed", 1200.0 * 4 + 330.0)
		await _out_and_in()
		await _at(4.4, 177.6)
		await until(func() -> bool: return int(dig.get("at")) == 1, 12.0)
		_is("%s: '%s'" % [part, tale.call("offer", player.global_position)], tale.call("offer", player.global_position) == "Talk")
		await tap()
		await until(func() -> bool: return int(dig.get("at")) > 1 and free_(), 40.0)
		if part == "on the way home":
			await _at(-6.0, 243.5)
			dig.call("_finds_it")
			await until(func() -> bool: return int(dig.get("at")) == 8 and free_(), 40.0)
			await tap()
			await until(func() -> bool: return int(dig.get("at")) == 9 and free_(), 40.0)
		if part == "by night":
			world.call("set_elapsed", 1200.0 * 5 - 60.0)
			await create_timer(4.0).timeout
			_is("by night: still ours or put away, at %d" % dig.get("at"), int(tale.get("state")) in [0, 5])
		await create_timer(2.0).timeout
		await _out_and_in()
		clean.call(part)
	# With her sent there is the camp, and nopony.
	world.call("set_elapsed", 1200.0 * 6 + 330.0)
	((ranch.get("_game_state") as Object).get("story") as Object).call("set_var", "delivered_ids", ["maudpie"])
	await _out_and_in()
	await _at(4.4, 177.6, 3.0)
	_is("sent: '%s'" % tale.call("offer", player.global_position), tale.call("offer", player.global_position) == "" and dig.get("maud") == null)
