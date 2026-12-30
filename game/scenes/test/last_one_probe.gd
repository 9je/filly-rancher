extends SceneTree
## THE LAST ONE (world/last_one.gd), from the step to somepony new, walked with the real keys.
##   -- [--films] [--turn-back] (he is brought as far as the door, and it is let get dark)
##   [--more] (only what comes after you: more_acres.gd)   [--after-you] (the Mayor goes in)   LOP_DONE
var ranch: Node
var player: CharacterBody3D
var l: Node3D
var bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	bad += int(not good)
	print("LOP %s %s" % ["ok  " if good else "BAD ", what])


func _run() -> void:
	var films := "--films" in OS.get_cmdline_user_args()
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	(load("res://scenes/test/voice_watch.gd") as Script).call("on", self)
	player = ranch.get("player")
	var story: Object = ranch.call("get_story")
	story.call("set_var", "reveal_route", "steward")
	story.call("set_flag", "first_sight")
	for f in ["gold_seen", "has_scoop", "met_fennel", "depot_explained", "first_bloomed_delivery", "tumble_joined", "tumble_gone"]:
		story.call("set_flag", f)
	story.call("set_var", "gray_sent", 12)
	story.call("set_var", ranch.get("DELIVERED_IDS_VAR"), ["trixie", "cloudkicker", "lyra", "bonbon", "minuette", "octavia", "maudpie", "carrottop"])
	((ranch.get("_game_state") as Object).get("ponies") as Array).clear()
	if "--after-you" in OS.get_cmdline_user_args():
		# (He went yesterday.)
		story.call("set_var", "last_spike", 9)
		story.call("set_var", "gray_sent", 26)
	l = ranch.call("last_one")
	ranch.get("_world").call("set_elapsed", 9.0 * 1200.0 + 100.0)
	if "--after-you" in OS.get_cmdline_user_args():
		await _open()
		return
	ranch.set("_room", 0.0)  # (This is about the last one, and not the room before a scene: ranch.gd room_since().)
	await _till(func() -> bool: return int(l.get("state")) == 1, 60.0, false)
	_ok(int(l.get("state")) == 1, "Spike is on the step, trail %s" % l.call("lead"))
	if int(l.get("state")) != 1:
		print("LOP_DONE bad=%d" % bad)
		quit()
		return
	if "--more" in OS.get_cmdline_user_args():
		# Straight to what comes after you.
		l.call("_home_again")
		await l.call("_dark", true, 0.1)
		l.call("_somepony_new")
		await _till(func() -> bool: return int(l.get("state")) == 6, 200.0, films)
		_ok(int(l.get("state")) == 6, "the end")
		print("LOP_DONE bad=%d" % bad)
		quit()
		return
	var spike: Node3D = l.get("spike")
	ranch.call("_place_player", spike.global_position + Vector3(1.4, 0.1, 0.6), 0.0)
	await physics_frame
	_ok(ranch.call("current_objective").get("words") == "One left", "the card: %s" % ranch.call("current_objective").get("words"))
	_ok(l.call("offer", player.global_position) == "come on, then", "come on, then")
	l.call("use")
	var d: Transform3D = l.call("_door")
	var t := 0.0
	while not (l.get("_way") as Array).is_empty() and t < 150.0:
		if _flat(spike.global_position) > 3.0:
			t += await _go(spike.global_position, 2.6, 6.0)
		await physics_frame
		t += 1.0 / 60.0
	t += await _go(d * Vector3(0, 0, 2.6), 0.8, 10.0)
	await _till(func() -> bool: return int(l.get("_said")) >= 8, 4.0, false)
	print("LOP walked %.0f s, he said %d, he is %.1f m off" % [t, l.get("_said"), spike.global_position.distance_to(player.global_position)])
	_ok(l.call("offer", player.global_position) == "knock", "knock: %s" % l.call("offer", player.global_position))
	if "--turn-back" in OS.get_cmdline_user_args():
		ranch.get("_world").call("set_elapsed", 9.0 * 1200.0 + 800.0)
		await _till(func() -> bool: return int(l.get("state")) == 0, 3.0, false)
		_ok(int(l.get("state")) == 0 and spike.visible and not bool(spike.get("staged")), "home again, and nothing said")
		ranch.get("_world").call("set_elapsed", 10.0 * 1200.0 + 100.0)
		await _till(func() -> bool: return int(l.get("state")) == 1, 4.0, false)
		_ok(int(l.get("state")) == 1, "on the step again")
		print("LOP_DONE bad=%d" % bad)
		quit()
		return
	l.call("use")
	await _till(func() -> bool: return int(l.get("state")) == 0, 25.0, films)
	_ok(not spike.visible and int(story.call("get_var", "last_spike", -1)) == 9, "he is gone")
	await _open()


func _open() -> void:
	var films := "--films" in OS.get_cmdline_user_args()
	var story: Object = ranch.call("get_story")
	var d: Transform3D = l.call("_door")
	var t := 0.0
	ranch.get("_world").call("set_elapsed", 10.0 * 1200.0 + 100.0)
	ranch.set("_room", 0.0)
	await _till(func() -> bool: return int(l.get("state")) == 4, 60.0, false)
	_ok(int(l.get("state")) == 4, "the door is open")
	if "--after-you" in OS.get_cmdline_user_args():
		ranch.call("_place_player", (l.get("mayor") as Node3D).global_position + d.basis.z * 1.3 + Vector3(0, 0.1, 0), 0.0)
		await physics_frame
		_ok(l.call("offer", player.global_position) == "after you", "after you: %s" % l.call("offer", player.global_position))
		l.call("use")
		await _till(func() -> bool: return int(l.get("state")) == 6, 260.0, films)
		_ok(int(l.get("state")) == 6 and bool(l.get("boss")), "her place")
		_ok((l.call("placed") as Array).has("The Mayor"), "she is on the list")
		print("LOP_DONE bad=%d" % bad)
		quit()
		return
	ranch.call("_place_player", ranch.call("_ground_point", d * Vector3(-0.4, 0, 3.0)) + Vector3(0, 0.1, 0), 0.0)
	await physics_frame
	_ok(l.call("offer", player.global_position) == "go in", "go in: %s" % l.call("offer", player.global_position))
	l.call("use")
	await _till(func() -> bool: return int(l.get("state")) == 5, 10.0, false)
	var w: Node3D = l.get("works")
	for p: Vector2 in [Vector2(2.5, 10.0), Vector2(2.5, 20.0), Vector2(2.5, 24.9)]:
		t = await _go(w.call("at", p.x, 0.0, p.y), 0.3, 9.0)
	await _till(func() -> bool: return int(l.get("state")) == 6, 260.0, films)
	_ok(int(l.get("state")) == 6, "somepony new")
	_ok(not bool(w.get("inside")), "out of the works")
	print("LOP_DONE bad=%d" % bad)
	quit()


func _till(what: Callable, secs: float, films: bool) -> void:
	var t := 0.0
	while not bool(what.call()) and t < secs:
		if not films and Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await physics_frame
		t += 1.0 / 60.0


func _flat(to: Vector3) -> float:
	return Vector2(to.x - player.global_position.x, to.z - player.global_position.z).length()


func _go(to: Vector3, near: float, secs: float) -> float:
	var t := 0.0
	while t < secs and _flat(to) > near and int(l.get("state")) in [2, 5]:
		var d := ((to - player.global_position) * Vector3(1, 0, 1)).normalized()
		var cam := root.get_viewport().get_camera_3d()
		var f := (-cam.global_basis.z * Vector3(1, 0, 1)).normalized()
		_axis(&"move_right", &"move_left", d.dot(f.cross(Vector3.UP)))
		_axis(&"move_forward", &"move_back", d.dot(f))
		await physics_frame
		t += 1.0 / 60.0
	_axis(&"move_right", &"move_left", 0.0)
	_axis(&"move_forward", &"move_back", 0.0)
	if t >= secs:
		print("LOP stuck at %s on the way to %s" % [player.global_position, to])
	return t


func _axis(pos: StringName, neg: StringName, k: float) -> void:
	for e: Array in [[pos, k], [neg, -k]]:
		if e[1] > 0.02:
			Input.action_press(e[0], e[1])
		else:
			Input.action_release(e[0])
