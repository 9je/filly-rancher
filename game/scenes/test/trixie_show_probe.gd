extends SceneTree
## TRIXIE'S EVENING SHOWS (world/trixie_show.gd) with the real keys.
##   -- [--from=0..3] [--only] [--bad] (wrong rope first) [--after] (the machine is dead)   TSP_DONE
var ranch: Node
var player: CharacterBody3D
var s: Node3D
var bad := 0
var sloppy := false


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	bad += int(not good)
	print("TSP %s %s" % ["ok  " if good else "BAD ", what])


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
	var cam := root.get_viewport().get_camera_3d()
	if String(cam.name) == "ShowCam":
		cam.set_meta(&"forward", Vector3.BACK)
	else:
		cam.remove_meta(&"forward")


func _run() -> void:
	var first := 0
	var last := 3
	var after := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			first = int(a.substr(7))
		elif a == "--bad":
			sloppy = true
		elif a == "--after":
			after = true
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
	(load("res://world/kept_turns.gd") as Script).set("looked_at", "show")
	for f in ["has_scoop", "met_fennel", "depot_explained", "first_bloomed_delivery", "cab_intro"]:
		story.call("set_flag", f)
	story.call("set_var", "cab_items", 3)
	story.call("set_flag", (load("res://encounters/canon_spots.gd") as Script).call("flag", &"trixie"))
	if after:
		story.call("set_flag", (load("res://world/last_night.gd") as Script).get("FLAG"))
	story.call("set_var", "show_n", first)
	((ranch.get("_game_state") as Object).get("ledger") as Object).call("shut", 40)
	s = ranch.call("trixie_show")
	var world: Object = ranch.get("_world")
	world.call("set_elapsed", 5.0 * 1200.0 + 720.0)
	await _wait(0.5)
	_ok(int(s.get("state")) == 0, "no show while the cabinet stands")
	story.call("set_flag", "cab_broken")
	var pen: Node = null
	for p: Node3D in ranch.call("_plot_slots"):
		if p.call("get_built") != null:
			pen = p.call("get_built")
			break
	var inst: PonyInstance = PonyInstance.create(&"trixie")
	(ranch.get("_game_state") as Object).call("add_pony", inst)
	pen.call("add_pony", inst)
	var cab: Node3D = ranch.call("vanishing_cabinet")
	# (Away from whoever has a game to show by the house: that is a pony's, and it is hers to finish.)
	ranch.call("_place_player", cab.call("_p", Vector2(-3.5, 7.0), 0.1), 0.0)
	for night in range(first, last + 1):
		# Dusk.
		world.call("set_elapsed", (6.0 + night) * 1200.0 + 700.0)
		await _till(func() -> bool: return int(world.call("phase")) == 2, 30.0)
		await _wait(1.0)
		for what in ["morning_card", "letter_panel", "show_menu", "depot_menu"]:
			var m := ranch.get(what) as Node
			if m != null and bool(m.call("is_open")):
				print("TSP open: ", what)
				m.call("close" if m.has_method("close") else "hide")
		for q in 40:
			if Cinematic.is_playing():
				print("TSP a film is on: ", Cinematic.shared(self).get("_shots") if q == 0 else "")
				Cinematic.shared(self).skip()
			await _wait(1.0)
			if bool(ranch.call("scene_free")):
				break
		_ok(bool(ranch.call("scene_free")), "nothing in the way")
		if not bool(ranch.call("scene_free")):
			print("TSP because: room %s came %s asleep %s game %s menu %s talk %s mid %s" % [ranch.call("room_since"), ranch.call("_came_for_it"), ranch.get("_sleeping"), ranch.call("at_a_game"),
				ranch.call("blocking_menu"), (ranch.get("people") as Object).call("is_talking"), ranch.call("mid_story")])
			var enc: Object = (ranch.get("hunt") as Object).get("encounters")
			for g: Node in (enc.get("_games") as Dictionary).values():
				print("TSP a game: %s %s at %s, you %s, %.0f m, left %s part %s" % [(g.get("pony") as Node).call("get_data").id, g.get("phase"), (g.get("pony") as Node3D).global_position, player.global_position,
					player.global_position.distance_to((g.get("pony") as Node3D).global_position), g.get_meta(&"left_t", 0.0), g.has_meta(&"took_part")])
		ranch.call("_place_player", cab.call("_p", Vector2(-7.5, 1.0), 0.1), 0.0)
		# (And on to the stage, where the card points: a game left behind by the house holds up nothing there.)
		var from: Vector3 = cab.call("stage_at")
		ranch.call("_place_player", from + ((cab.call("_p", Vector2(0.0, 9.0)) as Vector3) - from).normalized() * 10.0, 0.0)
		await _till(func() -> bool: return s.get("her") != null, 8.0)
		print("TSP at the stage: came %s free %s, %.0f m" % [ranch.call("_came_for_it"), ranch.call("scene_free"), s.call("_far", cab.call("stage_at"))])
		_ok(s.get("her") != null, "night %d: she is on (state %s, due %s, cab %s, free %s, far %.0f)" % [night, s.get("state"), s.call("_due"), cab.get("state"), ranch.call("scene_free"), s.call("_far", cab.call("stage_at"))])
		if s.get("her") == null:
			break
		if night < 3:
			_ok(String((ranch.call("current_objective") as Dictionary).get("words", "")) == "Trixie has a show tonight", "the card: %s" % (ranch.call("current_objective") as Dictionary).get("words"))
		await _wait(2.0)
		await _go(cab.call("_p", Vector2(-6.4, -4.4)), 0.8, 8.0)
		await _go(cab.call("_p", Vector2(0, -4.6)), 1.0, 8.0)
		_ok(String(s.call("offer", player.global_position)) == "work the ropes", "offer '%s' at %s" % [s.call("offer", player.global_position), player.global_position])
		await _press()
		await _wait(0.2)
		_ok(int(s.get("state")) == 2, "the show is on")
		var fast := 99.0
		var t0 := 0.0
		while int(s.get("state")) == 2 and t0 < 90.0:
			await _till(func() -> bool: return int(s.get("cue")) >= 0 or int(s.get("state")) != 2, 8.0)
			var c := int(s.get("cue"))
			if c < 0:
				continue
			if sloppy and int(s.get("k")) == 2:
				c = (c + 1) % 4
			# As long as it takes to hear it.
			await _wait(0.7)
			await _go(cab.call("_p", (s.get("ROPES") as Array)[c] + Vector2(0, -0.5)), 0.5, 4.0)
			if int(s.get("cue")) >= 0:
				fast = minf(fast, float(s.get("_t")))
			await _press()
			await _wait(0.4)
			if sloppy and int(s.get("k")) == 2:
				_ok(int(s.get("wrong")) == 1, "the wrong rope")
				await _till(func() -> bool: return int(s.get("cue")) < 0, 6.0)
			t0 += 1.0
		_ok(int(s.get("right")) >= int((s.get("CUES") as Array)[mini(night, 2)]) - int(sloppy), "night %d: %d right, %d wrong, the closest %.1f s to spare" % [night, s.get("right"), s.get("wrong"), fast])
		await _till(func() -> bool: return int(s.get("state")) != 3 or night >= 3 and int(story.call("get_var", "trixie_day", -1)) == 6 + night, 60.0)
		await _wait(1.0)
		_ok(int(story.call("get_var", "show_n", 0)) == mini(night + 1, 3), "played: %s" % story.call("get_var", "show_n", 0))
		_ok(root.get_viewport().get_camera_3d().name != &"ShowCam", "the camera is yours again")
		await _wait(3.0)
	_ok(last < 2 or bool(story.call("has_flag", "show_done")), "done")
	print("TSP_DONE bad=%d" % bad)
	quit()
