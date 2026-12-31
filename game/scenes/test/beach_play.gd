extends SceneTree
## THE BEACH PLAYED (world/beach_story.gd) by a bot with keys: the toll, the way in, three things, the
## crabs, the wreck, the spring tide, the lowest one, what you do with what you found, and home.
##   -- --out=<abs> [--from=toll|first|crabs|case|bank|lowest|choice|back] [--to=<same>] [--every=0.5]
##      [--wide=640] [--sea] (gives it back) [--slow] (is caught by the tide, and by the last one)   BEACH_DONE
var ev: Object = load("res://test_input/real_input.gd")
const ORDER := ["toll", "first", "crabs", "case", "bank", "lowest", "choice", "back"]
var out := ""
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var beach: Node3D
var tale: Node3D
var tide: Node3D
var every := 0.5
var wide := 640
var slow := false
var sea := false
var t0 := 0
var _n := 0
var _held := {}
var _worst := 0.0
var _draws := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var from := "toll"
	var to := "back"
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
		slow = slow or a == "--slow"
		sea = sea or a == "--sea"
		if a == "--skip":
			_skipper()
	DirAccess.make_dir_recursive_absolute(out)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	rig = ranch.get("_rig")
	beach = ranch.call("tide_beach")
	tale = beach.get("story")
	tide = beach.get("tide")
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 * 2 + 330.0)
	tale.call("tick", 1, 2)
	(ranch.get("_economy") as Object).call("grant", 100)
	await create_timer(1.0).timeout
	if "--saved" in OS.get_cmdline_user_args():
		await _saved()
		return
	t0 = Time.get_ticks_msec()
	_film()
	_beats()
	var i := ORDER.find(from)
	if i > 0:
		tale.call("set_flag", "beach_open")
		tale.call("set_flag", "beach_met")
		# (The board as well, or the way home is shut.)
		tale.call("tick", 1, 2)
		tale.call("set_v", "beach_step", [0, 1, 2, 3, 4, 5, 6, 7][i])
		beach.call("show_for_probe")
		await create_timer(0.5).timeout
	while i < ORDER.size():
		mark("BEGIN " + ORDER[i])
		await call("_" + String(ORDER[i]))
		if ORDER[i] == to:
			break
		i += 1
	mark("END")
	for a: StringName in _held.keys():
		hold(a, false)
	print("BEACH worst frame %.0f ms, most draws %d" % [_worst, _draws])
	print("BEACH step=%s bits=%s laid=%s done=%s hers=%s" % [tale.call("get_v", "beach_step"), (ranch.get("_economy") as Object).get("bits"),
		tale.call("flag", "beach_laid"), tale.call("flag", "beach_done"), tale.call("flag", "beach_hers")])
	print("BEACH_DONE")
	quit()


## Every scene skipped as soon as it is up.
func _skipper() -> void:
	while true:
		await create_timer(0.4).timeout
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()


## Saved in the middle of the three things, read back by a new ranch.
func _saved() -> void:
	for f: String in ["beach_open", "beach_met"]:
		tale.call("set_flag", f)
	tale.call("set_v", "beach_step", 1)
	beach.call("show_for_probe")
	tale.call("_got", 0)
	tale.call("lay")
	print("BEACH before: finds %d, saved %s" % [(tale.get("finds") as Array).size(), ranch.call("save_game")])
	change_scene_to_file("res://world/ranch.tscn")
	await create_timer(1.0).timeout
	while current_scene == null or not bool(current_scene.get("boot_done")):
		await process_frame
	ranch = current_scene
	Cinematic.shared(self).skip()
	await create_timer(2.0).timeout
	beach = ranch.call("tide_beach")
	tale = beach.get("story")
	print("BEACH after: board %s, player at %s" % [tale.get("_board") != null, (ranch.get("player") as Node3D).global_position])
	beach.call("show_for_probe")
	print("BEACH after: step %s got %s finds %d her %s" % [tale.get("step"), tale.call("get_v", "beach_got"), (tale.get("finds") as Array).size(), tale.get("her") != null])
	print("BEACH_DONE")
	quit()


func mark(s: String) -> void:
	print("BEACH %6.1f s  #%d %s" % [(Time.get_ticks_msec() - t0) / 1000.0, _n, s])


func _beats() -> void:
	var was := false
	var carried := false
	while true:
		await process_frame
		if Cinematic.is_playing() != was:
			was = not was
			mark("scene " + ("on" if was else "off"))
		if bool(tide.get("carrying")) != carried:
			carried = not carried
			mark("the sea has her" if carried else "set down at %s" % beach.call("here"))


func _film() -> void:
	var next := 0
	var last := Time.get_ticks_usec()
	while true:
		await process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		if ms > 120.0:
			mark("frame %.0f ms" % ms)
		_worst = maxf(_worst, ms)
		if bool(beach.get("inside")):
			_draws = maxi(_draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		if every > 0.0 and Time.get_ticks_msec() >= next:
			next = Time.get_ticks_msec() + int(every * 1000.0)
			var img := preload("res://scenes/test/shot_image.gd").of(root)
			if img == null:
				continue
			img.resize(wide, wide * 9 / 16)
			img.save_jpg(out.path_join("f_%04d.jpg" % _n), 0.85)
			_n += 1
			# (Not the game's: this picture's own time.)
			last = Time.get_ticks_usec()


func hold(a: StringName, on: bool) -> void:
	if bool(_held.get(a, false)) == on:
		return
	_held[a] = on
	if DisplayServer.get_name() == "headless":
		# No keyboard there: the actions themselves.
		if on:
			Input.action_press(a)
		else:
			Input.action_release(a)
		return
	if on:
		ev.press(a)
	else:
		ev.release(a)


func tap(a: StringName) -> void:
	if DisplayServer.get_name() == "headless":
		tale.call("use")
		await create_timer(0.2).timeout
		return
	ev.press(a)
	await process_frame
	await process_frame
	ev.release(a)
	await create_timer(0.12).timeout


func here() -> Vector2:
	return beach.call("here")


## Hold forward toward a place on the beach until there (or `stop` says so).
func walk(to: Vector2, near := 0.8, stop := Callable(), limit := 40.0, sprint := false) -> bool:
	return await walk_w(beach.call("place", Vector3(to.x, 0, to.y)), near, stop, limit, sprint)


func walk_w(goal: Vector3, near := 0.8, stop := Callable(), limit := 40.0, sprint := false) -> bool:
	var end := Time.get_ticks_msec() + int(limit * 1000.0)
	var was := player.global_position
	var still := 0
	var dodge := 0
	var side := 1.0
	while Time.get_ticks_msec() < end:
		await physics_frame
		still = still + 1 if was.distance_to(player.global_position) < 0.02 else 0
		was = player.global_position
		if stop.is_valid() and bool(stop.call()):
			hold(&"move_forward", false)
			return true
		if Cinematic.is_playing() or bool(tide.get("carrying")):
			hold(&"move_forward", false)
			continue
		var d := goal - player.global_position
		if Vector2(d.x, d.z).length() < near:
			hold(&"move_forward", false)
			return true
		# Up against something: a step to the side of it, one way and then the other.
		if still > 40:
			still = 0
			dodge = 45
			side = -side
		dodge -= 1
		var turn := 1.3 * side if dodge > 0 else 0.0
		rig.call("reset_look", atan2(-d.x, -d.z) + turn)
		hold(&"sprint", sprint)
		hold(&"move_forward", true)
	if limit > 2.0:
		mark("STUCK going to %s at %s y=%.2f" % [goal, here(), player.global_position.y])
		for c in player.get_slide_collision_count():
			var hit := player.get_slide_collision(c)
			print("BEACH    against %s, %s" % [ranch.get_path_to(hit.get_collider() as Node), hit.get_normal()])
	hold(&"move_forward", false)
	return false


func until(f: Callable, limit := 90.0) -> bool:
	var end := Time.get_ticks_msec() + int(limit * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
		if bool(f.call()):
			return true
	mark("GAVE UP waiting, step=%s busy=%s level=%.2f" % [tale.get("step"), tale.get("_busy"), tide.get("level")])
	return false


func at_step(s: int) -> bool:
	return int(tale.call("get_v", "beach_step")) >= s and not bool(tale.get("_busy")) and not Cinematic.is_playing()


func out_now() -> bool:
	return bool(tide.call("is_out")) and not bool(tide.call("turning"))


func _toll() -> void:
	var rnl: Object = ranch.get("rnl_world")
	ranch.call("_place_player", Vector3(96.0, float(rnl.call("surface_at", 96.0, 4.0)) + 0.2, 4.0), -PI * 0.5)
	await create_timer(3.0).timeout
	await walk_w(Vector3(123.6, 0, -3.2), 1.0, Callable(), 14.0)
	mark("at the box: %s, day %d, offer=%s" % [player.global_position, tale.get("_day"), tale.call("offer", player.global_position)])
	await tap(&"interact")
	await until(func() -> bool: return tale.call("flag", "beach_open"), 4.0)
	await until(func() -> bool: return not bool(tale.get("_busy")), 12.0)
	var m: Vector3 = beach.get("MOUTH")
	await walk_w(Vector3(123.0, 0, m.z), 0.8, Callable(), 8.0)
	mark("in the river, y=%.2f" % player.global_position.y)
	var t: Array = beach.get("TUNNEL")
	for i in range(1, t.size()):
		var add: Vector3 = beach.get("AWAY") if bool(beach.get("inside")) else Vector3.ZERO
		await walk_w(m + add + Vector3(t[i].y, 0, -t[i].x), 0.7, func() -> bool: return bool(beach.get("inside")) != (add != Vector3.ZERO), 12.0)
	mark("out on the sand at %s" % here())
	await walk(Vector2(-2.0, 10.0), 1.0)
	await walk(Vector2(-12.6, 44.0), 1.0, func() -> bool: return bool(tale.get("_busy")))
	await until(func() -> bool: return at_step(1), 60.0)


func _dig_at(q: Vector2) -> bool:
	if not await walk(q, 1.5, func() -> bool: return bool(tide.get("carrying")), 40.0, true) or bool(tide.get("carrying")):
		return false
	for k in 3:
		if String(tale.call("offer", player.global_position)).begins_with("Dig"):
			await tap(&"interact")
			await create_timer(0.15).timeout
	return true


func _first() -> void:
	if slow:
		await until(func() -> bool: return out_now(), 80.0)
		await walk(Vector2(11.0, 92.0), 1.5, Callable(), 40.0, true)
		mark("standing where it comes in")
		await until(func() -> bool: return bool(tide.get("carrying")), 80.0)
		await until(func() -> bool: return not bool(tide.get("carrying")), 10.0)
		slow = false
	while not (tale.get("finds") as Array).is_empty():
		await until(func() -> bool: return out_now(), 90.0)
		var f: Dictionary = (tale.get("finds") as Array)[0]
		mark("going for %s at %s" % [f.kind, f.at])
		await _dig_at(f.at)
		mark("has %d, sea %.2f, dug at %s" % [(tale.get("load_") as Array).size(), tide.get("level"), here()])
		await walk(Vector2(-9.6, 29.0), 1.2, Callable(), 40.0, true)
		await create_timer(0.6).timeout
	await walk(Vector2(-9.4, 23.4), 1.2, func() -> bool: return bool(tale.get("_busy")), 20.0)
	await until(func() -> bool: return at_step(2), 40.0)


func _crabs() -> void:
	var k := 0
	while not (tale.get("crabs") as Array).is_empty() and k < 12:
		k += 1
		await until(func() -> bool: return out_now(), 90.0)
		var end := Time.get_ticks_msec() + 24000
		while Time.get_ticks_msec() < end and not (tale.get("crabs") as Array).is_empty() and not bool(tide.get("carrying")) and out_now():
			await walk((tale.get("crabs") as Array)[0].at, 1.0, Callable(), 0.4, true)
		mark("crabs left %d, has %d" % [(tale.get("crabs") as Array).size(), (tale.get("load_") as Array).size()])
		await walk(Vector2(-9.6, 29.0), 1.2, Callable(), 40.0, true)
	await walk(Vector2(-9.4, 23.4), 1.2, func() -> bool: return bool(tale.get("_busy")), 20.0)
	await until(func() -> bool: return at_step(3), 40.0)


func _case() -> void:
	await until(func() -> bool: return out_now(), 90.0)
	var w: Node3D = beach.get("wreck")
	await walk_w(w.global_transform * Vector3(-0.9, 0, -14.0), 0.8, Callable(), 40.0, true)
	await walk_w(w.global_transform * Vector3(-0.55, 0, -11.0), 0.5, Callable(), 8.0)
	await walk_w(w.global_transform * Vector3(0.2, 0, 0.0), 0.5, Callable(), 14.0)
	mark("on the deck, %.2f over the sand" % (player.global_position.y - w.global_position.y))
	await until(func() -> bool: return tale.call("offer", player.global_position) != "", 90.0)
	mark("offer=%s sea %.2f" % [tale.call("offer", player.global_position), tide.get("level")])
	await create_timer(1.0).timeout
	await tap(&"interact")
	await create_timer(1.0).timeout
	mark("has %d" % (tale.get("load_") as Array).size())
	await until(func() -> bool: return out_now(), 90.0)
	await walk_w(w.global_transform * Vector3(-0.55, 0, -12.6), 0.8, Callable(), 14.0)
	await walk(Vector2(-9.6, 29.0), 1.2, Callable(), 40.0, true)
	await until(func() -> bool: return at_step(4) or bool(tale.get("_bank_on")), 60.0)


func _bank() -> void:
	await walk(Vector2(-11.0, 23.0), 1.0, func() -> bool: return bool(tale.get("_bank_on")) or bool(tale.get("_busy")), 20.0)
	await until(func() -> bool: return bool(tale.get("_bank_on")), 30.0)
	mark("the bank: %d holes" % tale.call("holes"))
	while int(tale.call("get_v", "beach_step")) < 5:
		await process_frame
		var b := {}
		for x: Dictionary in tale.get("banks"):
			if int(x.pats) < 3:
				b = x
				break
		if b.is_empty() or not bool(tale.get("_bank_on")):
			continue
		await walk(tale.call("keep_in", b.at), 0.7, func() -> bool: return int(b.pats) >= 3 or not bool(tale.get("_bank_on")), 8.0)
		while int(b.pats) < 3 and tale.call("offer", player.global_position) == "Pack sand":
			await tap(&"interact")
		mark("packed %d: %d holes, sea %.2f, let in %.2f" % [b.i, tale.call("holes"), tide.get("level"), tale.get("_leaked")])
	await until(func() -> bool: return at_step(5), 40.0)


func _lowest() -> void:
	await walk(Vector2(-11.0, 27.0), 1.0, func() -> bool: return bool(tale.get("_busy")), 20.0)
	await until(func() -> bool: return bool(tale.get("_out")) and not Cinematic.is_playing(), 60.0)
	mark("it is out: %.2f" % tide.get("level"))
	# (Beside her on her way out, for a look at how she goes: owner 2026-12-24, "glitching on her way out".)
	for i in 14:
		var her: Node3D = tale.get("her")
		var at: Vector2 = tale.call("_here", her)
		await walk(at + Vector2(3.0, -2.5), 0.6, func() -> bool: return Vector2(here()).distance_to(tale.call("_here", her) + Vector2(3.0, -2.5)) < 0.6, 2.0)
		var d := her.global_position - player.global_position
		rig.call("reset_look", atan2(-d.x, -d.z))
		await create_timer(0.7).timeout
		mark("her at %s, %.2f m over the sand" % [(tale.call("_here", her) as Vector2).snapped(Vector2.ONE * 0.1), her.global_position.y - (beach.call("place", Vector3(at.x, 0, at.y)) as Vector3).y])
	await walk(Vector2(-10.0, 66.0), 1.0, Callable(), 30.0, true)
	await walk(Vector2(2.0, 150.0), 1.5, Callable(), 40.0, true)
	await walk(Vector2(-2.0, 192.0), 1.5, Callable(), 40.0, true)
	await walk(Vector2(-3.0, 216.0), 1.5, Callable(), 40.0, true)
	await walk(Vector2(3.6, 250.6), 1.0, Callable(), 40.0, true)
	mark("offer=%s" % tale.call("offer", player.global_position))
	await tap(&"interact")
	await until(func() -> bool: return bool(tale.get("running")), 60.0)
	mark("RUN")
	if slow:
		await create_timer(9.0).timeout
	for q: Vector2 in [Vector2(9.0, 226.0), Vector2(9.0, 188.0), Vector2(3.0, 150.0), Vector2(4.0, 100.0), Vector2(-3.0, 60.0), Vector2(-6.0, 38.0)]:
		await walk(q, 2.0, func() -> bool: return not bool(tale.get("running")), 30.0, true)
		mark("at %s, the wall %.0f behind" % [here(), float(tide.get("wall_z")) - here().y])
		# (Home: she looks round at it, as anypony would.)
		if q.y < 101.0:
			rig.call("reset_look", beach.call("yaw_to", here(), here() + Vector2(0, 100)))
			await create_timer(0.6).timeout
	await until(func() -> bool: return at_step(6), 60.0)


func _choice() -> void:
	mark("carrying %d" % (tale.get("load_") as Array).size())
	if sea:
		await walk(Vector2(-6.0, 60.0), 1.0, func() -> bool: return tale.call("offer", player.global_position) != "", 12.0)
	else:
		await walk(tale.call("place_of", Vector2i(6, 2)) + Vector2(1.6, 0.4), 1.0, func() -> bool: return tale.call("offer", player.global_position) != "", 12.0)
	mark("offer=%s" % tale.call("offer", player.global_position))
	await create_timer(1.0).timeout
	await tap(&"interact")
	await until(func() -> bool: return at_step(7), 60.0)


func _back() -> void:
	if tale.call("get_v", "beach_step") == 7 and not (tale.get("finds") as Array).is_empty():
		await until(func() -> bool: return out_now(), 90.0)
		var f: Dictionary = (tale.get("finds") as Array)[0]
		await _dig_at(f.at)
		mark("dug a %s" % f.kind)
	await walk(Vector2(3.0, 24.0), 1.0, Callable(), 40.0, true)
	await walk(Vector2(0.8, 6.0), 0.8)
	var t: Array = beach.get("TUNNEL")
	var m: Vector3 = beach.get("MOUTH")
	for i in range(t.size() - 1, -1, -1):
		var add: Vector3 = beach.get("AWAY") if bool(beach.get("inside")) else Vector3.ZERO
		await walk_w(m + add + Vector3(t[i].y, 0, -t[i].x), 0.7, func() -> bool: return bool(beach.get("inside")) != (add != Vector3.ZERO), 12.0)
	await walk_w(Vector3(122.0, 0, m.z), 0.8, Callable(), 10.0)
	mark("home, at %s" % player.global_position)
	if sea:
		(ranch.get("_world") as Object).call("set_elapsed", 1200.0 * 3 + 130.0)
	await until(func() -> bool: return tale.call("flag", "beach_hers"), 12.0)
	await create_timer(4.0).timeout
