extends SceneTree
## DEAD LETTERS (world/dead_letters.gd) with the real keys.
##   -- [--off] (she says yes and walks away from it) [--from=0..2] [--only] [--after] (the machine is dead) [--sent] (and then she is sent away)   DLP_DONE
var ranch: Node
var player: CharacterBody3D
var s: Node3D
var bad := 0
var sloppy := false


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	bad += int(not good)
	print("DLP %s %s" % ["ok  " if good else "BAD ", what])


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
	(load("res://world/kept_turns.gd") as Script).set("looked_at", "dead")
	for f in ["has_scoop", "met_fennel", "depot_explained", "first_bloomed_delivery", "mail_met", "mail_flown", "mail_dent", "mail_done", "cab_intro", "ursa_seen"]:
		story.call("set_flag", f)
	# (A new place that is waiting goes before her on the card.)
	for row: Dictionary in (load("res://systems/story_calendar.gd") as Script).get("ORDER"):
		for f: String in row.begun:
			story.call("set_flag", f)
		story.call("set_flag", row.done)
	story.call("set_flag", (load("res://encounters/canon_spots.gd") as Script).call("flag", &"derpyhooves"))
	story.call("set_var", "dead_n", first)
	((ranch.get("_game_state") as Object).get("ledger") as Object).call("shut", 40)
	s = ranch.call("dead_letters")
	var world: Object = ranch.get("_world")
	var pen: Node = null
	for p: Node3D in ranch.call("_plot_slots"):
		if p.call("get_built") != null:
			pen = p.call("get_built")
			break
	var inst: PonyInstance = PonyInstance.create(&"derpyhooves")
	(ranch.get("_game_state") as Object).call("add_pony", inst)
	pen.call("add_pony", inst)
	for d in range(first, last + 1):
		await _morning(world, 6.0 + d)
		ranch.call("_place_player", s.call("_g", (s.get("HOME") as Vector2) + Vector2(7, 0), 0.1), 0.0)
		await _till(func() -> bool: return int(s.get("state")) == 1, 6.0)
		_ok(int(s.get("state")) == 1, "day %d: she is out (due %s, free %s)" % [d, s.call("_due"), ranch.call("scene_free")])
		if int(s.get("state")) != 1:
			break
		_ok(String((ranch.call("current_objective") as Dictionary).get("words", "")) == "Derpy has some post", "the card: %s" % (ranch.call("current_objective") as Dictionary).get("words"))
		await _wait(2.5)
		await _go((s.get("her") as Node3D).global_position, 2.2, 12.0)
		_ok(String(s.call("offer", player.global_position)) == "help Derpy with her post", "offer '%s' (at %s, her %s, film %s, free %s)" % [s.call("offer", player.global_position), player.global_position, (s.get("her") as Node3D).global_position, Cinematic.is_playing(), ranch.call("scene_free")])
		await _press()
		if args.has("--off"):
			await _walks_off(story)
			print("DLP_DONE bad=%d" % bad)
			quit()
			return
		for k in 3:
			await _till(func() -> bool: return int(s.get("at_now")) == k, 20.0)
			await _wait(2.5)
			var to: Vector3 = s.call("_stand", k)
			var from := player.global_position
			await _go(to, 1.5, 40.0)
			var far := float(s.call("_far", to))
			if far > 3.0:
				# Something is in a straight line's way: from the open side of it.
				ranch.call("_place_player", to + Vector3(0, 0.1, 0), 0.0)
			await _wait(1.2)
			_ok(String(s.call("offer", player.global_position)) == "post it", "%d.%d: there ('%s', %.0f m walked, stuck %.1f short)" % [d, k, s.call("offer", player.global_position), from.distance_to(to), far])
			await _press()
			await _wait(1.0)
		await _till(func() -> bool: return int(s.get("state")) == 4, 60.0)
		_ok(int(story.call("get_var", "dead_n", 0)) == d + 1, "delivered: %s" % story.call("get_var", "dead_n", 0))
		await _wait(3.0)
	_ok(last < 2 or bool(story.call("has_flag", "dead_note")), "the letter for later")
	if args.has("--after"):
		story.call("set_flag", (load("res://world/last_night.gd") as Script).get("FLAG"))
	if args.has("--sent"):
		s.set("test_sent", true)
	await _morning(world, 12.0)
	for k in 3:
		var at: Vector3 = s.call("_stand", k) if int(s.get("n")) == 2 else s.call("_g", ((s.get("SPOTS") as Array)[6 + k] as Array)[0])
		var step: Vector3 = s.call("_step", 6 + k)
		ranch.call("_place_player", at, atan2(-(step.x - at.x), -(step.z - at.z)))
		await _wait(2.5)
	if args.has("--sent"):
		ranch.call("_place_player", s.call("_g", (s.get("NOTE_AT") as Vector2) + Vector2(0, 3), 0.1), 0.0)
		await _wait(1.5)
		await _go(s.call("_g", s.get("NOTE_AT")), 1.0, 5.0)
		_ok(String(s.call("offer", player.global_position)) == "read it", "offer '%s'" % s.call("offer", player.global_position))
		await _press()
		await _wait(13.0)
		_ok(bool(story.call("has_flag", "dead_read")), "read")
	print("DLP_DONE bad=%d" % bad)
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


## Yes to Derpy, and then home over the meadow. Is she let go, is nothing held up by it, and can it be had again the same day?
func _walks_off(story: Object) -> void:
	await _till(func() -> bool: return int(s.get("at_now")) == 0, 20.0)
	await _wait(2.0)
	for to: Vector2 in [Vector2(-78, -8), Vector2(-92, 8), Vector2(-106, 20), Vector2(-112, 34)]:
		await _go(s.call("_g", to), 2.0, 12.0)
	print("DLP walked to %.0v, %.0f m from the door" % [player.global_position, s.call("_far", s.call("_stand", 0))])
	var free := await _till(func() -> bool: return not bool(ranch.call("mid_story")), 90.0)
	_ok(free, "nothing is held up any more (state %s)" % s.get("state"))
	_ok(int(story.call("get_var", "dead_n", 0)) == int(s.get("n")), "the day is not used up")
	if not free:
		return
	await _wait(8.0)
	ranch.call("_place_player", s.call("_g", (s.get("HOME") as Vector2) + Vector2(9, 3), 0.1), 0.0)
	_ok(await _till(func() -> bool: return int(s.get("state")) == 1, 25.0), "she waits by her sack again (state %s)" % s.get("state"))
	await _wait(1.0)
	await _go((s.get("her") as Node3D).global_position, 2.2, 12.0)
	_ok(String(s.call("offer", player.global_position)) == "help Derpy with her post", "and asks again: '%s'" % s.call("offer", player.global_position))
	await _press()
	_ok(await _till(func() -> bool: return int(s.get("at_now")) == 0, 20.0), "the first picture again")
