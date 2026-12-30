extends SceneTree
## TUMBLE'S TAG (world/tumble_tag.gd).  -- [--keep] (take it off her on the way)   TTP_DONE
var ranch: Node
var player: CharacterBody3D
var l: Node3D
var bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	bad += int(not good)
	print("TTP %s %s" % ["ok  " if good else "BAD ", what])


func _her() -> Node3D:
	return (ranch.get("people") as Node).call("npc", &"tumble")


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	player = ranch.get("player")
	var story: Object = ranch.call("get_story")
	story.call("set_var", "reveal_route", "steward")
	for f in ["first_sight", "gold_seen", "has_scoop", "met_fennel", "depot_explained", "first_bloomed_delivery", "tumble_joined"]:
		story.call("set_flag", f)
	(ranch.get("people") as Node).call("populate")
	story.call("set_var", "gray_sent", 4)
	((ranch.get("_game_state") as Object).get("ledger") as Object).call("shut", 40)
	(ranch.get("_game_state") as Object).call("add_pony", PonyInstance.create(&"lyra"))
	l = ranch.call("tumble_tag")
	ranch.get("_world").call("set_elapsed", 9.0 * 1200.0 + 100.0)
	await _till(func() -> bool: return int(story.call("get_var", "tumble_word", -1)) == 9, 60.0)
	_ok(int(story.call("get_var", "tumble_word", -1)) == 9 and int(l.get("state")) == 0, "she says something, no tag yet")
	story.call("set_var", "gray_sent", 6)
	ranch.get("_world").call("set_elapsed", 10.0 * 1200.0 + 100.0)
	# (Room is left between two things since 2026-12-24: ranch.gd room_since().)
	await _till(func() -> bool: return int(l.get("state")) == 1, 60.0)
	_ok(int(l.get("state")) == 1, "a tag on her")
	if int(l.get("state")) != 1:
		print("TTP_DONE bad=%d" % bad)
		quit()
		return
	await _wait(2.0)
	_ok(String((ranch.call("current_objective") as Dictionary).get("words", "")) == "Tumble has news", "the card: %s" % (ranch.call("current_objective") as Dictionary).get("words"))
	ranch.call("_place_player", _her().global_position + Vector3(1.4, 0.1, 1.2), 0.0)
	await _wait(0.1)
	_ok(l.call("offer", player.global_position) == "fix her bow", "fix her bow")
	l.call("use")
	await _till(func() -> bool: return int(l.get("state")) == 3, 14.0)
	_ok(int(l.get("state")) == 3, "off she goes")
	if "--keep" in OS.get_cmdline_user_args():
		await _wait(4.0)
		ranch.call("_place_player", _her().global_position + Vector3(1.0, 0.1, 0.8), 0.0)
		await _wait(0.1)
		_ok(l.call("offer", player.global_position) == "take the tag off" and bool(l.call("use")), "take the tag off")
		await _wait(8.0)
		_ok(int(l.get("state")) == 0 and _her() != null and not bool(story.call("has_flag", "tumble_gone")), "she stays")
		ranch.get("_world").call("set_elapsed", 11.0 * 1200.0 + 100.0)
		await _wait(2.0)
		_ok(int(l.get("state")) == 0, "not the next morning")
		ranch.get("_world").call("set_elapsed", 12.0 * 1200.0 + 100.0)
		await _till(func() -> bool: return int(l.get("state")) == 1, 60.0)
		_ok(int(l.get("state")) == 1, "another tag")
		# You never come: at dusk she goes by herself.
		ranch.get("_world").call("set_elapsed", 12.0 * 1200.0 + 700.0)
	var t0 := 0.0
	var bits := int(ranch.call("_current_bits"))
	while not bool(story.call("has_flag", "tumble_gone")) and t0 < 70.0:
		await physics_frame
		t0 += 1.0 / 60.0
	print("TTP the way took %.0f s" % t0)
	_ok(bool(story.call("has_flag", "tumble_gone")), "in she went")
	await _wait(1.5)
	_ok(_her() == null and int(ranch.call("_current_bits")) - bits == 1500, "she is not in the valley, and a fee")
	print("TTP_DONE bad=%d" % bad)
	quit()


func _wait(secs: float) -> void:
	for i in int(secs * 60.0):
		await physics_frame


func _till(what: Callable, secs: float) -> void:
	var t := 0.0
	while not bool(what.call()) and t < secs:
		if Cinematic.is_playing() and not "--films" in OS.get_cmdline_user_args():
			Cinematic.shared(self).skip()
		await physics_frame
		t += 1.0 / 60.0
