extends SceneTree
## TWITCHY TAIL (world/twitchy_tail.gd) with the real keys. --miss lets the first three go.
##   -- [--from=0..2] [--only] [--miss] [--pause] (Esc while the first one falls)   TWP_DONE
var ranch: Node
var player: CharacterBody3D
var s: Node3D
var bad := 0
var sloppy := false


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	bad += int(not good)
	print("TWP %s %s" % ["ok  " if good else "BAD ", what])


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
	for a in args:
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
	(load("res://world/kept_turns.gd") as Script).set("looked_at", "tail")
	# (A new place that is waiting goes before her, on the card and in the day.)
	for row: Dictionary in (load("res://systems/story_calendar.gd") as Script).get("ORDER"):
		for f: String in row.begun:
			story.call("set_flag", f)
		story.call("set_flag", row.done)
	for f in ["has_scoop", "met_fennel", "depot_explained", "first_bloomed_delivery", "cab_intro", "cab_broken", "stray_met", "stray_told", "stray_down", "ursa_seen"]:
		story.call("set_flag", f)
	story.call("set_flag", (load("res://encounters/canon_spots.gd") as Script).call("flag", &"pinkiepie"))
	story.call("set_flag", (load("res://encounters/canon_spots.gd") as Script).call("flag", &"fluttershy"))
	story.call("set_var", "tail_n", first)
	((ranch.get("_game_state") as Object).get("ledger") as Object).call("shut", 40)
	s = ranch.call("twitchy_tail")
	var world: Object = ranch.get("_world")
	var pen: Node = null
	for p: Node3D in ranch.call("_plot_slots"):
		if p.call("get_built") != null:
			pen = p.call("get_built")
			break
	var inst: PonyInstance = PonyInstance.create(&"pinkiepie")
	(ranch.get("_game_state") as Object).call("add_pony", inst)
	pen.call("add_pony", inst)
	var lawn: Vector2 = s.get("LAWN")
	for d in range(first, last + 1):
		await _morning(world, 6.0 + d)
		ranch.call("_place_player", s.call("_g", lawn + Vector2(5.5, -8.0), 0.1), 0.0)
		await _till(func() -> bool: return int(s.get("state")) == 1, 6.0)
		_ok(int(s.get("state")) == 1, "day %d: she is out (due %s, free %s)" % [d, s.call("_due"), ranch.call("scene_free")])
		if int(s.get("state")) != 1:
			break
		_ok(String((ranch.call("current_objective") as Dictionary).get("words", "")) == "Pinkie's tail is twitching", "the card: %s" % (ranch.call("current_objective") as Dictionary).get("words"))
		await _wait(2.5)
		for q in 10:
			if Cinematic.is_playing():
				print("TWP film first, skipped")
				Cinematic.shared(self).skip()
				await _wait(1.5)
		await _go((s.get("her") as Node3D).global_position, 2.4, 12.0)
		var word: String = s.call("offer", player.global_position)
		if word == "":
			print("TWP held: at %s film %s input %s paused %s on floor %s vel %s ui %s" % [player.global_position, Cinematic.is_playing(), player.is_physics_processing(), paused, player.is_on_floor(), player.velocity, ranch.get_children().filter(func(c: Node) -> bool: return c is CanvasLayer and (c as CanvasLayer).visible).map(func(c: Node) -> String: return c.name)])
		_ok(word != "", "offer '%s' from %.1f m" % [word, s.call("_far", (s.get("her") as Node3D).global_position)])
		await _press()
		if d < 2:
			await _till(func() -> bool: return int(s.get("state")) == 3, 20.0)
			var seen := 0
			while int(s.get("state")) == 3:
				# Under it: the bed is two metres in front of you.
				await _till(func() -> bool: return s.get("falling") != null or int(s.get("state")) != 3, 12.0)
				if int(s.get("state")) != 3:
					break
				var it: Node3D = s.get("falling")
				seen += 1
				if args.has("--pause") and seen == 1:
					ranch.set("_interactive", true)
					await _wait(0.3)
					var a: Array = [s.get("state"), it.global_position, player.global_position]
					var held: bool = await (load("res://scenes/test/pause_keys.gd") as Script).call("menu", self)
					var same: bool = held and is_instance_valid(it) and s.get("falling") == it and int(s.get("state")) == a[0]
					_ok(same and it.global_position.distance_to(a[1]) < 3.0 and player.global_position.distance_to(a[2]) < 1.0, "the menu in the middle of a fall: held %s, before %s, after %s" % [held, a, [s.get("state"), it.global_position if is_instance_valid(it) else null, player.global_position]])
				var to: Vector3 = s.get("lands")
				var what: StringName = it.get_meta(&"id")
				var back := [false]
				var anvil: bool = it.get_meta(&"id") == &"tw_anvil"
				if anvil or args.has("--miss") and seen <= 3:
					await _till(func() -> bool: return s.get("falling") == null, 6.0)
					continue
				var began: Vector3 = player.global_position
				var way := [0.0, INF, (to - (s.get("bed_at") as Vector3)).length(), began, 0.0]
				await _till(func() -> bool:
					way[0] += player.global_position.distance_to(way[3])
					way[3] = player.global_position
					way[1] = minf(way[1], ((to - (s.get("bed_at") as Vector3)) * Vector3(1, 0, 1)).length())
					way[4] += 1.0 / 60.0
					var gap := (to - (s.get("bed_at") as Vector3)) * Vector3(1, 0, 1)
					if s.get("falling") == null:
						return true
					var me := (to - player.global_position) * Vector3(1, 0, 1)
					if gap.length() < 0.8:
						Input.action_release(&"move_forward")
						return false
					# Too close to it: off a little, and round.
					if me.length() < 1.2:
						back[0] = true
					elif me.length() > 2.6:
						back[0] = false
					root.get_viewport().get_camera_3d().set_meta(&"forward", -me.normalized() if back[0] else me.normalized())
					Input.action_press(&"move_forward")
					return false, 6.0)
				Input.action_release(&"move_forward")
				print("TWP      %s: caught %d, broke %d | %.1f m off at first, %.1f at best, walked %.1f m in %.1f s" % [what, s.get("caught"), s.get("missed"), way[2], way[1], way[0], way[4]])
			root.get_viewport().get_camera_3d().remove_meta(&"forward")
			_ok(int(story.call("get_var", "tail_n", 0)) == d + 1, "day done: caught %d, broke %d" % [s.get("caught"), s.get("missed")])
			_ok(int(s.get("caught")) >= 4 - 2 * d, "enough of them can be reached")
		else:
			await _till(func() -> bool: return int(s.get("state")) == 4, 20.0)
			var spot: Vector2 = s.get("UNDER")
			await _go(s.call("_g", lawn + Vector2(-3, -4)), 1.0, 8.0)
			await _press()
			await _wait(2.5)
			await _go(s.call("_g", spot + Vector2(-2.5, -1.5)), 1.0, 10.0)
			await _press()
			await _wait(2.5)
			await _go(s.call("_g", spot), 0.8, 8.0)
			_ok(String(s.call("offer", player.global_position)) == "listen here", "offer there")
			await _press()
			await _till(func() -> bool: return int(s.get("state")) == 5, 60.0)
			_ok(bool(story.call("has_flag", "tail_done")), "she left the bed")
		await _wait(3.0)
	if last == 2:
		await _morning(world, 12.0)
		ranch.call("_place_player", s.call("_g", (s.get("UNDER") as Vector2) + Vector2(-4, 5), 0.1), -0.6)
		await _wait(3.0)
		_ok(s.get("_kept") != null, "it is still there")
	print("TWP_DONE bad=%d" % bad)
	quit()


func _morning(world: Object, day: float) -> void:
	world.call("set_elapsed", day * 1200.0 + 260.0)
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
