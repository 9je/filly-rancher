extends SceneTree
## EVERY JUMP LANDS (world/jumps.gd): JUMP <what> ok|BAD why   JUMPS_DONE <bad>    headless, --fixed-fps 60   -- --people [--only=stories|games] [--ids=a,b]
## --back: the stories from the last to the first, each after a later one. --yours: she whose game it is lives in your pen.
## --again: you walk off in the middle of her game and come back: she has it for you again. LEFT <id> ok|BAD
const RealInput := preload("res://test_input/real_input.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	ranch.set("_interactive", true)
	var J: GDScript = load("res://world/jumps.gd")
	var j: RefCounted = J.new(ranch)
	var enc: Object = ranch.get("hunt").get("encounters")
	var player: Node3D = ranch.get("player")
	var bad := 0
	var all := OS.get_cmdline_user_args()
	var ids: PackedStringArray = []
	for a in all:
		if a.begins_with("--ids="):
			ids = a.substr(6).split(",")
	if not all.has("--only=games"):
		var stories: Array = J.call("stories")
		if all.has("--back"):
			stories.reverse()
			await j.call("story", stories[0])
		for id: StringName in stories:
			if not ids.is_empty() and not ids.has(String(id)):
				continue
			var ok: bool = await j.call("story", id)
			for i in 120:
				await physics_frame
			# (The gates are set by what you own again at each purchase and each new day: the lake shut, and no hurricane, 2026-12-31.)
			ranch.call("_apply_permits")
			if ok and id != &"canterlot" and id != &"ursa_night" and ranch.call("_valley_place", id, ranch.get("_world").call("phase")) == Vector3.INF:
				print("  shut again behind a fence")
				ok = false
			print("JUMP story %s %s at %s day %d, paused %s, menu '%s', scene %s" % [id, "ok" if ok else "BAD no place", player.global_position.round(), int(ranch.get("_world").call("cycle_index")) + 1, paused, ranch.call("blocking_menu"), Cinematic.is_playing()])
			bad += int(not ok)
	if not all.has("--only=stories"):
		for id: StringName in J.call("games"):
			if not ids.is_empty() and not ids.has(String(id)):
				continue
			if all.has("--yours"):
				_pen(ranch, &"pinkiepie" if id == &"pinkamena" else id)
				await process_frame
			var ok: bool = j.call("game", id)
			var began := false
			for i in 720:
				await physics_frame
				began = _hers(enc, id) != null
				if began:
					break
			if not began:
				for p: Node3D in ranch.get("spawner").call("get_spawned"):
					if p.call("get_data") != null and p.call("get_data").id == id:
						print("  she is %.1f m off, metas %s, turn waits %s, may begin %s, at a game %s" % [p.global_position.distance_to(player.global_position), p.get_meta_list(), enc.call("wait_turn", p), enc.call("_may_begin", p, 5.0, 0.1), ranch.call("at_a_game")])
			print("JUMP game %s %s" % [id, "ok" if ok and began else "BAD never began (placed %s, on now %s, phase %s)" % [ok, (enc.get("_games") as Dictionary).size(), ranch.get("_world").call("phase")]])
			bad += int(not (ok and began))
			if began and all.has("--again"):
				bad += int(not await _left(ranch, j, enc, id))
	print("JUMPS_DONE %d" % bad)
	quit()


func _pen(ranch: Node, id: StringName) -> void:
	for s: Node in ranch.call("_plot_slots"):
		if s.call("get_built") == null:
			if s.has_method("set_overgrown"):
				s.call("set_overgrown", false)
			s.call("build", load("res://data/plots/pen_grand.tres"))
		var pen: Node = s.call("get_built")
		if pen == null or not pen.has_method("is_full"):
			continue
		for inst: Object in pen.call("ponies"):
			if inst.get("data_id") == id:
				return
			pen.call("release_body", inst.get("uid"), ranch).queue_free()
			ranch.get("_game_state").call("remove_pony", inst.get("uid"))
		var inst: Object = load("res://systems/pony_instance.gd").call("create", id)
		ranch.get("_game_state").call("add_pony", inst)
		print("  in your pen: %s %s" % [id, pen.call("add_pony", inst)])
		return


func _hers(enc: Object, id: StringName) -> Node:
	for g: Variant in (enc.get("_games") as Dictionary).values():
		# (Not of the one the jump has just taken away: Carrot Top was waving by the orchard already.)
		if is_instance_valid(g) and is_instance_valid(g.get("pony")) and not (g.get("pony") as Node).is_queued_for_deletion() and String((g.get_script() as Script).resource_path).get_file().get_basename() == String(id):
			return g
	return null


func _left(ranch: Node, j: RefCounted, enc: Object, id: StringName) -> bool:
	var g := _hers(enc, id)
	var p0: Variant = g.get("pony")
	var last := ""
	for i in 900:
		if not is_instance_valid(g) or StringName(g.get("phase")) == &"play":
			break
		last = "%s, won %s, done %s, tick %d, she is %.1f m off" % [g.get("phase"), g.get("won"), g.get("done"), i,
			(p0 as Node3D).global_position.distance_to((ranch.get("player") as Node3D).global_position) if is_instance_valid(p0) else -1.0]
		await physics_frame
	for i in 90:
		await physics_frame
	var part := String(g.get("phase")) if is_instance_valid(g) else "gone: %s, she is there %s, on now %s" % [last, is_instance_valid(p0),
		(enc.get("_games") as Dictionary).values().filter(func(o: Variant) -> bool: return is_instance_valid(o)).map(func(o: Node) -> String: return String((o.get_script() as Script).resource_path).get_file())]
	var pony: Variant = g.get("pony") if is_instance_valid(g) else null
	if pony == null or not is_instance_valid(pony):
		print("LEFT %s BAD she is gone (%s)" % [id, part])
		return false
	var at: Vector3 = (pony as Node3D).global_position
	var was := g.get_instance_id()
	var far := at + (Vector3(-70, 0, 0) - at * Vector3(1, 0, 1)).normalized() * 60.0
	ranch.call("_place_player", ranch.call("_ground_point", far) + Vector3(0, 0.3, 0), 0.0)
	var ended := false
	for i in 1500:
		await physics_frame
		paused = false
		g = _hers(enc, id)
		if g == null or g.get_instance_id() != was:
			ended = true
			break
	if not is_instance_valid(pony):
		print("LEFT %s BAD she went (%s, ended %s)" % [id, part, ended])
		return false
	j.call("place", (pony as Node3D).global_position, 5.0)
	var by_e := false
	for i in 1500:
		await physics_frame
		paused = false
		# (By herself, or, so soon after a game, asked: up to her and E.)
		if i > 240 and _hers(enc, id) == null or i > 700:
			if i % 120 == 0:
				j.call("place", (pony as Node3D).global_position, 1.8)
			if enc.call("hailed") == pony and i % 20 == 0:
				by_e = true
				RealInput.press(&"interact")
			elif i % 20 == 5:
				RealInput.release(&"interact")
		g = _hers(enc, id)
		if g != null and (not ended or StringName(g.get("phase")) in [&"show", &"play"]):
			print("LEFT %s ok (in her %s; it %s)" % [id, part, ("began again" + (", asked by E" if by_e else "")) if ended else "waited for you"])
			return true
	var here: Node3D = ranch.get("player")
	print("  metas %s, resting %s, others %s, fenced %s, taken ground %s, turn waits %s, leaving %s, hunted %s, yours %s, menu '%s', free %s, floor %s" % [
		pony.get_meta_list(), enc.call("resting", pony, 5.0), (enc.call("live_others", pony) as Array).map(func(n: Node) -> String: return "%s %.0f m" % [n.name, n.global_position.distance_to(here.global_position)]),
		enc.call("_fenced_off", pony), enc.call("on_taken_ground", here.global_position), enc.call("wait_turn", pony), pony.call("is_leaving"),
		(ranch.get("hunt") as Object).call("_huntable", pony), enc.call("_is_yours", pony), ranch.call("blocking_menu"), ranch.call("mid_story"), here.global_position.round()])
	print("LEFT %s BAD not again (%s, ended %s, she is %.1f m off, hailed %s)" % [id, part, ended, (pony as Node3D).global_position.distance_to((ranch.get("player") as Node3D).global_position), enc.call("hailed")])
	return false
