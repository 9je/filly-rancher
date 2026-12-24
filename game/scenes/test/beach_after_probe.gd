extends "res://scenes/test/beach_play.gd"
## THE EMPTY PLACE (docs/AREA_DEPTH.md 2), played with real keys: what you do with the card, and the two visits after
## (world/beach_after.gd).
##   -- --out=<abs> --parts=hello,choice,valley,lanterns,bottle [--way=laid|knot|sea] [--sent] [--bad] (does it wrong first)
##      [--every=0.5] [--wide=640]    prints PART / AFTER lines and AFTER_DONE
var way := "knot"
var bad := false
var gone := false
## Does one lantern and two hats itself, and the rest are done.
var quick := false
var parts: PackedStringArray = ["choice", "valley", "lanterns", "bottle"]
var day := 5
var after: Node3D


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	# (<out>/plan.txt, if it is there, is more of them, a line each: for a run that is waiting already.)
	for a in args.duplicate():
		if a.begins_with("--out=") and FileAccess.file_exists(a.substr(6).path_join("plan.txt")):
			args.append_array(FileAccess.get_file_as_string(a.substr(6).path_join("plan.txt")).split("\n", false))
	for a in args:
		var kv := a.split("=")
		match kv[0]:
			"--out": out = kv[1]
			"--way": way = kv[1]
			"--parts": parts = kv[1].split(",")
			"--every": every = kv[1].to_float()
			"--wide": wide = kv[1].to_int()
			"--sent": gone = true
			"--bad": bad = true
	DirAccess.make_dir_recursive_absolute(out)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	Cinematic.shared(self).set("log_shots", true)
	player = ranch.get("player")
	rig = ranch.get("_rig")
	beach = ranch.call("tide_beach")
	tale = beach.get("story")
	tide = beach.get("tide")
	after = tale.get("after")
	t0 = Time.get_ticks_msec()
	(ranch.get("_world") as Object).call("order", [])
	_hour(day, 330.0)
	_film()
	_beats()
	_captions()
	tale.call("set_flag", "beach_open")
	if parts[0] != "hello":
		tale.call("set_flag", "beach_met")
		tale.call("set_v", "beach_step", 6)
		tale.call("set_v", "beach_who", "sunsetshimmer")
	beach.call("show_for_probe")
	await create_timer(0.6).timeout
	for p in parts:
		mark("PART " + p)
		await call("_do_" + p)
	for a: StringName in _held.keys():
		hold(a, false)
	mark("END laid=%s knot=%s lit=%s answer=%s hers=%s" % ["beach_laid", "beach_knot", "beach_lit", "beach_answer", "beach_hers"].map(func(f: String) -> bool: return tale.call("flag", f)))
	FileAccess.open(out.path_join("done.txt"), FileAccess.WRITE).store_string("ok")
	print("AFTER_DONE")
	quit()


func _captions() -> void:
	var was := ""
	while true:
		await process_frame
		var c := Cinematic.shared(self)
		var l: String = c.get("speaking")
		if l != was and l != "":
			mark("SAYS  " + l)
		was = l


## (Real keys here too, headless or not.)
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
	await process_frame
	ev.release(a)
	await create_timer(0.12).timeout


## That day, that many seconds into it; and the stories' clock with it.
func _hour(d: int, secs: float) -> void:
	day = d
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 * d + secs)
	_tick()


func _tick() -> void:
	var w: Object = ranch.get("_world")
	tale.call("tick", int(w.call("phase")), int(w.call("cycle_index")))


func _on(x: float, z: float, yaw_to_ := Vector2(0, 80)) -> void:
	ranch.call("_place_player", tale.call("_w", Vector2(x, z), 0.05), beach.call("yaw_to", Vector2(x, z), yaw_to_))


func offer() -> String:
	return tale.call("offer", player.global_position)


func calm() -> bool:
	return not bool(tale.get("_busy")) and not Cinematic.is_playing()


func _do_hello() -> void:
	_on(-6.0, 26.0, Vector2(-13, 42))
	await walk(Vector2(-12.6, 44.0), 1.0, func() -> bool: return bool(tale.get("_busy")))
	await until(func() -> bool: return at_step(1), 80.0)
	mark("her at %s, you at %s, she %s" % [tale.call("_here", tale.get("her")), here(), tale.call("get_v", "beach_who")])


func _do_choice() -> void:
	# (The digging and the tide between are beach_play.gd's: you come back to it, a step on.)
	beach.call("step_in", false)
	tale.call("set_v", "beach_step", 6)
	beach.call("step_in", true)
	await create_timer(0.5).timeout
	mark("step %s: %s" % [tale.call("get_v", "beach_step"), tale.call("job")])
	_on(-6.7, 36.9, Vector2(-11, 34))
	tale.call("_ask", true)
	await until(func() -> bool: return not calm(), 5.0)
	await until(calm, 40.0)
	mark("after the question: her %s -> %s, you %s" % [tale.call("_here", tale.get("her")), tale.get("_to"), here()])
	await until(func() -> bool: return tale.get("_to") == Vector2.INF, 8.0)
	match way:
		"laid":
			await walk((tale.call("place_of", Vector2i(6, 2)) as Vector2) + Vector2(1.6, 0.4), 0.8, func() -> bool: return offer() == "Lay it here", 14.0)
		"sea":
			# (After the last wave the sea stands about here.)
			tide.set("hold", 0.6)
			await walk(Vector2(-6.0, 110.0), 1.0, func() -> bool: return offer() == "Give it to the sea", 30.0)
		_:
			await walk(tale.get("WAITS"), 1.0, func() -> bool: return offer() == "Show her the cord", 14.0)
	mark("offer=%s" % offer())
	await create_timer(0.6).timeout
	await tap(&"interact")
	await until(func() -> bool: return not calm(), 3.0)
	await until(calm, 70.0)
	mark("chosen: her %s, you %s, step %s" % [tale.call("_here", tale.get("her")), here(), tale.call("get_v", "beach_step")])
	await create_timer(3.0).timeout
	mark("job=%s offer=%s her %s" % [tale.call("job"), offer(), tale.call("_here", tale.get("her"))])


## Out by the river; she is yours; and what stands in the valley.
func _do_valley() -> void:
	beach.call("step_in", false)
	if way == "sea":
		_hour(day + 1, 330.0)
	ranch.call("_place_player", Vector3(116.0, float(ranch.get("rnl_world").call("surface_at", 116.0, -3.0)) + 0.1, -3.0), PI * 0.5)
	await create_timer(0.5).timeout
	_tick()
	await until(func() -> bool: return bool(tale.call("flag", "beach_hers")), 4.0)
	await create_timer(3.5).timeout
	if gone:
		var ids: Array = (ranch.call("_delivered_named_ids") as Array).duplicate()
		ids.append(&"sunsetshimmer")
		(ranch.call("get_story") as Object).call("set_var", ranch.get("DELIVERED_IDS_VAR"), ids)
	mark("hers=%s company=%s gone=%s" % [tale.call("flag", "beach_hers"), after.call("company"), tale.call("gone")])
	if way == "knot":
		_tick()
		var h: Node3D = after.get("_heap")
		mark("her cases at %s" % (h.global_position if h != null else Vector3.INF))
		if h != null:
			var f := (ranch.get_node(^"Buildings/Mailbox") as Node3D).global_basis.z.normalized()
			var at := h.global_position + f * 5.0
			ranch.call("_place_player", Vector3(at.x, float(ranch.get("rnl_world").call("surface_at", at.x, at.z)) + 0.1, at.z), atan2(f.x, f.z))
			await create_timer(2.5).timeout


func _through(first := Vector3(123.0, 0, -9.5)) -> void:
	var m: Vector3 = beach.get("MOUTH")
	await walk_w(first, 0.8, Callable(), 10.0)
	var t: Array = beach.get("TUNNEL")
	for i in range(1, t.size()):
		var add: Vector3 = beach.get("AWAY") if bool(beach.get("inside")) else Vector3.ZERO
		await walk_w(m + add + Vector3(t[i].y, 0, -t[i].x), 0.7, func() -> bool: return bool(beach.get("inside")) != (add != Vector3.ZERO), 12.0)
	mark("on the sand at %s, night=%s" % [here(), beach.get("night")])


func _do_lanterns() -> void:
	_hour(day + 2, 700.0)
	ranch.call("_place_player", Vector3(98.0, float(ranch.get("rnl_world").call("surface_at", 98.0, 2.0)) + 0.1, 2.0), -PI * 0.5)
	for i in 6:
		await create_timer(0.5).timeout
		_tick()
	mark("kind=%s lamp=%s host=%s" % [after.get("kind"), after.get("_lamp") != null, after.get("_host") != null])
	await walk_w(Vector3(119.5, 0, -3.4), 1.0, Callable(), 14.0)
	await create_timer(3.4).timeout
	await _through()
	mark("state=%s her=%s vis=%s" % [after.get("state"), tale.call("_here", tale.get("her")), (tale.get("her") as Node3D).visible])
	await walk(Vector2(-3.0, 18.0), 1.0, func() -> bool: return not calm(), 20.0)
	await walk(Vector2(-7.0, 27.0), 1.0, func() -> bool: return not calm(), 20.0)
	await until(func() -> bool: return int(after.get("state")) == 2 and calm(), 50.0)
	mark("pushing: %d boats, her %s, you %s" % [(after.get("boats") as Array).size(), tale.call("_here", tale.get("her")), here()])
	var tries := 0
	while int(after.get("state")) == 2 and tries < 40:
		var b := {}
		for x: Dictionary in after.get("boats"):
			if not x.gone:
				b = x
		if b.is_empty():
			break
		await walk((b.at as Vector2) + Vector2(0, -1.0), 0.6, Callable(), 12.0)
		if not (bad and tries == 0):
			await until(func() -> bool: return bool(after.call("afloat", float(tide.get("level")))) or int(after.get("state")) != 2, 12.0)
		else:
			await until(func() -> bool: return float(tide.get("level")) < -0.95, 12.0)
		if int(after.get("state")) != 2:
			break
		tries += 1
		await tap(&"interact")
		mark("pushed at %.2f: gone=%s slip=%.1f" % [tide.get("level"), b.gone, b.slip])
		if quick and b.gone:
			await create_timer(1.5).timeout
			for x: Dictionary in after.get("boats"):
				if not x.gone:
					after.call("_off", x)
		await create_timer(0.3).timeout
	await until(func() -> bool: return bool(tale.call("flag", "beach_lit")) and calm(), 90.0)
	await create_timer(2.5).timeout
	mark("after the lights: night=%s her %s you %s rows shown" % [beach.get("night"), tale.call("_here", tale.get("her")), here()])


func _do_bottle() -> void:
	beach.call("step_in", false)
	_hour(day + 2, 330.0)
	ranch.call("_place_player", Vector3(98.0, float(ranch.get("rnl_world").call("surface_at", 98.0, 2.0)) + 0.1, 2.0), -PI * 0.5)
	for i in 8:
		await create_timer(0.5).timeout
		_tick()
	mark("kind=%s gull=%s night=%s" % [after.get("kind"), tale.get("_guide") != null, beach.get("night")])
	await walk_w(Vector3(119.5, 0, -3.4), 1.0, Callable(), 14.0)
	await _through()
	await walk(Vector2(-3.0, 17.0), 1.0, func() -> bool: return not calm(), 20.0)
	await until(func() -> bool: return int(after.get("state")) == 4 and calm(), 40.0)
	mark("trading: her %s you %s" % [tale.call("_here", tale.get("her")), here()])
	if bad:
		await walk(after.call("_gull_at"), 1.2, func() -> bool: return not bool((after.get("_gull") as Object).call("is_down")), 14.0)
		mark("with nothing for it: it is off, to stop %s" % after.get("_stop"))
	await walk(after.get("PILE"), 1.0, func() -> bool: return offer() == "Take the hats", 25.0)
	mark("offer=%s" % offer())
	await tap(&"interact")
	mark("on her back: %d" % (after.get("_stack") as Array).size())
	if quick:
		_hats(2)
	var end := Time.get_ticks_msec() + 120000
	var wrong := bad
	while int(after.get("state")) == 4 and Time.get_ticks_msec() < end:
		await until(func() -> bool: return bool((after.get("_gull") as Object).call("is_down")), 15.0)
		await walk(after.call("_gull_at"), 1.7, func() -> bool: return offer() == "Put a hat on it", 20.0)
		if offer() != "Put a hat on it":
			await process_frame
			continue
		var n: int = after.get("hats_on")
		var most: float = after.call("most_lean", n)
		var miss := wrong and n == 2
		await until(func() -> bool: return absf(after.call("lean_now")) > most * 0.9 if miss else absf(after.call("lean_now")) < most * 0.15, 6.0)
		if miss:
			wrong = false
		await tap(&"interact")
		mark("hat: on it %d, left %d, at %s" % [after.get("hats_on"), (after.get("_stack") as Array).size(), after.call("_gull_at")])
		await create_timer(1.2).timeout
	await until(func() -> bool: return bool(tale.call("flag", "beach_answer")) and calm(), 80.0)
	await create_timer(2.5).timeout
	mark("after the answer: her %s vis=%s you %s moon=%s" % [tale.call("_here", tale.get("her")), (tale.get("her") as Node3D).visible, here(), tale.get("_moon_down") != null])
	beach.call("step_in", false)
	await create_timer(0.3).timeout
	mark("left: her vis=%s doubles=%d state=%s" % [(tale.get("her") as Node3D).visible, (after.get("_doubles") as Array).size(), after.get("state")])
	beach.call("step_in", true)
	await create_timer(0.5).timeout
	mark("again: hats on the gull %s" % (after.get("_tower") as Array).size())


## (The lanterns have been.)
func _do_lit() -> void:
	tale.call("set_flag", "beach_lit")
	tale.call("set_v", "beach_after_day", day)


## Walks off in the middle of both, runs about under its feet, and comes back: nothing may be left over.
func _do_wander() -> void:
	tale.call("set_flag", "beach_done")
	tale.call("set_flag", "beach_laid")
	tale.call("set_v", "beach_step", 7)
	tale.call("set_v", "beach_day", day)
	for night in [true, false]:
		if not night:
			await _do_lit()
		_hour(day + 2, 700.0 if night else 330.0)
		beach.call("step_in", true)
		for round_ in 2:
			await create_timer(0.4).timeout
			mark("came: kind=%s state=%s night=%s hold=%s boats=%d" % [after.get("kind"), after.get("state"), beach.get("night"), tide.get("hold"), (after.get("boats") as Array).size()])
			await walk(Vector2(-3.0, 18.0), 1.0, func() -> bool: return not calm(), 20.0)
			await walk(Vector2(-7.0, 27.0), 1.0, func() -> bool: return not calm(), 12.0)
			Cinematic.shared(self).skip()
			await until(func() -> bool: return int(after.get("state")) == (2 if night else 4) and calm(), 30.0)
			mark("skipped it: state=%s her %s boats=%d gull=%s" % [after.get("state"), tale.call("_here", tale.get("her")), (after.get("boats") as Array).size(), after.get("_gull") != null])
			if not night:
				await walk(after.get("PILE"), 1.0, func() -> bool: return offer() == "Take the hats", 25.0)
				await tap(&"interact")
			for i in 8:
				await walk(Vector2(randf_range(-26, 6), randf_range(16, 46)), 1.5, Callable(), 4.0)
				await tap(&"interact")
				await tap(&"jump")
			mark("wandered: state=%s stack=%d hats_on=%s you %s" % [after.get("state"), (after.get("_stack") as Array).size(), after.get("hats_on"), here()])
			beach.call("step_in", false)
			await create_timer(0.4).timeout
			mark("left: state=%s doubles=%d her=%s night=%s hold=%s lit=%s" % [after.get("state"), (after.get("_doubles") as Array).size(), (tale.get("her") as Node3D).visible, beach.get("night"), tide.get("hold"), tale.call("flag", "beach_lit")])
			beach.call("step_in", true)
		beach.call("step_in", false)


## So many of the hats, from her back to the gull.
func _hats(n: int) -> void:
	var stack: Array = after.get("_stack")
	for i in n:
		if not stack.is_empty():
			(stack.pop_back() as Node).queue_free()
		after.call("_one_more", after.call("_hat_of", i + 1))
	after.set("hats_on", int(after.get("hats_on")) + n)


func _flags(on: Dictionary) -> void:
	for f: String in on:
		(tale.call("_story") as Object).call("set_flag", f, on[f])


## Every picture there is of it, in one go: the cord and both visits with her; the answer when the card was laid; and both
## visits when she has been sent.
func _do_reel() -> void:
	quick = true
	way = "knot"
	for p in ["choice", "valley", "lanterns"]:
		mark("PART " + p)
		await call("_do_" + p)
	mark("PART bottle, laid")
	way = "laid"
	_flags({"beach_knot": false, "beach_laid": true})
	await _do_bottle()
	mark("PART sent")
	await _do_sent()


func _do_sent() -> void:
	_flags({"beach_knot": false, "beach_laid": true, "beach_hers": true})
	var ids: Array = (ranch.call("_delivered_named_ids") as Array).duplicate()
	ids.append(&"sunsetshimmer")
	(ranch.call("get_story") as Object).call("set_var", ranch.get("DELIVERED_IDS_VAR"), ids)
	beach.call("step_in", false)
	_flags({"beach_lit": false, "beach_answer": false})
	tale.call("set_v", "beach_after_day", -9)
	_hour(day + 2, 700.0)
	after.set("_told_day", day)
	beach.call("step_in", true)
	_on(-7.0, 24.0)
	await until(func() -> bool: return not calm(), 4.0)
	await create_timer(0.5).timeout
	Cinematic.shared(self).skip()
	await until(calm, 30.0)
	mark("on the seven: %s" % [(after.get("boats") as Array).map(func(b: Dictionary) -> String: return b.name)])
	mark("cards: %s" % [(tale.get("_card_names") as Array).map(func(l: Dictionary) -> String: return "%s %d" % [l.name, l.row])])
	_on(-13.0, 38.0, Vector2(-14, 45))
	await create_timer(1.6).timeout
	beach.call("step_in", false)
	await _do_lit()
	_hour(day + 2, 330.0)
	after.set("_told_day", day)
	beach.call("step_in", true)
	_on(-6.0, 20.0)
	await until(func() -> bool: return not calm(), 4.0)
	await create_timer(0.6).timeout
	Cinematic.shared(self).skip()
	await until(calm, 10.0)
	_hats(4)
	after.set("state", 5)
	after.call("_over_it_goes")
	await create_timer(1.0).timeout
	await until(calm, 40.0)
	await create_timer(1.5).timeout
