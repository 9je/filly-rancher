extends SceneTree
## THE CRUSADERS (world/crusaders.gd) on the real ranch with the real keys, by somepony whose hooves are late and not quite
## straight.
##   -- --job=pigs[,taffy..|all] [--frames=<abs dir> --every=1] [--clumsy (late, off to one side, stands about, presses wrongly)]
##      [--idle (joins and touches nothing)] [--sent=scootaloo,..] [--box=keep|take] [--after=S] [--beach] [--leave]
## CRUSADE .. lines, then CRUSADE_DONE; "BAD" is a failure.
const Boot := preload("res://scenes/test/ps_boot.gd")
const Jobs := preload("res://world/crusade_jobs.gd")
var ranch: Node
var player: CharacterBody3D
var s: Node3D
var story: Object
var rig: Node3D
var rng := RandomNumberGenerator.new()
var _shot := 0
var _shot_t := 0.0
var _held := {}
var _us := PackedInt32Array()
var _t := 0.0
var _seen: Array = []
var _press := 0.0
var _off := Vector3.ZERO
var _daze := 0.0


func _initialize() -> void:
	_run.call_deferred()


func arg(key: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a == "--" + key:
			return "1"
		if a.begins_with("--%s=" % key):
			return a.substr(key.length() + 3)
	return d


func frame() -> void:
	await process_frame
	var dt := root.get_process_delta_time()
	_t += dt
	if s != null and s.is_processing():
		_us.append(s.get("us"))
	var dir := arg("frames")
	if dir != "" and s != null and (s.get("state") != 0 or arg("left") != "" or arg("late") != ""):
		_shot_t += dt
		if _shot_t >= float(arg("every", "1.0")):
			_shot_t = 0.0
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % _shot), 0.85)
			_shot += 1


func wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await frame()
		t += root.get_process_delta_time()


func hold(a: StringName, on: bool) -> void:
	if bool(_held.get(a, false)) == on:
		return
	_held[a] = on
	if on:
		Input.action_press(a)
	else:
		Input.action_release(a)


func let_go() -> void:
	for a: StringName in _held.keys():
		hold(a, false)
	_seen.clear()


func tap(a: StringName) -> void:
	Input.action_press(a)
	for i in 3:
		await frame()
	Input.action_release(a)


func put(at: Vector3, look: Vector3) -> void:
	player.global_position = at + Vector3(0, 0.2, 0)
	player.velocity = Vector3.ZERO
	look_to(look, 1.0)


func look_to(p: Vector3, k: float) -> void:
	var d := (p - player.global_position) * Vector3(1, 0, 1)
	if d.length() < 0.8 or rig == null:
		return
	var err := angle_difference(rig.global_rotation.y, atan2(-d.x, -d.z))
	rig.call("add_look_delta", -err * k * SIGN, 0.0)


## (Found out at the start: which way the rig takes it.)
var SIGN := 1.0


## With the keys, by the camera, as it was a moment ago.
func go(to: Vector3, stop: float) -> void:
	_seen.append([_t, to])
	var late := 0.45 if arg("clumsy") != "" else 0.2
	while _seen.size() > 1 and _t - float(_seen[1][0]) >= late:
		_seen.pop_front()
	var q: Vector3 = _seen[0][1]
	var d := (q - player.global_position) * Vector3(1, 0, 1)
	if d.length() < stop:
		steer(Vector3.ZERO)
		return
	steer(d.normalized())


func steer(way: Vector3) -> void:
	if way == Vector3.ZERO:
		for a: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right"]:
			hold(a, false)
		return
	var bas: Basis = player.call("_movement_basis")
	var a := roundf(atan2(way.dot(bas.x), way.dot(-bas.z)) / (PI / 4.0)) * (PI / 4.0)
	hold(&"move_forward", cos(a) > 0.3)
	hold(&"move_back", cos(a) < -0.3)
	hold(&"move_right", sin(a) > 0.3)
	hold(&"move_left", sin(a) < -0.3)


func bad(text: String) -> void:
	print("BAD ", text)


func _run() -> void:
	rng.seed = int(arg("seed", "7"))
	seed(rng.seed)
	if arg("frames") != "":
		DirAccess.make_dir_recursive_absolute(arg("frames"))
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	paused = false
	ranch.set("_interactive", true)
	story = ranch.call("get_story")
	player = ranch.get("player")
	rig = (ranch.get("hunt") as Object).get("encounters").get("rig")
	for e: Dictionary in (load("res://systems/story_calendar.gd") as Script).get("ORDER"):
		for f: Variant in (e.begun as Array) + [e.done]:
			story.call("set_flag", f)
	for f: String in ["has_scoop", "first_sight", "sight_done", "permit_lake", "tour_done", "imp_seen", "beach_open", "met_fennel", "tumble_joined"]:
		story.call("set_flag", f)
	story.call("set_var", "pump_day", 5)
	for f: Node in ranch.call("get_region_fences"):
		var got: Variant = (ranch.get("_game_state") as Object).get("unlocks")
		var id := String((f.call("region") as Object).call("permit_id"))
		if not got.has(id):
			got.append(id)
	ranch.call("_apply_permits")
	var gone := arg("sent")
	if gone != "":
		var l: Array = story.call("get_var", ranch.DELIVERED_IDS_VAR, [])
		for id in gone.split(","):
			l.append(id)
		story.call("set_var", ranch.DELIVERED_IDS_VAR, l)
	# (No pony's own game in between: that is another's to test.)
	(ranch.get("hunt") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(ranch.get_node(^"Spawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	process_frame.connect(func() -> void:
		for n: Node in get_nodes_in_group(&"pony_body"):
			if n is Pony and (n as Pony).at_your_heels():
				(n as Pony).state = Pony.State.WANDER
				(n as Pony).visible = false)
	s = ranch.call("crusaders")
	var y0 := rig.global_rotation.y
	rig.call("add_look_delta", 0.3, 0.0)
	await process_frame
	SIGN = -1.0 if angle_difference(y0, rig.global_rotation.y) > 0.0 else 1.0
	var jobs: PackedStringArray = Jobs.ORDER if arg("job", "all") == "all" else arg("job").split(",")
	var day := int(arg("day", "13" if arg("box") != "" else "3"))
	for id in jobs:
		await one(id, day)
		day = day + 1 if day != 8 else 2
	print("CRUSADE_DONE")
	quit(0)


func one(id: String, day: int) -> void:
	let_go()
	story.call("set_var", "cmc_day", day)
	story.call("set_var", "cmc_job", id)
	if arg("box") != "":
		story.call("set_var", "cmc_done", Jobs.ORDER.slice(0, 6))
		story.call("set_var", "cmc_box", "")
	elif arg("took") != "" or arg("kept") != "":
		story.call("set_var", "cmc_box", "took" if arg("took") != "" else "kept")
	(ranch.get("_world") as Object).call("set_elapsed", day * 1200.0 + 200.0)
	var p: Array = Jobs.PLACES[id].spots[int(arg("spot", "0"))]
	var at: Vector3 = s.call("g", p[0].x, p[0].y)
	var b := Basis(Vector3.UP, p[1])
	var from: Vector3 = at + b * Vector3(5.5, 0, 9.5)
	from = s.call("g", from.x, from.z)
	if arg("beach") != "":
		var sea: Node3D = ranch.call("tide_beach")
		sea.call("step_in", true)
		sea.call("show_for_probe")
		await wait(2.0)
		at = s.call("g", (sea.get("o") as Vector3).x + 23.0, (sea.get("o") as Vector3).z + 17.0)
		from = s.call("g", at.x + 5.5, at.z + 12.0)
		if arg("scan") != "":
			for z in range(2, 34, 4):
				var row := ""
				for x in range(-40, 44, 4):
					var w: Vector3 = sea.call("at", float(x), float(z), 1.4)
					var q := PhysicsShapeQueryParameters3D.new()
					var c := CylinderShape3D.new()
					c.radius = 2.0
					c.height = 1.6
					q.shape = c
					q.transform = Transform3D(Basis(), w)
					q.collision_mask = 2
					row += " %5.2f%s" % [float(sea.call("h", float(x), float(z))), "#" if not player.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty() else " "]
				print("CRUSADE sand z %2d: %s" % [z, row])
		print("CRUSADE beach: on it %s, at %s" % [ranch.call("on_the_beach"), at])
	put(from, at)
	var t := 0.0
	var step := 0
	var worst := 0.0
	while (s.get("job") == null or not bool(s.get("job").laid) or String(s.get("job").id) != id) and t < 30.0:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await frame()
		t += root.get_process_delta_time()
		step += 1
		if step % 4 == 0:
			var c := Time.get_ticks_usec()
			s.call("tick", 1, day)
			var took := (Time.get_ticks_usec() - c) / 1000.0
			worst = maxf(worst, took)
			if took > 5.0:
				print("CRUSADE   a step of %.1f ms, crew %d" % [took, (s.get("crew") as Array).size()])
	var j: Node3D = s.get("job")
	if j == null or not bool(j.get("laid")):
		_solids(id, s)
		bad("%s is not there after %.0f s: state %s" % [id, t, s.get("state")])
		return
	for a: StageActor in s.get("crew"):
		print("CRUSADE   %s at %s" % [a.id, a.global_position])
	print("CRUSADE   left %s, with you %s" % [s.call("left"), [&"applebloom", &"sweetiebelle", &"scootaloo"].map(func(w: StringName) -> bool: return s.call("_with_you", w))])
	for n: Node in get_nodes_in_group(&"pony_body"):
		var q := n as Pony
		if q != null and q.get_data() != null and q.at_your_heels():
			print("CRUSADE   heels: %s %s state %s at %s vis %s hold %s" % [q.get_path(), q.get_data().id, q.state, q.global_position, q.visible, q.scene_hold])
	print("CRUSADE   menu '%s' talking %s live %s" % [ranch.call("blocking_menu"), (ranch.get("people") as Object).call("is_talking"), ((ranch.get("hunt") as Object).get("encounters") as Object).call("any_live")])
	at = j.global_position
	b = Basis(Vector3.UP, j.rotation.y)
	from = (j.call("door") as Vector3) + b * Vector3(1.5, 0, 5.0)
	from = s.call("g", from.x, from.z)
	print("CRUSADE   at %s" % at)
	_solids(id, s)
	print("CRUSADE %s stands after %.1f s, longest step %.1f ms, crew %d" % [id, t, worst, (s.get("crew") as Array).size()])
	put(from, at)
	var till := _t + 3.5
	while _t < till:
		look_to(at, 0.2)
		await frame()
	if arg("box") != "":
		await the_box()
	if (s.get("crew") as Array).is_empty():
		print("CRUSADE %s: nopony; offered '%s'" % [id, s.call("offer", player.global_position)])
		await wait(3.0)
		return
	t = 0.0
	while String(s.call("offer", player.global_position)) == "" and t < 12.0:
		go(j.call("door"), 0.4)
		look_to(at, 0.12)
		await frame()
		t += root.get_process_delta_time()
		if int(t * 60.0) % 60 == 0:
			var by := []
			for i in player.get_slide_collision_count():
				by.append("%s n %s" % [(player.get_slide_collision(i).get_collider() as Node).get_path(), player.get_slide_collision(i).get_normal()])
			print("CRUSADE walk %s v %s keys %s yaw %.2f phys %s %s carried %s by %s" % [player.global_position, player.velocity, _held, rig.global_rotation.y, player.is_physics_processing(), player.is_on_floor(), player.get("carried"), by])
	let_go()
	print("CRUSADE %s offered '%s'" % [id, s.call("offer", player.global_position)])
	print("CRUSADE you at %s, door %s, free %s playing %s can move %s" % [player.global_position, j.call("door"), s.call("_free"), Cinematic.is_playing(), player.can_process()])
	print("CRUSADE %s the E card: %s" % [id, ranch.call("current_interaction")])
	await tap(&"interact")
	await wait(0.2)
	if s.get("state") != 2:
		bad("%s does not begin (state %s)" % [id, s.get("state")])
		return
	if arg("leave") != "":
		put(s.call("g", at.x + 45.0, at.z), at)
		await wait(8.0)
		print("CRUSADE %s left: state %s" % [id, s.get("state")])
		if s.get("state") != 1:
			bad("%s does not wait for you" % id)
		return
	var began := _t
	_us.clear()
	while s.get("state") == 2 and _t - began < 90.0:
		if arg("idle") == "":
			play(j)
		if arg("trace") != "" and int(_t * 60.0) % 60 == 0:
			print("CRUSADE t %.0f got %s you %s aim %s word '%s' step %s off %s" % [_t - began, j.get("got"), player.global_position, j.call("aim"), j.call("word"), j.get("_step"), _off])
		await frame()
	let_go()
	print("CRUSADE %s played %.1f s, got %d, misses %d" % [id, _t - began, j.get("got"), j.get("misses")])
	if _t - began > 70.0:
		bad("%s does not end" % id)
	t = _t
	# (Hands off the view: the game has to show it. --eyes=away: she had looked the other way. --hand: she turns it herself.)
	var hud := ranch.get_node(^"HUD")
	if arg("eyes") == "away":
		look_to(player.global_position * 2.0 - (j.call("sight") as Vector3), 1.0)
		s.get_script().call("show_her", ranch, j.call("sight"), 6.0, s.get("_shot"))
	hud.call("toast", "Somepony is at the gate")
	var told := 0
	while s.get("state") == 3 and _t - t < 15.0:
		if arg("hand") != "" and _t - t > 0.6:
			rig.call("add_look_delta", 0.01, 0.0)
		await frame()
		if _t - t > 1.8 and told == 0:
			told = 1
			var cam := rig.call("get_camera") as Camera3D
			var see: Vector3 = (j.call("sight") as Vector3) + Vector3(0, 0.5, 0)
			var to := see - cam.global_position
			var off := absf(Vector2(-cam.global_basis.z.x, -cam.global_basis.z.z).angle_to(Vector2(to.x, to.z)))
			print("CRUSADE %s it is %.0f degrees off the middle, clear %s, framing %s" % [id, rad_to_deg(off), (s.get("_shot") as Object).call("sees", cam.global_position, see) if s.get("_shot") != null else "?", rig.call("is_framing")])
			if off > 0.6 and arg("hand") == "":
				bad("%s: it goes wrong where she does not look" % id)
			if bool(hud.call("tip_showing")) or String(hud.call("toast_text")).contains("gate") and float(hud.call("toast_seconds_left")) > 0.5:
				bad("%s: news over it" % id)
	print("CRUSADE %s went wrong for %.1f s; state %s, done %s" % [id, _t - t, s.get("state"), story.call("get_var", "cmc_done", [])])
	if player.get("carried") != Vector3.INF:
		bad("%s: still carried" % id)
	_us.sort()
	if not _us.is_empty():
		print("CRUSADE %s a frame: median %d us, 99th %d us, worst %d us" % [id, _us[_us.size() / 2], _us[_us.size() * 99 / 100], _us[-1]])
	till = _t + float(arg("after", "3"))
	while _t < till:
		look_to(j.call("sight"), 0.1)
		await frame()
	var from2 := player.global_position
	hold(&"move_back", true)
	await wait(1.2)
	let_go()
	if from2.distance_to(player.global_position) < 0.8:
		bad("%s: your legs are not your own again (%s)" % [id, player.global_position])


func play(j: Node3D) -> void:
	var dt := root.get_process_delta_time()
	var clumsy := arg("clumsy") != ""
	_press -= dt
	_daze -= dt
	if clumsy and _daze < -4.0:
		_daze = rng.randf_range(0.3, 1.6)
		_off = Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * 0.6
	var to: Vector3 = j.call("aim")
	# (What the card on the table was: a player remembers it, a clumsy one two times in three.)
	if String(j.get("id")) == "mind" and to == Vector3.INF and int(j.get("_step")) == 1:
		var show: Array = j.get("_show")
		var i: int = show[int(j.get("_at"))]
		if clumsy and int(_t / 2.0) % 3 == 0:
			i = (i + 1) % 4
		to = j.call("at", [-3.3, -1.1, 1.1, 3.3][i], 1.6)
	if clumsy and _daze > 0.0:
		steer(Vector3.ZERO)
	elif to != Vector3.INF:
		go(to + _off, 0.35)
	else:
		steer(Vector3.ZERO)
	look_to(j.call("here") if to == Vector3.INF or player.global_position.distance_to(to) < 5.0 else to, 0.04)
	var word := String(j.call("word"))
	if word != "" and _press <= 0.0:
		var ripe := true
		if String(j.get("id")) == "table":
			ripe = float(j.get("_k")) > (0.7 if not clumsy else rng.randf_range(0.3, 0.9))
		if ripe:
			_press = rng.randf_range(0.5, 1.4) if clumsy else 0.35
			if clumsy and rng.randf() < 0.3:
				return
			tap(&"interact")


func the_box() -> void:
	var j: Node3D = s.get("job")
	print("CRUSADE box: state %s" % s.get("state"))
	if s.get("state") != 5:
		bad("no box")
		return
	var at: Vector3 = j.call("at", 0.0, 1.6)
	var t := 0.0
	while s.get("state") == 5 and t < 45.0:
		go(j.call("at", 1.4, 4.4), 0.5)
		look_to(at, 0.1)
		if arg("box") == "keep" and t > 14.0 and String(s.call("offer", player.global_position)) != "":
			let_go()
			await tap(&"interact")
		await frame()
		t += root.get_process_delta_time()
	let_go()
	print("CRUSADE box after %.1f s: '%s', state %s" % [t, story.call("get_var", "cmc_box", ""), s.get("state")])
	if s.get("state") != 1:
		bad("the box does not end")


## What stands on its places that is not on the valley's map.
func _solids(id: String, s: Object) -> void:
	for sp: Array in Jobs.PLACES[id].spots:
		var q := PhysicsShapeQueryParameters3D.new()
		var c := CylinderShape3D.new()
		c.radius = 4.5
		c.height = 1.6
		q.shape = c
		q.transform = Transform3D(Basis(), s.call("g", sp[0].x, sp[0].y, 1.5))
		q.collision_mask = 2
		print("CRUSADE   spot %s: %s" % [sp[0], player.get_world_3d().direct_space_state.intersect_shape(q, 12).filter(func(h: Dictionary) -> bool: return not String((h.collider as Node).get_path()).contains("/Rnl/")).map(func(h: Dictionary) -> String: return "%s %s" % [(h.collider as Node).get_path(), (h.collider as Node3D).global_position])])
