extends SceneTree
## THE RUNAWAY (world/runaway.gd) with the real keys. --how=creep|chase, --end=send|free.   RWP_DONE
var ranch: Node
var player: CharacterBody3D
var r: Node3D
var bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	bad += int(not good)
	print("RWP %s %s" % ["ok  " if good else "BAD ", what])


func _run() -> void:
	var how := "creep"
	var end := "send"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--how="):
			how = a.substr(6)
		elif a.begins_with("--end="):
			end = a.substr(6)
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	player = ranch.get("player")
	var story: Object = ranch.call("get_story")
	story.call("set_var", "reveal_route", "steward")
	story.call("set_flag", "first_sight")
	story.call("set_var", "gray_sent", 5)
	# (The pump's own first scene is behind her: it took the night, and nopony ran.)
	story.call("set_flag", (load("res://world/pump.gd") as Script).get_script_constant_map()["PRIMED"])
	story.call("set_var", "pump_sent", 5)
	var pen: Node = null
	for s: Node3D in ranch.call("_plot_slots"):
		if s.call("get_built") != null:
			pen = s.call("get_built")
			break
	if pen == null:
		var slot: Node3D = (ranch.call("_plot_slots") as Array)[0]
		print("RWP building a pen: ", slot.get_method_list().filter(func(m: Dictionary) -> bool: return String(m.name).contains("build")).map(func(m: Dictionary) -> String: return m.name))
		(ranch.get("_economy") as Object).call("grant", 5000)
		ranch.call("build_pen_here") if ranch.has_method("build_pen_here") else null
	_ok(pen != null, "a pen")
	if pen == null:
		print("RWP_DONE bad=%d" % bad)
		quit()
		return
	var inst: PonyInstance = PonyInstance.create(&"lyra")
	(ranch.get("_game_state") as Object).call("add_pony", inst)
	pen.call("add_pony", inst)
	for i in 5:
		await physics_frame
	ranch.get("_world").call("set_elapsed", 9.0 * 1200.0 + 930.0)
	await physics_frame
	r = ranch.call("runaway")
	var bits := int(ranch.call("_current_bits"))
	r.call("tick", 3, 9)
	await physics_frame
	_ok(int(r.get("state")) != 0, "she is out, %d places" % (r.get("_places") as Array).size())
	print("RWP places %s" % [r.get("_places")])
	_ok(not (pen.call("body_for", inst.uid) as Node3D).visible, "not in her pen")
	for i in 10:
		await physics_frame
	var t := 0.0
	var was := 0
	while t < 90.0:
		await physics_frame
		if int(r.get("state")) in [0, 3]:
			break
		t += 1.0 / 60.0
		var her: Node3D = r.get("her")
		if int(r.get("stage")) != was:
			was = int(r.get("stage"))
			print("RWP  %3.0f s: off to %d" % [t, was])
		var d := _flat(her.global_position)
		if Cinematic.is_playing() and not _film:
			_ok(false, "a film over the chase, at %.0f s" % t)
			for n: Node in ranch.get_children():
				if n.get("state") is int and int(n.get("state")) != 0 or n.get("busy") == true or n.get("_busy") == true:
					print("RWP   %s state %s busy %s" % [n.name, n.get("state"), n.get("busy")])
		_film = Cinematic.is_playing()
		if int(t) / 5 != int(t - 1.0 / 60.0) / 5:
			print("RWP  %3.0f s: %.1f m, state %s, room %.1f, nothing on %s, at a game %s, passing %s, film %s, you %s" % [t, d, r.get("state"), ranch.get("_room"), ranch.call("_nothing_on"),
				ranch.call("at_a_game"), (ranch.get("_passing") as Object).get("now") if ranch.get("_passing") != null else "", Cinematic.is_playing(), player.global_position])
		Input.action_release(&"sneak")
		var into := fposmod(float(r.get("_t")), 5.9)
		if how == "creep" and int(r.get("state")) == 1:
			if d < 9.0:
				Input.action_press(&"sneak")
			if d < 17.0 and into > 4.1:
				_stop()
				continue
		if d < 2.1:
			_stop()
			if str(r.call("offer", player.global_position)) == "got you":
				r.call("use")
			continue
		# The ground between is not what is tested here: far off, she is carried.
		if d > 20.0 and int(r.get("state")) != 2:
			var to := her.global_position + (player.global_position - her.global_position).normalized() * 18.0
			ranch.call("_place_player", (ranch.call("_ground_point", to) as Vector3) + Vector3(0, 0.1, 0), 0.0)
			t += d / 7.0
			continue
		_walk(her.global_position)
	_stop()
	Input.action_release(&"sneak")
	_ok(int(r.get("state")) == 3, "she sits, after %.0f s, at place %d" % [t, r.get("stage")])
	if int(r.get("state")) == 3:
		var her: Node3D = r.get("her")
		ranch.call("_place_player", (ranch.call("_ground_point", her.global_position + Vector3(1.6, 0, 0)) as Vector3) + Vector3(0, 0.1, 0), 0.0)
		for i in 20:
			await physics_frame
		_ok(str(r.call("offer", player.global_position)) == "send her up", "send her up")
		if end == "send":
			r.call("use")
		else:
			ranch.call("_place_player", (ranch.call("_ground_point", her.global_position + Vector3(14.0, 0, 0)) as Vector3) + Vector3(0, 0.1, 0), 0.0)
		for i in 400:
			await physics_frame
	_ok(int(r.get("state")) == 0, "over")
	_ok(not bool(pen.call("has_pony", inst.uid)), "not yours any more")
	print("RWP bits %+d, sent %s, free %s" % [int(ranch.call("_current_bits")) - bits, story.call("get_var", "gray_sent", 0), story.call("get_var", "ran_free", [])])
	print("RWP_DONE bad=%d" % bad)
	quit()


var _film := false


func _flat(to: Vector3) -> float:
	return Vector2(to.x - player.global_position.x, to.z - player.global_position.z).length()


func _walk(to: Vector3) -> void:
	var d := ((to - player.global_position) * Vector3(1, 0, 1)).normalized()
	var cam := root.get_viewport().get_camera_3d()
	var f := (-cam.global_basis.z * Vector3(1, 0, 1)).normalized()
	var x := f.cross(Vector3.UP)
	_axis(&"move_right", &"move_left", d.dot(x))
	_axis(&"move_forward", &"move_back", d.dot(f))


func _stop() -> void:
	_axis(&"move_right", &"move_left", 0.0)
	_axis(&"move_forward", &"move_back", 0.0)


func _axis(pos: StringName, neg: StringName, k: float) -> void:
	for e: Array in [[pos, k], [neg, -k]]:
		if e[1] > 0.02:
			Input.action_press(e[0], e[1])
		else:
			Input.action_release(e[0])
