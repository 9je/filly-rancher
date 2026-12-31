extends SceneTree
## THE NIGHT OF THE URSA (world/ursa_night.gd, ursa_play.gd) with the real keys, as a person has them: a third of a
## second late, never dead straight.   URSA_PROBE_DONE <bad>
##   -- [--part=all|boast|night|morning|ridge] [--sent] (Trixie and Twilight are gone) [--skip=<secs>] (Esc held that
##      far into the night) [--clumsy] (does nothing on the street) [--frames=<abs dir> --every=<secs>]
const DAY_S := 1200.0
const Hooves := preload("res://scenes/test/ursa_hooves.gd")
var ranch: Node
var player: CharacterBody3D
var n: Node3D
var p: Node3D
var story: Object
var world: Object
var bad := 0
var hooves := Hooves.new()


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	bad += int(not good)
	print("URSA %s %s" % ["ok  " if good else "BAD ", what])


func _wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await process_frame
		t += 1.0 / 60.0


func _till(f: Callable, secs: float) -> bool:
	var t := 0.0
	while t < secs:
		if f.call():
			return true
		await process_frame
		t += 1.0 / 60.0
	return false


func _close_all() -> void:
	for what in ["morning_card", "letter_panel", "show_menu", "depot_menu"]:
		var m := ranch.get(what) as Node
		if m != null and bool(m.call("is_open")):
			m.call("close" if m.has_method("close") else "hide")
	if Cinematic.is_playing():
		Cinematic.shared(self).skip()


func _stand(x: float, z: float) -> void:
	player.global_position = n.call("_g", Vector2(x, z), 0.4)
	player.velocity = Vector3.ZERO


func _clock(day: int, secs: float) -> void:
	world.call("set_elapsed", day * DAY_S + secs)
	await _wait(1.0)
	for q in 14:
		_close_all()
		await _wait(0.6)
		if bool(ranch.call("scene_free")):
			return


func _run() -> void:
	var part := "all"
	var sent := false
	var skip := -1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			part = a.substr(7)
		elif a == "--sent":
			sent = true
		elif a == "--clumsy":
			hooves.clumsy = true
		elif a.begins_with("--skip="):
			skip = float(a.substr(7))
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	player = ranch.get("player")
	story = ranch.call("get_story")
	world = ranch.get("_world")
	for f in ["has_scoop", "met_fennel", "depot_explained", "first_bloomed_delivery", "cab_intro", "cab_broken", "late_cart_seen", "tumble_joined",
			"stray_down", "rec_done", "lz_done", "saw_done", "beach_done", "mail_done", "wood_found", "burp_done", "apple_done", "caves_found", "swarm_done", (load("res://world/first_sight.gd") as Script).get("DONE")]:
		story.call("set_flag", f)
	story.call("set_var", "cal_rainbow_run", 11)
	# (Day 13 has had its story: with all the others over, hers would come that very morning.)
	story.call("set_var", "cal_day", 12)
	story.call("set_var", "show_n", 3)
	((ranch.get("_game_state") as Object).get("ledger") as Object).call("shut", 40)
	n = ranch.call("ursa_night")
	p = n.get("play")
	hooves.tree = self
	hooves.player = player
	hooves.p = p
	if sent:
		for id: StringName in [&"trixie", &"twilight"]:
			_send(id)
		_ok(bool(n.call("_sent", &"trixie")), "Trixie and Twilight are gone")
	await _clock(12, 500.0)
	_ok(int(n.get("state")) == 0 and not bool(n.call("calls_tonight", 12)), "nothing the day before")
	await _clock(13, 500.0)
	_ok((load("res://systems/story_calendar.gd") as Script).call("is_open", story, &"ursa_night"), "her morning is Day 14")
	_ok(bool(n.call("calls_tonight", 13)), "she calls tonight")
	_ok(StringName(ranch.call("night_caller")) == &"ursa_night", "the bed knows: %s" % ranch.call("night_caller"))
	if part in ["all", "boast"]:
		await _boast(sent)
	if part in ["all", "night"]:
		await _night(skip)
		if skip < 0.0:
			_ok(not bool(n.get("skipped")), "nopony skipped it")
	else:
		story.call("set_flag", "ursa_done")
		story.call("set_var", "ursa_day", 13)
	if part in ["all", "morning"]:
		await _morning()
	if part in ["all", "ridge"]:
		await _ridge()
	print("URSA_PROBE_DONE %d" % bad)
	quit(mini(bad, 1))


func _send(id: StringName) -> void:
	var k: String = ranch.get("DELIVERED_IDS_VAR")
	var had: Array = (story.call("get_var", k, []) as Array).duplicate()
	had.append(String(id))
	story.call("set_var", k, had)


func _boast(sent: bool) -> void:
	# (Out of her reach: _clock skips any film that is on, and hers would be over before we looked.)
	_stand(-30.0, -26.0)
	await _clock(13, 690.0)
	_ok(await _till(func() -> bool: return int(n.get("state")) == 1, 12.0), "the poster is up at dusk")
	_ok(n.call("lead") != null and ranch.call("_story_lead") == n.call("lead"), "the way leads there: %s" % ranch.call("_story_lead_kind"))
	_stand(-58.0, -25.0)
	_ok(await _till(func() -> bool: return int(n.get("state")) == 3, 20.0), "she boasts")
	if int(n.get("state")) != 3:
		var live: Array = []
		for g: Variant in (ranch.get("hunt").get("encounters").get("_games") as Dictionary).values():
			if is_instance_valid(g):
				var by := (g as Node).get(&"pony") as Node3D
				live.append("%s %.1f m won %s left %s here %.0f s" % [by.name, by.global_position.distance_to(player.global_position), g.get(&"won"), g.get_meta(&"left_t", 0.0), g.get(&"elapsed") if g.get(&"elapsed") != null else -1.0])
		live.append(ranch.get("_story_at"))
		live.append(ranch.get("_guide_goal"))
		print("URSA HOLD room %s came %s sleeping %s game %s menus_ok %s talk %s mid %s on_ground %s palace %s factory %s live %s" % [ranch.call("room_since"), ranch.call("_came_for_it"),
				ranch.get("_sleeping"), ranch.call("at_a_game"), ranch.call("_no_other_menu_open"), ranch.get("people").call("is_talking"), ranch.call("mid_story"),
				ranch.call("on_a_storys_ground", 6.0), ranch.get("_in_palace"), ranch.call("in_factory"), live])
		print("URSA WHY state %s far %.1f phase %s film %s floor %s free %s end %s menu '%s' foals %d ready %s at %s" % [n.get("state"), n.call("_far", n.get("STAGE")),
				n.get("_phase"), Cinematic.is_playing(), player.is_on_floor(), n.call("_free"), ranch.call("_free_for_the_end"), ranch.call("blocking_menu"),
				(n.get("_foals") as Array).size(), n.call("_boast_ready"), player.global_position])
	_ok((n.get("trixie") == null) == sent, "Trixie herself: %s" % (n.get("trixie") != null))
	_ok(await _till(func() -> bool: return not Cinematic.is_playing() and int(n.get("state")) == 0, 40.0), "and it is over")
	_ok(bool(story.call("has_flag", "ursa_boast")), "ursa_boast")
	await _wait(1.0)
	_ok(int(n.get("state")) == 0, "once")


func _night(skip: float) -> void:
	_stand(30.0, -10.0)
	await _clock(13, 795.0)
	_ok(await _till(func() -> bool: return int(n.get("state")) == 2, 12.0), "the ground thuds")
	var t0 := Time.get_ticks_usec()
	var worst := 0
	for i in 150:
		var a := Time.get_ticks_usec()
		n.call("_process", 0.0)
		worst = maxi(worst, Time.get_ticks_usec() - a)
		await process_frame
	print("URSA tick while she waits: %d us at worst, %d frames in %d ms" % [worst, 150, (Time.get_ticks_usec() - t0) / 1000])
	_ok(p.get("bear") != null and (p.get("bear") as Node3D).visible, "she walks behind the roofs")
	_ok(ranch.call("_story_lead") == n.call("lead"), "the way leads there: %s" % ranch.call("_story_lead_kind"))
	_stand(-10.0, -30.0)
	_ok(await _till(func() -> bool: return int(n.get("state")) == 3, 10.0), "round the corner she comes")
	var t := 0.0
	var part := {}
	var last := -1
	while int(n.get("state")) == 3 and t < 420.0:
		var mode := int(p.get("mode"))
		var over := bool(p.get("over"))
		if mode != last:
			print("URSA %5.1f s: %s   hits %d trips %d dodged %d milk %d rocked %d/%d" % [t, ["film", "RUN", "UNDER", "LURE", "ROCK"][mode], p.get("hits"), p.get("trips"), p.get("dodged"), p.get("loaded"), p.get("good"), p.get("tried")])
			last = mode
			hooves.let_go()
		part[mode] = float(part.get(mode, 0.0)) + 1.0 / 60.0
		if skip >= 0.0 and t >= skip:
			Input.action_press(&"ui_cancel")
		if not over:
			match mode:
				1:
					hooves.street(t)
				3:
					hooves.milk(t)
				4:
					hooves.rock()
		await process_frame
		t += 1.0 / 60.0
	Input.action_release(&"ui_cancel")
	hooves.let_go()
	print("URSA parts, secs: %s, all %.1f" % [str(part), t])
	_ok(int(n.get("state")) != 3, "it comes to an end")
	await _wait(0.6)
	_ok(bool(story.call("has_flag", "ursa_done")), "ursa_done")
	_ok(p.get("bear") == null and p.get("_set") == null and not n.is_processing(), "nothing left running")
	var v := player.get_node(^"Visuals") as Node3D
	_ok(player.visible and v.position.length() < 0.5 and player.process_mode != Node.PROCESS_MODE_DISABLED, "you are yourself again: %s" % v.position)
	_ok(player.global_position.distance_to(n.call("_g", Vector2(-69.5, -17.5))) < 3.0, "by the tower")
	_ok(player.get_node_or_null(^"CameraPivot") != null and root.get_viewport().get_camera_3d().name != &"CinematicCamera", "your own camera")
	if skip < 0.0:
		_ok(int(p.get("loaded")) == 4, "four barrels")
		_ok(int(p.get("good")) == 8, "asleep")
		var games := float(part.get(1, 0.0)) + float(part.get(3, 0.0)) + float(part.get(4, 0.0))
		_ok(games >= 60.0 and games <= 160.0, "the playing: %.0f s" % games)


func _morning() -> void:
	_stand(-40.0, -20.0)
	await _clock(14, 200.0)
	_ok(await _till(func() -> bool: return int(n.get("state")) == 4, 12.0), "the Mayor is there in the morning")
	_ok(ranch.call("_story_lead") == n.call("lead"), "the way leads there: %s" % ranch.call("_story_lead_kind"))
	_ok(n.get("_town").find_children("*", "Node3D", false, false).size() >= 5, "the print, the tag, the tank")
	_stand(-13.0, -29.0)
	_ok(await _till(func() -> bool: return int(n.get("state")) == 3, 20.0), "she measures it")
	if int(n.get("state")) != 3:
		var h: Object = ranch.get("happenings")
		print("URSA WHY state %s far %.1f floor %s film %s scene_free %s out %s sleeping %s phase %s at %s" % [n.get("state"), n.call("_far", n.SQUARE), player.is_on_floor(),
			Cinematic.is_playing(), ranch.call("scene_free"), h.call("out_and_free"), ranch.get("_sleeping"), world.call("phase"), player.global_position])
	_ok(await _till(func() -> bool: return int(n.get("state")) == 0 and not Cinematic.is_playing(), 30.0), "and goes on with it")
	_ok(bool(story.call("has_flag", "ursa_seen")), "ursa_seen")
	_stand(60.0, 20.0)
	await _wait(6.0)


func _ridge() -> void:
	_stand(-66.0, -14.0)
	await _clock(int(story.call("get_var", "ursa_day", 13)) + 3, 800.0)
	_ok(await _till(func() -> bool: return int(n.get("state")) == 5, 15.0), "three nights on, the two of them on the hills")
	await _wait(12.0)
	var m: Variant = n.get("_mother")
	_ok(is_instance_valid(m) and (m as Node3D).global_position.x > -98.0, "going by")
	_ok(await _till(func() -> bool: return int(n.get("state")) == 0, 60.0), "gone")
	_ok(not n.is_processing(), "nothing left running")
