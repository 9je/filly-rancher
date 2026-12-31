extends SceneTree
## THE KEPT PONIES' STORIES built on world/kept_story.gd, with the real keys: --who=aj|rarity|maud.
##   -- [--from=0..2] [--only] [--silent] (walk away from her question)   KSP_DONE
var ranch: Node
var player: CharacterBody3D
var s: Node3D
var bad := 0
var sloppy := false


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	bad += int(not good)
	print("KSP %s %s" % ["ok  " if good else "BAD ", what])


func _wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await physics_frame
		t += 1.0 / 60.0


func _till(f: Callable, secs: float) -> bool:
	var t := 0.0
	while t < secs:
		if f.call():
			return true
		await physics_frame
		t += 1.0 / 60.0
	return false


func _press() -> void:
	Input.action_press(&"interact")
	await physics_frame
	await physics_frame
	Input.action_release(&"interact")


func _go(to: Vector3, near: float, secs: float) -> void:
	await _till(func() -> bool:
		var d := (to - player.global_position) * Vector3(1, 0, 1)
		if d.length() < near:
			return true
		root.get_viewport().get_camera_3d().set_meta(&"forward", d.normalized())
		Input.action_press(&"move_forward")
		return false, secs)
	Input.action_release(&"move_forward")
	root.get_viewport().get_camera_3d().remove_meta(&"forward")


func _run() -> void:
	var first := 0
	var last := 2
	var args := OS.get_cmdline_user_args()
	var which := 0
	for a in args:
		if a.begins_with("--who="):
			which = ["aj", "rarity", "maud", "twilight", "dash"].find(a.substr(6))
		if a.begins_with("--from="):
			first = int(a.substr(7))
		elif a == "--only":
			last = first
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	player = ranch.get("player")
	var story: Object = ranch.call("get_story")
	for f in ["has_scoop", "met_fennel", "depot_explained", "first_bloomed_delivery", "cab_intro"]:
		story.call("set_flag", f)
	story.call("set_flag", "lz_done") if not "--doll" in args else null
	story.call("set_flag", (load("res://encounters/canon_spots.gd") as Script).call("flag", &"applejack"))
	story.call("set_flag", (load("res://encounters/canon_spots.gd") as Script).call("flag", &"fluttershy"))
	((ranch.get("_game_state") as Object).get("ledger") as Object).call("shut", 40)
	s = (ranch.call("kept_stories") as Array)[which]
	var id: StringName = s.get("HER")
	var key: String = s.get("KEY")
	(load("res://world/kept_turns.gd") as Script).set("looked_at", key)
	story.call("set_flag", (load("res://encounters/canon_spots.gd") as Script).call("flag", id))
	story.call("set_var", key + "_n", first)
	# (The pump by Sunny Acres is no news: it takes a morning of its own.)
	story.call("set_var", "pump_day", 3)
	# (She has lived with you a while: world/kept_story.gd SETTLES.)
	story.call("set_var", key + "_since", 0)
	var world: Object = ranch.get("_world")
	var pen: Node = null
	for p: Node3D in ranch.call("_plot_slots"):
		if p.call("get_built") != null:
			pen = p.call("get_built")
			break
	var inst: PonyInstance = PonyInstance.create(id)
	(ranch.get("_game_state") as Object).call("add_pony", inst)
	pen.call("add_pony", inst)
	var purse: Object = ranch.get("_economy")
	for d in range(first, last + 1):
		await _morning(world, 6.0 + d, int(s.get("hour")))
		ranch.call("_place_player", s.call("_g", (s.call("place") as Vector2) + Vector2(1.0, 7.0), 0.1), 0.0)
		# (This is about her story and not the room before one: ranch.gd room_since(), or whose turn of the kept ones it is.)
		await _till(func() -> bool:
			ranch.set("_room", 0.0)
			if Cinematic.is_playing():
				Cinematic.shared(self).skip()
			return int(s.get("state")) == 1, 12.0)
		if int(s.get("state")) != 1:
			print("KSP why: out there %s settled %s hour %s of %s penned %s may %s turn %s taken %s nothing on %s" % [StageActor.out_there(self, id), s.call("settled"), s.get("_phase"), s.get("hour"),
				s.call("penned"), s.call("_may"), load("res://world/kept_turns.gd").call("may", story, key, s.get("_day")), s.call("_taken"), ranch.call("_nothing_on")])
		_ok(int(s.get("state")) == 1, "day %d: she is out (due %s, free %s)" % [d, s.call("due"), ranch.call("scene_free")])
		if int(s.get("state")) != 1:
			break
		_ok(String((ranch.call("current_objective") as Dictionary).get("words", "")) == String(s.get("card")), "the card: %s" % (ranch.call("current_objective") as Dictionary).get("words"))
		await _wait(2.0)
		for q in 10:
			if Cinematic.is_playing():
				Cinematic.shared(self).skip()
				await _wait(1.5)
		await _go((s.get("her") as Node3D).global_position, 2.4, 12.0)
		_ok(String(s.call("offer", player.global_position)) != "", "offer '%s'" % s.call("offer", player.global_position))
		var had := int(purse.get("bits"))
		await _press()
		await _till(func() -> bool: return int(s.get("state")) == 3, 20.0)
		if int(s.get("state")) != 3:
			var enc: Object = (ranch.get("hunt") as Object).get("encounters")
			print("KSP not begun: state %s, free %s, on offer %s, no menu %s, hers %s, in a game %s, live %s, since %s" % [s.get("state"), ranch.call("scene_free"),
				ranch.call("current_interaction"), ranch.call("_no_other_menu_open"), enc.call("only_hers"), enc.call("in_a_game"), enc.call("any_live", false, false), ranch.call("room_since")])
		await [[_pigs, _stump, _down][d], _needle, _jokes, _count, _kite][which].call()
		if d == 2 and which == 0:
			await _till(func() -> bool: return bool(s.get("asks")), 40.0)
			_ok(bool(s.get("asks")), "she asks")
			if args.has("--silent"):
				await _go(s.call("_g", (s.get("STUMP") as Vector2) + Vector2(4, 12)), 1.0, 10.0)
			else:
				await _go((s.get("her") as Node3D).global_position, 2.2, 5.0)
				_ok(String(s.call("offer", player.global_position)) == "nod", "offer '%s'" % s.call("offer", player.global_position))
				await _press()
		await _till(func() -> bool: return int(s.get("state")) == 4, 55.0)
		_ok(int(story.call("get_var", key + "_n", 0)) == d + 1, "day %d done" % [d])
		await _wait(4.0)
		print("KSP purse day %d: %d -> %d, apples %d" % [d, had, int(purse.get("bits")), int((ranch.get("_game_state").inventory as Object).call("count", &"apple"))])
	await _morning(world, 12.0, 1)
	ranch.call("_place_player", s.call("_g", (s.call("place") as Vector2) + Vector2(1.5, 6.0), 0.1), 0.0)
	await _wait(3.0)
	_ok(last < 2 or int(s.get("state")) == 0 and s.get("_home") != null, "what stays")
	print("KSP_DONE bad=%d" % bad)
	quit()


func _kite() -> void:
	var t := 0.0
	while int(s.get("state")) == 3 and t < 120.0:
		await physics_frame
		t += 1.0 / 60.0
		var at: Vector2 = s.get("at")
		var goal: Vector2 = s.get("goal")
		var v: Vector2 = s.get("_v")
		var lean := (goal.x - at.x) - v.x * 0.35
		if goal.y - at.y - v.y * 0.3 > 0.0 and int(s.get("wind")) < 2:
			Input.action_press(&"interact")
		else:
			Input.action_release(&"interact")
		Input.action_release(&"move_left")
		Input.action_release(&"move_right")
		if absf(lean) > 0.3:
			Input.action_press(&"move_right" if lean > 0.0 else &"move_left")
	for a: StringName in [&"interact", &"move_left", &"move_right"]:
		Input.action_release(a)
	_ok(t < 119.0 and int(s.get("got")) >= [16, 5, 6][int(s.get("n"))], "flew her %.0f s, %d, spun %d" % [t, s.get("got"), s.get("spins")])


func _needle() -> void:
	var t := 0.0
	while int(s.get("state")) == 3 and t < 120.0:
		await physics_frame
		t += 1.0 / 60.0
		var to: Vector3 = s.get("want")
		if float(s.call("_far", to)) < 0.25:
			Input.action_release(&"move_forward")
			continue
		_look(to)
		Input.action_press(&"move_forward")
	Input.action_release(&"move_forward")
	root.get_viewport().get_camera_3d().remove_meta(&"forward")
	_ok(t < 119.0, "sewn in %.0f s, %d stitches, %d crooked" % [t, s.get("stitches"), s.get("crooked")])


func _jokes() -> void:
	var t := 0.0
	while int(s.get("state")) == 3 and t < 90.0:
		await physics_frame
		t += 1.0 / 60.0
		if bool(s.get("waits")) and float(s.get("pause")) < 2.0:
			Input.action_press(&"interact")
		else:
			Input.action_release(&"interact")
	Input.action_release(&"interact")
	_ok(int(s.get("laughs")) >= 2, "%d laughs in %.0f s" % [s.get("laughs"), t])


func _count() -> void:
	var t := 0.0
	while int(s.get("state")) == 3 and not bool(s.get("digs")) and t < 120.0:
		await physics_frame
		t += 1.0 / 60.0
		var to: Vector3 = s.get("want")
		_look(to)
		if float(s.call("_far", to)) > 0.6:
			Input.action_press(&"move_forward")
		else:
			Input.action_release(&"move_forward")
	Input.action_release(&"move_forward")
	_ok(t < 119.0, "walked the ink in %.0f s, %d bends" % [t, s.get("found")])
	if bool(s.get("digs")):
		_ok(String(s.call("offer", player.global_position)) != "", "offer " + String(s.call("offer", player.global_position)))
		s.call("use")
	root.get_viewport().get_camera_3d().remove_meta(&"forward")


func _look(at: Vector3) -> void:
	var way := ((at - player.global_position) * Vector3(1, 0, 1)).normalized()
	root.get_viewport().get_camera_3d().set_meta(&"forward", way)
	# The lens turns too, so the pictures are what a player sees.
	var rig := (s.get("ranch") as Node).get("_rig") as Node3D
	if rig != null and way.length() > 0.5:
		rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-way.x, -way.z), 0.08)


func _pigs() -> void:
	var t := 0.0
	while int(s.get("state")) == 3 and int(s.get("caught")) < 5 and t < 150.0:
		await physics_frame
		t += 1.0 / 60.0
		var k: int = s.get("mark")
		if int(s.get("rope")) != 0 or k < 0:
			Input.action_release(&"move_forward")
			continue
		_look((((s.get("pigs") as Array)[k] as Dictionary)["m"] as Node3D).global_position)
		if String(s.call("offer", player.global_position)) == "":
			Input.action_press(&"move_forward")
			continue
		# (As long as it takes to see it is green.)
		Input.action_release(&"move_forward")
		await _wait(0.35)
		if String(s.call("offer", player.global_position)) != "":
			await _press()
	Input.action_release(&"move_forward")
	root.get_viewport().get_camera_3d().remove_meta(&"forward")
	_ok(int(s.get("caught")) == 5, "pigs %d in %.0f s" % [s.get("caught"), t])


func _stump() -> void:
	var t := 0.0
	while int(s.get("state")) == 3 and t < 60.0:
		await physics_frame
		t += 1.0 / 60.0
		if absf(float(s.get("beat_in"))) < 0.05 and int(s.get("_beat_n")) < 4 and not bool(s.get("_heaved")):
			await _press()
			t += 0.03
	_ok(int(s.get("pulls")) == 7, "pulls %d in %.0f s" % [s.get("pulls"), t])


func _down() -> void:
	var t := 0.0
	while int(s.get("state")) == 3 and int(s.get("things")) < 3 and t < 90.0:
		await physics_frame
		t += 1.0 / 60.0
		if bool(s.get("bump")) or bool(s.get("_busy")):
			Input.action_release(&"interact")
		else:
			Input.action_press(&"interact")
	Input.action_release(&"interact")
	_ok(int(s.get("things")) == 3, "things %d in %.0f s" % [s.get("things"), t])


func _morning(world: Object, day: float, hour: int) -> void:
	world.call("set_elapsed", day * 1200.0 + (260.0 if hour == 1 else 700.0))
	await _wait(1.0)
	for q in 14:
		for what in ["morning_card", "letter_panel", "show_menu", "depot_menu"]:
			var m := ranch.get(what) as Node
			if m != null and bool(m.call("is_open")):
				m.call("close" if m.has_method("close") else "hide")
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await _wait(1.0)
		if bool(ranch.call("scene_free")):
			break
