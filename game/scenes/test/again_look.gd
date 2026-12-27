extends SceneTree
## THE CHECKER'S FAULTS, LOOKED AT AGAIN (docs/playtest-2026-12-24.md): the same spots, by the game's own lens and real keys.
##   -- --frames=<abs dir> --part=stairs|statues|arch|edge|trixie|train|mail|dusk|beachend [--every=0.4]      f_0000.jpg on, LOOK <n> <what> a line each   AGAIN_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
var out := ""
var parts: PackedStringArray = []
var every := 0.4
var n := 0
var ranch: Node3D
var player: CharacterBody3D
var rig: Node3D
var cam: Camera3D
var _next := 0.0
var _t := 0.0
var _what := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			out = a.substr(9)
		elif a.begins_with("--part="):
			parts = a.substr(7).split(",")
		elif a.begins_with("--every="):
			every = float(a.substr(8))
	_run.call_deferred()


func _save() -> void:
	var c := root.get_camera_3d()
	print("LOOK %d %s her=%s lens=%s off=%.2f" % [n, _what, player.global_position.snapped(Vector3.ONE * 0.1), c.global_position.snapped(Vector3.ONE * 0.1),
		c.global_position.distance_to(player.global_position + Vector3(0, 1.2, 0))])
	if out != "" and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("f_%04d.jpg" % n), 0.9)
	n += 1


func _snap(called: String, eye: Vector3, to: Vector3, fov := 50.0) -> void:
	cam.fov = fov
	cam.global_position = eye
	cam.look_at(to)
	cam.current = true
	for i in 6:
		await process_frame
	_what = called
	await _save()


func _g(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, float(ranch.get("rnl_world").call("height_at", x, z)) + up, z)


func _press(a: StringName, on: bool) -> void:
	if on:
		Input.action_press(a)
	else:
		Input.action_release(a)


## By the keys to `to`, the lens turned after her with a hand: late, too far, and back.
func _go(to: Vector3, secs := 8.0, near := 0.4, turn := 3.0) -> bool:
	var t := 0.0
	var ok := false
	while t < secs:
		var d := (to - player.global_position) * Vector3(1, 0, 1)
		if d.length() < near:
			ok = true
			break
		var want := atan2(-d.x, -d.z) + 0.22 * sin(_t * 1.7)
		rig.global_rotation.y += clampf(wrapf(want - rig.global_rotation.y, -PI, PI), -turn / 60.0, turn / 60.0)
		var f := -rig.global_basis.z * Vector3(1, 0, 1)
		f = f.normalized()
		var r := f.cross(Vector3.UP)
		d = d.normalized()
		_press(&"move_forward", d.dot(f) > 0.38)
		_press(&"move_back", d.dot(f) < -0.38)
		_press(&"move_right", d.dot(r) > 0.38)
		_press(&"move_left", d.dot(r) < -0.38)
		await _tick()
		t += 1.0 / 60.0
	for a: StringName in [&"move_forward", &"move_back", &"move_right", &"move_left"]:
		_press(a, false)
	if not ok:
		print("GO_SHORT %s of %s at %s" % [_what, to.snapped(Vector3.ONE * 0.1), player.global_position.snapped(Vector3.ONE * 0.1)])
	return ok


func _tick() -> void:
	await physics_frame
	await process_frame
	_t += 1.0 / 60.0
	if _t >= _next:
		_next = _t + every
		await _save()


func _hold(secs: float) -> void:
	var till := _t + secs
	while _t < till:
		await _tick()


func _her_lens() -> void:
	(rig.call("get_camera") as Camera3D if rig.has_method("get_camera") else rig.find_children("*", "Camera3D", true, false)[0] as Camera3D).current = true


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self) as Node3D
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	paused = false
	player = ranch.get("player")
	rig = ranch.get("_rig")
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 4000.0
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	ranch.add_child(cam)
	(ranch.get("_world") as Object).call("pin", 1, 0)
	var story: Object = ranch.call("get_story")
	for f in ["stray_met", "stray_told", "stray_down", "rec_met", "rec_done", "cine_fluttershy", "cine_octavia", "cine_trixie", "cine_pinkiepie", "mail_met"]:
		story.call("set_flag", f)
	for i in 60:
		await process_frame
	Cinematic.shared(self).skip()
	if parts[0] == "stairs" and "nopush" not in OS.get_cmdline_user_args():
		parts.append_array(["dusk", "train", "mail", "trixie"])
	for p in parts:
		_what = p
		await call("_" + p)
	print("AGAIN_DONE %d" % n)
	quit()


# --- 6. the factory's stairs -----------------------------------------------------------------

func _stairs() -> void:
	var w: Node3D = ranch.call("rainbow_factory")
	w.call("enter", Vector3(5.4, 0.1, 82.6), PI)
	_her_lens()
	await _hold(1.0)
	var at := func(x: float, y: float, z: float) -> Vector3: return w.call("at", x, y, z)
	for pass_ in 2:
		var turn := 2.6 if pass_ == 0 else 6.0
		_what = "up%d" % pass_
		for p: Vector3 in [Vector3(5.2, 0, 85.4), Vector3(6.6, 0, 85.4), Vector3(12.9, 0, 85.4), Vector3(12.9, 0, 87.8), Vector3(5.3, 0, 87.8), Vector3(5.3, 0, 84.6), Vector3(5.3, 0, 79.0)]:
			await _go(at.callv([p.x, p.y, p.z]), 7.0, 0.4, turn)
		print("STAIRS top y=%.2f" % (player.global_position - at.call(0, 0, 0)).y)
		_what = "down%d" % pass_
		for p: Vector3 in [Vector3(5.3, 0, 84.6), Vector3(5.3, 0, 87.6), Vector3(12.9, 0, 87.8), Vector3(12.9, 0, 85.4), Vector3(6.0, 0, 85.4), Vector3(5.2, 0, 83.0)]:
			await _go(at.callv([p.x, p.y, p.z]), 7.0, 0.4, turn)
		print("STAIRS foot y=%.2f" % (player.global_position - at.call(0, 0, 0)).y)
	if "nopush" in OS.get_cmdline_user_args():
		w.call("leave")
		return
	# Can she be pushed off? At every meter of both flights and the landings, run and jump at the open side.
	var fell := 0
	var tries := 0
	for spot: Array in [[7.0, 85.35, 1.0], [8.5, 85.35, 1.0], [10.0, 85.35, 1.0], [11.5, 85.35, 1.0], [11.5, 87.85, -1.0], [10.0, 87.85, -1.0], [8.5, 87.85, -1.0], [7.0, 87.85, -1.0], [5.3, 85.4, 0.0]]:
		for hop: bool in [false, true]:
			var up: float = (spot[0] - 6.1) / 6.0 * 4.1 if spot[1] < 86.0 else 8.2 - (spot[0] - 6.1) / 6.0 * 4.1
			if spot[2] == 0.0:
				up = 8.2
			ranch.call("_place_player", at.call(spot[0], up + 0.4, spot[1]), 0.0)
			rig.global_rotation.y = 0.0
			for i in 20:
				await _tick()
			var y0 := player.global_position.y
			var to: Vector3 = at.call(spot[0] + (6.0 if spot[2] == 0.0 else 0.0), 0, spot[1] + float(spot[2]) * 5.0)
			_what = "push %.1f %.1f" % [spot[0], spot[1]]
			var till := _t + 1.6
			while _t < till:
				var d := (to - player.global_position) * Vector3(1, 0, 1)
				_press(&"move_back", d.z > 0.3)
				_press(&"move_forward", d.z < -0.3)
				_press(&"move_right", d.x > 0.3)
				_press(&"move_left", d.x < -0.3)
				_press(&"jump", hop and fmod(_t, 0.5) < 0.1)
				await _tick()
			for a: StringName in [&"move_forward", &"move_back", &"move_right", &"move_left", &"jump"]:
				_press(a, false)
			for i in 40:
				await _tick()
			tries += 1
			var l: Vector3 = player.global_position - at.call(0, 0, 0)
			var off: bool = absf(player.global_position.y - y0) > 1.2 or (l.z > 86.6) != (spot[1] > 86.6)
			if off:
				fell += 1
			print("PUSH %s hop=%s y %.2f -> %.2f at %.1f,%.1f %s" % [spot, hop, y0 - (at.call(0, 0, 0) as Vector3).y, l.y, l.x, l.z, "FELL" if off else "held"])
	print("PUSHED fell=%d of %d" % [fell, tries])
	w.call("leave")


# --- 7. the statues ----------------------------------------------------------------------------

func _statues() -> void:
	var layer: Object = null
	for m in ranch.find_children("*", "Node3D", true, false):
		if m.get_script() != null and String((m.get_script() as Script).resource_path).ends_with("decor_layer.gd"):
			layer = m
	player.visible = false
	for id: StringName in [&"rainbowdash", &"fluttershy"]:
		var s: Node3D = null
		for d: Dictionary in Decor.CATALOGUE + Decor.PRIZES + Decor.GIFTS:
			if d.get("statue", &"") == id or String(d.get("statue", "")) == String(id):
				s = layer.call("_statue", id) as Node3D
				ranch.add_child(s)
				var at: Vector3 = RnlLayout.home(d.at)
				s.global_position = _g(at.x, at.z)
				s.rotation.y = deg_to_rad(float(d.get("yaw", 0.0)))
		if s == null:
			print("STATUE_MISSING %s" % id)
			continue
		for i in 12:
			await process_frame
		var p := s.global_position
		var f := -s.global_basis.z
		var r := f.cross(Vector3.UP)
		var up := Vector3.UP
		if id == &"rainbowdash":
			for ph in 2:
				(ranch.get("_world") as Object).call("pin", 1, [0, 1][ph])
				for i in 90:
					await process_frame
				for k: Array in [[7.0, 0.0, 2.6], [4.6, 0.6, 2.2], [3.0, 0.3, 2.0], [1.0, 3.6, 2.2], [1.0, -3.6, 2.2], [-3.6, 1.0, 2.2]]:
					await _snap("%s ph%d %s" % [id, ph, k], p + f * float(k[0]) + r * float(k[1]) + up * float(k[2]), p + up * 1.75)
				await _snap("%s ph%d face" % [id, ph], p + f * 2.2 + r * 0.5 + up * 2.3, p + up * 2.25, 34.0)
			(ranch.get("_world") as Object).call("pin", 1, 0)
			for i in 60:
				await process_frame
		else:
			await _snap("%s whole" % id, p + f * 4.4 + r * 1.2 + up * 2.0, p + up * 1.5)
			await _snap("%s face" % id, p + f * 2.4 + r * 0.6 + up * 2.0, p + up * 1.75, 34.0)
	player.visible = true


## The same stone with the sun low, walking up to it.
func _dusk() -> void:
	(ranch.get("_world") as Object).set("_pinned", false)
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 * 2 + 700.0)
	var layer: Object = null
	for m in ranch.find_children("*", "", true, false):
		if m.get_script() != null and String((m.get_script() as Script).resource_path).ends_with("decor_layer.gd"):
			layer = m
	var s := layer.call("_statue", &"rainbowdash") as Node3D
	ranch.add_child(s)
	var p := _g(-68.0, 6.0)
	s.global_position = p
	for i in 150:
		await process_frame
	player.visible = false
	for k: Array in [[7.0, 0.0, 2.6], [4.6, 0.6, 2.2], [3.0, 0.3, 2.0], [1.0, 3.6, 2.2], [1.0, -3.6, 2.2]]:
		await _snap("dusk %s" % str(k), p + Vector3(k[1], k[2], -float(k[0])), p + Vector3(0, 1.75, 0))
	player.visible = true
	s.queue_free()
	(ranch.get("_world") as Object).call("pin", 1, 0)


# --- 1. behind the beach's arch, 2. the valley's edge ---------------------------------------------

func _arch() -> void:
	await _snap("arch front", Vector3(116, 4.0, -9.5), Vector3(130, 3.0, -9.5), 60.0)
	await _snap("north flank", Vector3(122, 3.4, -24), Vector3(133, 2.6, -15), 60.0)
	await _snap("south flank", Vector3(122, 3.4, 5), Vector3(133, 2.6, -4), 60.0)
	await _snap("north by the hill", Vector3(130.5, 3.0, -25), Vector3(132.4, 2.6, -15), 65.0)
	await _snap("south by the hill", Vector3(130.5, 3.0, 6), Vector3(132.4, 2.6, -4), 65.0)
	_her_lens()
	for side: float in [-1.0, 1.0]:
		_what = "round %s" % side
		ranch.call("_place_player", _g(126.0, -9.4 + side * 11.0, 0.2), 0.0)
		rig.global_rotation.y = -PI * 0.5
		await _hold(0.5)
		for p: Vector2 in [Vector2(131.5, 9.5), Vector2(134.5, 9.0), Vector2(133.5, 5.0), Vector2(137.0, 12.0), Vector2(131.0, 8.0)]:
			await _go(_g(p.x, -9.4 + side * p.y), 3.0, 0.5)
		print("ROUND %s ends at %s" % [side, player.global_position])


func _edge() -> void:
	player.visible = false
	for k: Array in [["crowns west", -116, -29, -126, -31.5], ["crowns east", 116, 87, 126, 94.5], ["bluff", 86.5, 0, 97, 0], ["bluff north", 80, -16, 94, -2], ["bluff south", 88, 24, 93, 4]]:
		await _snap(k[0], _g(k[1], k[2], 2.3), _g(k[3], k[4], 1.0) if k[0] != "bluff" else Vector3(97, 2.4, 0), 68.0)
	# All the way round, looking out.
	for i in 32:
		var a := TAU * i / 32.0
		var x := clampf(cos(a) * 170.0, -112.0, 122.0)
		var z := clampf(sin(a) * 170.0, -116.0, 96.0)
		var o := Vector3(cos(a), 0, sin(a))
		var e := _g(x, z, 2.4)
		await _snap("edge %d %d" % [x, z], e, e + o * 10.0 + Vector3(0, 0.6, 0), 72.0)
	player.visible = true


# --- 9. Trixie at dusk, from every side ------------------------------------------------------------

func _trixie() -> void:
	var story: Object = ranch.call("get_story")
	story.call("set_var", "cal_vanishing_cabinet", 0)
	for kv: Array in [["cab_items", 3], ["cab_day", 2]]:
		story.call("set_var", kv[0], kv[1])
	story.call("set_flag", "cab_intro")
	story.call("set_flag", "cab_broken")
	var cab: Node3D = ranch.call("vanishing_cabinet")
	var world: Object = ranch.get("_world")
	world.set("_pinned", false)
	world.call("set_elapsed", 1200.0 * 3 + 690.0)
	var st: Vector3 = cab.call("stage_at")
	ranch.call("_place_player", _g(st.x + 9.0, st.z + 3.0, 0.3), PI * 0.5)
	rig.global_rotation.y = PI * 0.5
	_her_lens()
	for i in 1200:
		await process_frame
		Cinematic.shared(self).skip()
		if int(cab.get("state")) == 6 and (cab.get("crowd") as Array).size() >= 5:
			break
	print("TRIXIE state %s crowd %d" % [cab.get("state"), (cab.get("crowd") as Array).size()])
	var h: Node3D = cab.get("her")
	if h == null:
		print("TRIXIE nopony")
		return
	for k: Array in [[0.6, 12.0], [0.0, 9.0], [2.5, 11.0], [9.0, 2.0], [5.5, -1.0], [4.0, -4.0], [0.0, -5.5], [-5.0, -3.0], [-6.0, 1.0], [-12.0, 3.0], [16.0, 0.0], [26.0, -4.0], [-1.0, 11.0]]:
		var spot := _g(st.x + float(k[0]), st.z + float(k[1]), 0.2)
		var d := st - spot
		ranch.call("_place_player", spot, atan2(-d.x, -d.z))
		rig.global_rotation.y = atan2(-d.x, -d.z)
		_what = "trixie %s" % str(k)
		cab.set("_show_t", 0.0)
		await _hold(1.7)
	# And by her head: a lens right at the boards, from both sides.
	for k: Array in [[3.2, 0.2, 0.9], [2.6, -1.6, 1.4], [-3.4, 0.4, 0.8], [0.2, -3.0, 1.5]]:
		cab.set("_show_t", 0.0)
		await _snap("trixie boards %s" % str(k), st + Vector3(k[0], k[2], k[1]), h.global_position + Vector3(0, 0.8, 0), 60.0)
	_her_lens()


# --- 5. who sits by you in the train -----------------------------------------------------------------

func _train() -> void:
	var a: Node3D = ranch.call("appleloosa")
	a.call("show_for_probe")
	for i in 30:
		await process_frame
	var s: Object = a.get("story")
	var train: Node3D = a.get("train")
	train.rotation.y = PI
	train.global_position = (a.get("LINE_O") as Vector3)
	a.set("_seat_side", 1.0)
	for who: StringName in [&"scootaloo", &"braeburn"]:
		var g := StageActor.spawn(s as Node3D, who, player.global_position)
		a.set("guest", g)
		if (s as Object).has_method("take_seat"):
			s.call("take_seat", g)
		else:
			g.clip(&"sit", 0.0)
		for i in 40:
			a.call("_sit")
			await process_frame
		var at := func(p: Vector3) -> Vector3: return train.to_global(p)
		var n0: int = n
		for v: Array in [[Vector3(-1.75, 2.9, -0.6), Vector3(4.0, 2.4, 6.0), 68.0], [Vector3(-0.9, 2.5, -0.5), Vector3(0.74, 2.1, 0.42), 50.0], [Vector3(0.6, 2.4, -1.0), Vector3(0.74, 2.0, 0.42), 55.0], [Vector3(2.0, 2.6, -0.6), Vector3(0.74, 2.0, 0.42), 55.0]]:
			cam.fov = v[2]
			cam.global_position = at.call(v[0])
			cam.look_at(at.call(v[1]))
			cam.current = true
			for i in 5:
				a.call("_sit")
				await process_frame
			_what = "train %s %d" % [who, n - n0]
			await _save()
		a.set("guest", null)
		g.queue_free()
	a.call("be_inside", false)
	_her_lens()


# --- 4. the mail flight: her start, and once round -----------------------------------------------------

func _mail() -> void:
	var story: Object = ranch.call("get_story")
	story.call("set_var", "cal_mail_round", 0)
	for kv: Array in [["stray_got", 7], ["stray_day", 1], ["rec_pages", 15], ["rec_hens", 7]]:
		story.call("set_var", kv[0], kv[1])
	var world: Object = ranch.get("_world")
	world.set("_pinned", false)
	world.call("set_elapsed", 1200.0 * 4 + 330.0)
	world.call("pin", 1, 0)
	var it: Object = ranch.call("mail_round")
	ranch.call("_place_player", _g(-48.0, -21.0, 0.3), 0.0)
	rig.global_rotation.y = 0.0
	_her_lens()
	for i in 900:
		await _tick()
		Cinematic.shared(self).skip()
		if String(it.call("offer", player.global_position)) != "":
			break
	print("MAIL offer '%s'" % it.call("offer", player.global_position))
	it.call("use")
	_what = "mail"
	await _hold(26.0)
	print("MAIL flying %s" % it.get("flying"))


# --- 1b. in through the hill by the keys, and round the arch at the beach's end ----------------------------

func _beachend() -> void:
	var beach: Node3D = ranch.call("tide_beach")
	var tale: Object = beach.get("story")
	for f: String in ["beach_open", "beach_met"]:
		tale.call("set_flag", f)
	tale.call("set_v", "beach_step", 1)
	beach.call("_build")
	for i in 30:
		await process_frame
	_her_lens()
	var m: Vector3 = beach.get("MOUTH")
	var away: Vector3 = beach.get("AWAY")
	ranch.call("_place_player", m + Vector3(-3.4, 0.5, 0.0), -PI * 0.5)
	rig.global_rotation.y = -PI * 0.5
	for t: Vector2 in beach.get("TUNNEL"):
		_what = "through %s" % str(t)
		var by: Vector3 = away if bool(beach.get("inside")) else Vector3.ZERO
		await _go(m + by + Vector3(t.y, 0, -t.x), 6.0, 0.7)
	print("BEACHEND inside %s at %s" % [beach.get("inside"), player.global_position])
	# And back out by the same way.
	var back: Array = (beach.get("TUNNEL") as Array).duplicate()
	back.reverse()
	back.append(Vector2(0, -4.0))
	for t: Vector2 in back:
		_what = "back %s" % str(t)
		var by: Vector3 = away if bool(beach.get("inside")) else Vector3.ZERO
		await _go(m + by + Vector3(t.y, 0, -t.x), 6.0, 0.7)
	print("BEACHEND out: inside %s at %s" % [beach.get("inside"), player.global_position])
	beach.call("step_in", true)
	# Both flanks of the arch out there: as far round it as the ground lets her.
	for side: float in [-1.0, 1.0]:
		_what = "beach round %s" % side
		ranch.call("_place_player", beach.call("at", side * 7.0, 5.0, 0.4), 0.0)
		await _hold(0.5)
		for p: Vector2 in [Vector2(6.0, 1.0), Vector2(6.5, -3.0), Vector2(9.0, -6.0), Vector2(4.0, -5.0)]:
			await _go(beach.call("at", side * p.x, p.y, 0.0), 3.0, 0.5)
		print("BEACHEND %s ends at %s" % [side, player.global_position])
