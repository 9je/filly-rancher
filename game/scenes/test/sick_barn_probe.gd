extends SceneTree
## THE SICK BARN (world/sick_barn.gd), all four mornings with the real keys.
##   -- [--from=0..3] [--sloppy] (move when the ears are back, let go too soon, get up)   SBP_DONE
var ranch: Node
var player: CharacterBody3D
var s: Node3D
var bad := 0
var sloppy := false


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	bad += int(not good)
	print("SBP %s %s" % ["ok  " if good else "BAD ", what])


func _run() -> void:
	var first := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			first = int(a.substr(7))
		elif a == "--sloppy":
			sloppy = true
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	player = ranch.get("player")
	var story: Object = ranch.call("get_story")
	for f in ["has_scoop", "met_fennel", "depot_explained", "first_bloomed_delivery", "wood_found"]:
		story.call("set_flag", f)
	story.call("set_var", "sick_n", first)
	var pen: Node = null
	for p: Node3D in ranch.call("_plot_slots"):
		if p.call("get_built") != null:
			pen = p.call("get_built")
			break
	var inst: PonyInstance = PonyInstance.create(&"fluttershy")
	(ranch.get("_game_state") as Object).call("add_pony", inst)
	pen.call("add_pony", inst)
	s = ranch.call("sick_barn")
	# (Nopony owes anything here, or the Collector takes her in the night.)
	((ranch.get("_game_state") as Object).get("ledger") as Object).call("shut", 40)
	for k in range(first, 4):
		if k == first:
			ranch.get("_world").call("set_elapsed", (4.0 + k) * 1200.0 + 60.0)
			await _wait(1.0)
			_ok(s.get("her") == null, "not the day she moved in")
		ranch.get("_world").call("set_elapsed", (5.0 + k) * 1200.0 + 60.0)
		ranch.call("_place_player", s.call("_b", Vector3(1.8, 0.95, 7.6)) + Vector3(0, 0.1, 0), 0.0)
		await _till(func() -> bool: return s.get("her") != null, 5.0)
		_ok(s.get("her") != null and not (pen.call("body_for", inst.uid) as Node3D).visible, "patient %d: she is in the barn" % k)
		if s.get("her") == null:
			print("SBP why: day %s phase %s vars %s %s open %s penned %s set %s player %s" % [s.get("_day"), s.get("_phase"), story.call("get_var", "sick_n", -9), story.call("get_var", "sick_day", -9), story.call("has_flag", "sick_open"), s.call("_penned"), s.get("_set"), player.global_position])
			break
		if k == first:
			_ok(String((ranch.call("current_objective") as Dictionary).get("words", "")) == "Fluttershy is in the barn", "the card: %s" % (ranch.call("current_objective") as Dictionary).get("words"))
		await _go(s.call("_b", Vector3(1.4, 0.91, 5.6)), 0.5, 12.0)
		await _till(func() -> bool: return int(s.get("state")) == 1 and bool(story.call("has_flag", "sick_met")), 16.0)
		await _go((s.get("pet") as Node3D).global_position, 1.6, 12.0)
		_ok(String(s.call("offer", player.global_position)) != "", "offer: %s (state %s, you %s, pet %s, film %s)" % [s.call("offer", player.global_position), s.get("state"), player.global_position, (s.get("pet") as Node3D).global_position if s.get("pet") != null else null, Cinematic.is_playing()])
		_key(&"interact")
		await _wait(0.3)
		var t0 := Time.get_ticks_msec()
		var sim := [0.0]
		match k:
			0:
				await _circle(sim)
			1:
				await _jump(sim)
			2:
				await _cough(sim)
			3:
				await _sit(sim)
		print("SBP patient %d took %.0f s, slips %d" % [k, sim[0], s.get("slips")])
		await _till(func() -> bool: return int(story.call("get_var", "sick_n", 0)) == k + 1, 14.0)
		_ok(int(story.call("get_var", "sick_n", 0)) == k + 1, "seen to")
	_ok(bool(story.call("has_flag", "sick_done")) and is_equal_approx(float((load("res://actors/pony/pony.gd") as Script).get("kindness")), 0.85), "kind hooves")
	_ok((s.get("_kin") as Array).size() == 3, "three in the beds")
	print("SBP_DONE bad=%d" % bad)
	quit()


func _circle(sim: Array) -> void:
	var c: Vector3 = (s.get("pet") as Node3D).global_position
	while int(s.get("state")) == 2 and sim[0] < 40.0:
		var v := (player.global_position - c) * Vector3(1, 0, 1)
		var tangent := v.normalized().cross(Vector3.UP)
		var go := tangent + v.normalized() * (1.5 - v.length()) * 1.2
		_steer(go.normalized() if sloppy or not bool(s.get("ears_back")) else Vector3.ZERO)
		await physics_frame
		sim[0] += 1.0 / 60.0
		if int(sim[0] * 60.0) % 300 == 0:
			print("SBP round %.1f turned %.1f r %.2f at %s" % [sim[0], s.get("did"), v.length(), player.global_position])
			for i in player.get_slide_collision_count():
				var hit := player.get_slide_collision(i)
				print("SBP against %s at %s n %s" % [(hit.get_collider() as Node).get_path(), s.call("_in", hit.get_position()), hit.get_normal()])
	_steer(Vector3.ZERO)


func _jump(sim: Array) -> void:
	var fluffed := false
	while int(s.get("state")) == 3 and sim[0] < 40.0:
		if not bool(s.get("_aloft")) and player.is_on_floor():
			Input.action_press(&"jump")
			await physics_frame
			await physics_frame
			Input.action_release(&"jump")
			sim[0] += 2.0 / 60.0
		elif not bool(s.get("_aloft")) and (absf(player.velocity.y) < 1.4 or sloppy and not fluffed and player.velocity.y > 2.6):
			fluffed = true
			_key(&"interact")
			await _wait(0.1)
		await physics_frame
		sim[0] += 1.0 / 60.0


func _cough(sim: Array) -> void:
	var fluffed := false
	while int(s.get("state")) == 4 and sim[0] < 40.0:
		if bool(s.get("beak_open")) or sloppy and not fluffed and float(s.get("_t")) > 0.4:
			fluffed = true
			_key(&"interact")
			await _wait(0.2)
			sim[0] += 0.2
		await physics_frame
		sim[0] += 1.0 / 60.0


func _sit(sim: Array) -> void:
	var up := false
	while int(s.get("state")) == 5 and sim[0] < 40.0:
		if sloppy and not up and float(s.get("did")) > 4.0:
			up = true
			_steer(Vector3.RIGHT)
			await _wait(0.4)
			_steer(Vector3.ZERO)
			await _go(s.call("_b", Vector3(1.0, 0.91, 1.8)), 0.4, 4.0)
		await physics_frame
		sim[0] += 1.0 / 60.0


func _key(a: StringName) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = true
	Input.parse_input_event(e)
	var u := InputEventAction.new()
	u.action = a
	u.pressed = false
	(func() -> void: Input.parse_input_event(u)).call_deferred()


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


func _go(to: Vector3, near: float, secs: float) -> void:
	var t := 0.0
	while t < secs and Vector2(to.x - player.global_position.x, to.z - player.global_position.z).length() > near and not (Cinematic.is_playing() and "--films" in OS.get_cmdline_user_args()):
		if Cinematic.is_playing() and not "--films" in OS.get_cmdline_user_args():
			Cinematic.shared(self).skip()
		_steer(((to - player.global_position) * Vector3(1, 0, 1)).normalized())
		await physics_frame
		t += 1.0 / 60.0
	_steer(Vector3.ZERO)
	if t >= secs:
		print("SBP stuck at %s on the way to %s" % [player.global_position, to])


func _steer(d: Vector3) -> void:
	var cam := root.get_viewport().get_camera_3d()
	var f := (-cam.global_basis.z * Vector3(1, 0, 1)).normalized()
	for e: Array in [[&"move_right", d.dot(f.cross(Vector3.UP))], [&"move_left", -d.dot(f.cross(Vector3.UP))], [&"move_forward", d.dot(f)], [&"move_back", -d.dot(f)]]:
		if e[1] > 0.02:
			Input.action_press(e[0], e[1])
		else:
			Input.action_release(e[0])
