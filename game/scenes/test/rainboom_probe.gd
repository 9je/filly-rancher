extends SceneTree
## THE SONIC RAINBOOM (world/rainboom_day.gd) on the real ranch with the real keys, by somepony whose hooves are late and
## not quite straight.
##   -- [--frames=<abs dir> --every=0.25] [--dash_gone] [--rarity_gone] [--sent=N (the Steward's route, so many gone)]
##      [--idle (never touches a key in the dive)] [--skip=S (holds Esc S seconds in)] [--drink]
## RAINBOOM .. lines, then RAINBOOM_DONE; "BAD" is a failure. With --framing it says where faces are in each shot.
const Boot := preload("res://scenes/test/ps_boot.gd")
const PlacedScript := preload("res://systems/placed.gd")
const LATE := 0.20
var ranch: Node
var player: CharacterBody3D
var s: Node3D
var p: Node3D
var story: Object
var _shot := 0
var _shot_t := 0.0
var _seen: Array = []
var _held := {}
var _us := PackedInt32Array()
var _jumped := -1
var _t := 0.0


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
	_t += root.get_process_delta_time()
	var dir := arg("frames")
	if dir != "":
		_shot_t += root.get_process_delta_time()
		if _shot_t >= float(arg("every", "0.25")):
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


## Four ways, as a thumb does it: what it saw a fifth of a second ago, and it lets go when it is near enough.
func toward(to: Vector2, near := 0.55) -> void:
	_seen.append([_t, to - (p.get("_off") as Vector2)])
	while _seen.size() > 1 and _t - float(_seen[1][0]) >= LATE:
		_seen.pop_front()
	var d: Vector2 = _seen[0][1]
	hold(&"move_right", d.x > near)
	hold(&"move_left", d.x < -near)
	hold(&"move_forward", d.y > near)
	hold(&"move_back", d.y < -near)


func let_go() -> void:
	for a: StringName in _held:
		hold(a, false)
	_seen.clear()


func tap(a: StringName) -> void:
	Input.action_press(a)
	for i in 2:
		await frame()
	Input.action_release(a)


## Where faces are in the picture, 0 to 1 across and down; "-" is behind the lens or off it.
func framing(what: String) -> void:
	var cam := root.get_viewport().get_camera_3d()
	if cam == null or arg("framing") == "":
		return
	var out := []
	var folk := {"dash": p.get("dash"), "faller": p.get("faller"), "shy": s.get("_shy")}
	for i in (p.get("bolts") as Array).size():
		folk["bolt%d" % i] = p.get("bolts")[i]
	for k: String in folk:
		var a: Variant = folk[k]
		if a is StageActor and is_instance_valid(a) and (a as StageActor).is_visible_in_tree():
			out.append("%s %s" % [k, _at(cam, (a as StageActor).face_point())])
	out.append("you %s" % _at(cam, player.global_position + Vector3(0, 0.8, 0)))
	print("FRAMING %-12s fov %.0f  %s" % [what, cam.fov, "  ".join(out)])


func _at(cam: Camera3D, w: Vector3) -> String:
	var l := cam.global_transform.affine_inverse() * w
	if l.z > -0.05:
		return "-"
	var h := tan(deg_to_rad(cam.fov) * 0.5)
	var x := 0.5 + l.x / -l.z / h / (16.0 / 9.0) * 0.5
	var y := 0.5 - l.y / -l.z / h * 0.5
	return "(%.2f %.2f, %.1f m)" % [x, y, -l.z] if x > 0.0 and x < 1.0 and y > 0.0 and y < 1.0 else "off(%.2f %.2f)" % [x, y]


## Nothing of the city stands in the way down, and nothing of the valley in the way up.
func clear_way() -> void:
	var city: Node3D = ranch.call("cloudsdale")
	var stand: Node = s.get("_stand")
	var worst := INF
	var by := ""
	for g: Node in (city.get("_root") as Node).find_children("*", "GeometryInstance3D", true, false):
		if g.name == "Below" or stand != null and stand.is_ancestor_of(g):
			continue
		var boxes: Array[AABB] = []
		if g is MultiMeshInstance3D:
			var mm := (g as MultiMeshInstance3D).multimesh
			for i in mm.instance_count:
				boxes.append((g as Node3D).global_transform * PlacedScript.at(mm, i) * mm.mesh.get_aabb())
		else:
			boxes.append((g as Node3D).global_transform * (g as GeometryInstance3D).get_aabb())
		for b in boxes:
			for k in 57:
				var at: Vector3 = (p.call("origin") as Vector3) - (p.get("FRAME_Z") as Vector3) * (k * 5.0)
				var d := (at.clamp(b.position, b.end) - at).length()
				if d < worst:
					worst = d
					by = "%s at %s" % [g.name, at - city.get("O")]
	print("RAINBOOM the way down: %.1f m to the nearest of the city (%s)" % [worst, by])
	if worst < 14.0:
		print("BAD the dive goes through something")
	var low := INF
	var m := 0.0
	while m < p.call("path_long"):
		var at: Vector3 = p.call("path", m)[0]
		var h: float = at.y - float((ranch.get("rnl_world") as Object).call("height_at", at.x, at.z))
		if m < 100.0:
			low = minf(low, h)
		m += 2.0
	print("RAINBOOM the way up: %.0f m long, %.1f m over the hills on the way in" % [p.call("path_long"), low])
	if low < 12.0:
		print("BAD she comes down through a hill")


func _run() -> void:
	if arg("frames") != "":
		DirAccess.make_dir_recursive_absolute(arg("frames"))
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	story = ranch.call("get_story")
	player = ranch.get("player")
	for f: String in ["has_scoop", "first_sight", "sight_done", "cab_intro", "cab_broken", "stray_met", "stray_told", "stray_down", "dash_met", "dash_raced", "dash_done",
			"permit_lake", "tour_done", "imp_seen", "rec_met", "rec_done", "lz_done", "saw_done", "beach_open", "beach_met", "beach_done", "mail_met", "mail_done", "wood_met", "wood_found",
			"burp_met", "burp_done", "apple_met", "apple_done", "caves_met", "caves_found", "cloud_met", "cloud_done", "cloud_hers", "ursa_boast", "ursa_done", "swarm_met", "swarm_done", "gala_met", "gala_done"]:
		story.call("set_flag", f)
	if arg("sent") != "":
		story.call("set_var", "reveal_route", "steward")
		story.call("set_var", "gray_sent", int(arg("sent")))
		story.call("set_var", "pump_sent", int(arg("sent")))
		story.call("set_flag", "pump_primed")
	story.call("set_var", "pump_day", 5)
	s = ranch.call("rainboom_day")
	p = s.get("play")
	for g: Array in [["dash_gone", "rainbowdash"], ["rarity_gone", "rarity"]]:
		if arg(g[0]) != "":
			_send(g[1])
	(ranch.get("_world") as Object).call("set_elapsed", 18 * 1200.0 + 300.0)
	await wait(1.0)
	player.global_position = ranch.call("_ground_point", (s.call("here") as Vector3) + Vector3(9, 0, 7)) + Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	var t := 0.0
	while s.get("state") == s.CLOSED and t < 25.0:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await frame()
		t += root.get_process_delta_time()
	print("RAINBOOM stands after %.1f s, state %s, dash at home lent %s, cast %s" % [t, s.get("state"), (ranch.call("rainbow_run") as Object).get("lent"), s.call("cast")])
	if s.get("state") == s.CLOSED:
		print("BAD she is not there: day %s phase %s" % [s.get("_day"), s.get("_phase")])
		quit(1)
		return
	# It goes up while you come over the grass.
	var slow := 0
	var n := 0
	t = 0.0
	while t < 12.0:
		var c := Time.get_ticks_usec()
		var ready: bool = s.call("_get_ready")
		var took := Time.get_ticks_usec() - c
		slow = maxi(slow, took)
		if took > 8000:
			print("RAINBOOM turn %d took %.1f ms (cast %d, stand %d left)" % [n, took / 1000.0, (p.get("bolts") as Array).size() + int(p.get("dash") != null) + int(p.get("faller") != null), (s.get("_stand_steps") as Array).size()])
		n += 1
		await frame()
		t += root.get_process_delta_time()
		if ready:
			break
	print("RAINBOOM made ready in %d turns, the longest %.1f ms" % [n, slow / 1000.0])
	(ranch.call("cloudsdale") as Object).call("build_all")
	clear_way()
	player.global_position = ranch.call("_ground_point", (s.call("here") as Vector3) + Vector3(1.8, 0, 1.4)) + Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	t = 0.0
	while s.call("offer", player.global_position) == "" and t < 20.0:
		await frame()
		t += root.get_process_delta_time()
	print("RAINBOOM offered '%s' after %.1f s" % [s.call("offer", player.global_position), t])
	await wait(0.4)
	await tap(&"interact")
	t = 0.0
	while not Cinematic.is_playing() and t < 5.0:
		await frame()
		t += root.get_process_delta_time()
	if not Cinematic.is_playing():
		print("BAD E does nothing")
		quit(1)
		return
	await dive()
	print("RAINBOOM left: done %s, state %s, up %s, inside %s, you at %s, ring %s, visuals %s" % [story.call("has_flag", "boom_done"), s.get("state"), s.get("_up"), (ranch.call("cloudsdale") as Object).get("inside"),
		player.global_position, s.get("ring"), (player.get_node(^"Visuals") as Node3D).position])
	if not bool(story.call("has_flag", "boom_done")) or bool((ranch.call("cloudsdale") as Object).get("inside")) or player.global_position.distance_to(s.call("_g", p.UP)) > 8.0:
		print("BAD it was not left as it should be")
	await wait(1.5)
	Input.action_press(&"move_forward")
	var from := player.global_position
	await wait(1.2)
	Input.action_release(&"move_forward")
	if from.distance_to(player.global_position) < 1.0:
		print("BAD her legs are not her own again")
	if arg("drink") != "":
		await drink()
	print("RAINBOOM_DONE")
	quit(0)


func _send(id: String) -> void:
	var l: Array = story.call("get_var", ranch.DELIVERED_IDS_VAR, [])
	l.append(id)
	story.call("set_var", ranch.DELIVERED_IDS_VAR, l)


func dive() -> void:
	var began := _t
	var last := -1
	var part := _t
	var cuts := -1
	var cin := Cinematic.shared(self)
	var idle := arg("idle") != ""
	var names := ["film", "chase", "cone", "boom", "catch", "pull"]
	var cut_t := 0.0
	var twice := false
	while Cinematic.is_playing() and _t - began < 260.0:
		await frame()
		if cin.cuts != cuts:
			cuts = cin.cuts
			twice = false
			cut_t = _t
		elif cut_t > 0.0 and _t - cut_t > (2.0 if twice else 1.1):
			framing("cut %d%s" % [cuts, " late" if twice else ""])
			if twice:
				cut_t = 0.0
			twice = not twice
		if arg("skip") != "" and _t - began > float(arg("skip")):
			cin.skip()
			while Cinematic.is_playing():
				await frame()
			await frame()
			let_go()
			print("RAINBOOM skipped at %.1f s" % float(arg("skip")))
			return
		var mode: int = p.get("mode")
		if mode != last:
			print("RAINBOOM %s: %.1f s  (bumps %d, pushes %d, late %d, caught %d, missed %d, depth %.0f)" % [names[maxi(last, 0)], _t - part, p.get("bumps"), p.get("pushes"), p.get("late"), p.get("caught"), p.get("missed"), p.get("_s")])
			part = _t
			last = mode
			let_go()
		if mode != 0:
			_us.append(p.get("us"))
		if idle or not p.is_processing():
			continue
		match mode:
			1:
				toward(p.call("line_here"))
			2:
				toward(p.call("light_at"), 0.7)
				var left: float = p.call("ring_in")
				# (A push a little early or a little late, and one in seven not at all.)
				if left < 0.06 + 0.1 * sin(_t * 3.0) and left > -0.2 and _jumped < 0:
					_jumped = 1
					if randf() > 0.14:
						tap(&"jump")
				elif left > 0.4:
					_jumped = -1
			4:
				toward(p.call("next_at"), 0.6)
			5:
				if float(p.get("_asked")) > 0.45 and not bool(p.get("_pulled")):
					tap(&"jump")
	let_go()
	_us.sort()
	if not _us.is_empty():
		print("RAINBOOM in all %.1f s; a frame of it costs us %.2f ms at the middle, %.2f at the 95th, %.2f at most; clean %s" % [_t - began, _us[_us.size() / 2] / 1000.0, _us[int(_us.size() * 0.95)] / 1000.0, _us[-1] / 1000.0, p.get("clean")])
	if _t - began >= 260.0:
		print("BAD it does not end")


func drink() -> void:
	s.set("_glow", 50.0)
	var t := 0.0
	await wait(6.0)
	print("RAINBOOM glow %s state %s free %s end %s scene %s floor %s" % [s.get("_glow"), s.get("state"), s.call("_free"), ranch.call("_free_for_the_end"), ranch.call("scene_free"), player.is_on_floor()])
	while not bool(story.call("has_flag", "boom_drunk")) and t < 40.0:
		await frame()
		t += root.get_process_delta_time()
	while Cinematic.is_playing():
		await frame()
	await wait(0.3)
	var pump: Node3D = ranch.call("pump")
	print("RAINBOOM the pump had it after %.1f s: stage %s, face %s, lip %s, busy %s, ring %s" % [t, pump.get("stage"), pump.call("_face_now"), is_instance_valid(pump.get("_lip")), pump.get("busy"), s.get("ring")])
	if t >= 40.0 or bool(pump.get("busy")) or s.get("ring") != Vector4.ZERO:
		print("BAD the color was never drunk")
