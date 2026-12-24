extends SceneTree
## OPEN HOUSE (world/open_house.gd): the morning after, a pony placed at the counter's own call, and the next
## morning's visitor. [--out=dir] keeps a picture at each stop (needs a screen).   OHP_DONE
var ranch: Node
var player: CharacterBody3D
var bad := 0
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	bad += int(not good)
	print("OHP %s %s" % ["ok  " if good else "BAD ", what])


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	player = ranch.get("player")
	var gs: Object = ranch.get("_game_state")
	var story: Object = ranch.call("get_story")
	for f in ["first_sight", "has_scoop", "met_fennel", "depot_explained", "first_bloomed_delivery", "heist_tea", "heist_end", "ending_free"]:
		story.call("set_flag", f)
	story.call("set_var", "reveal_route", "heist")
	story.call("set_var", "heist_end_day", 9)
	(gs.get("ledger") as Object).set("balance", 1500)
	_ok(not bool(ranch.call("homes_real")), "not yet")
	ranch.get("_world").call("set_elapsed", 10.0 * 1200.0 + 60.0)
	await _wait(1.5)
	_ok(bool(ranch.call("homes_real")) and bool(ranch.call("act_one")), "it is real")
	_ok(int((gs.get("ledger") as Object).call("payable")) == 0, "nothing owed: %d" % int((gs.get("ledger") as Object).call("payable")))
	_ok(ranch.get_node_or_null(^"Buildings/Depot/SunnyDressing") != null, "the bunting is back")
	var o: Node3D = ranch.call("open_house")
	_ok(o.get("derpy") != null, "Derpy has the door")
	var pen: Node = null
	for s: Node3D in ranch.call("_plot_slots"):
		if s.call("get_built") != null:
			pen = s.call("get_built")
			break
	var inst: PonyInstance = PonyInstance.create(&"lyra")
	gs.call("add_pony", inst)
	pen.call("add_pony", inst)
	await _wait(0.3)
	_ok(bool((ranch.call("deliver_pony", inst.uid) as Dictionary).get("ok")), "placed")
	await _till(func() -> bool: return not Cinematic.is_playing(), 12.0)
	_ok((story.call("get_var", "homed", []) as Array).size() == 1, "she is on the list")
	await _wait(1.0)
	_ok(int(o.get("state")) == 0, "nopony visits the day she moved in")
	var spike: Node3D = ranch.get("spike")
	ranch.call("_place_player", ranch.call("_ground_point", spike.global_position + Vector3(-3, 0, -4)) + Vector3(0, 0.1, 0), 0.0)
	ranch.get("_world").call("set_elapsed", 11.0 * 1200.0 + 60.0)
	await _till(func() -> bool: return int(o.get("state")) == 1, 6.0)
	_ok(int(o.get("state")) == 1, "somepony on the road")
	await _wait(3.0)
	_shot("road")
	await _till(func() -> bool: return int(o.get("state")) == 2 and not Cinematic.is_playing(), 20.0)
	_ok(int(o.get("state")) == 2, "at the mailbox")
	var yard: Node3D = ranch.get("_yard")
	_ok(yard != null and yard.get("pony") != null, "and the yard is hers")
	var her: Node3D = o.get("her")
	await _wait(0.5)
	_ok(String((ranch.call("current_objective") as Dictionary).get("words", "")) == "Somepony at the mailbox", "the card: %s" % (ranch.call("current_objective") as Dictionary).get("words"))
	ranch.call("_place_player", her.global_position + Vector3(-1.8, 0.1, 0.4), 0.0)
	await _wait(0.2)
	var bits := int(ranch.call("_current_bits"))
	_ok(o.call("offer", player.global_position) == "hi!" and bool(o.call("use")), "hi!")
	_ok(int(ranch.call("_current_bits")) - bits == 60, "a gift")
	await _wait(1.0)
	_shot("hi")
	_ok((o.get("_pots") as Array).size() == 1, "a pot by the door at %s" % ((o.get("_pots") as Array)[0] as Node3D).global_position)
	await _till(func() -> bool: return int(o.get("state")) == 0, 20.0)
	_ok(int(o.get("state")) == 0 and o.get("her") == null, "home again")
	await _wait(1.0)
	_ok(int(o.get("state")) == 0, "one a morning")
	print("OHP_DONE bad=%d" % bad)
	quit()


func _shot(what: String) -> void:
	if out != "":
		preload("res://scenes/test/shot_image.gd").of(root).save_png("%s/%s.png" % [out, what])


func _wait(secs: float) -> void:
	for i in int(secs * 60.0):
		await physics_frame


func _till(what: Callable, secs: float) -> void:
	var t := 0.0
	while not bool(what.call()) and t < secs:
		await physics_frame
		t += 1.0 / 60.0
