extends SceneTree
## THE LIGHT IN THE CAVES, LEANED ON BY SOMEBODY (human_player.gd's hands and eyes; world/cave_light.gd). She walks up to
## each gem and presses E still walking, looks about for what is gray, brings the lens round with a hand that goes past
## and comes back, stops short, looks away.
##   godot --headless --fixed-fps 60 --path game -s res://scenes/test/human_caves.gd -- [--skills=new,usual,good] [--from=0] [--until=17] [--trace]
##   HUMAN_CAVE {json}  one a step:
##     lean: s till the light was in hand; dropped: times it let go of her by itself; blocked: s with her eyes on what it
##     is after and the light somewhere else; jumps: times the light leapt over 20 degrees while her eyes had not
##   HUMAN_DONE <n>     (The last step is for one skill a run: whoever comes second finds the caves done, and "won" stays -1.)
const Boot := preload("res://scenes/test/ps_boot.gd")
const Human := preload("res://scenes/test/human_player.gd")
const CharGame := preload("res://char_games/char_game.gd")
const RI := preload("res://test_input/real_input.gd")
const DT := 1.0 / 60.0

var args := {}
var ranch: Node
var caves: Node3D
var light: Node3D
var player: CharacterBody3D
var rig: Node3D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


func _run() -> void:
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	player = ranch.get("player")
	rig = ranch.get("_rig")
	caves = ranch.call("crystal_caves")
	light = caves.get("light")
	var story: Object = (ranch.get("_game_state") as Object).get("story")
	var n := 0
	var from := int(args.get("from", "0"))
	story.call("set_flag", "caves_met")
	story.call("set_var", "caves_step", from)
	caves.call("_build")
	for i in 30:
		await physics_frame
	caves.call("step_in", true)
	for s in range(from, mini(int(args.get("until", "17")), (light.STEPS as Array).size())):
		var skills := String(args.get("skills", "new,usual,good")).split(",")
		for kind in skills:
			n += 1
			await _one(s, StringName(kind))
			# (Not done over for the next one: the state only goes on.)
			if kind != skills[skills.size() - 1]:
				_undo(s)
		if int(light.get("_step")) == s:
			light.call("_next")
		for i in 150:
			await physics_frame
			if Cinematic.is_playing():
				Cinematic.shared(self).skip()
	print("HUMAN_DONE %d" % n)
	quit(0)


## The step as it was before, for the next one to try (what grew or opened stays: none of it is in the way).
func _undo(s: int) -> void:
	light.call("let_go")
	light.set("_step", s)
	light.set("_rest", 0.0)


func _one(s: int, kind: StringName) -> void:
	if Cinematic.is_playing():
		Cinematic.shared(self).skip()
	var src: int = light.STEPS[s][2]
	if src < 0:
		await _wait_pane()
		src = _who_sees(s)
		if src < 0:
			print("HUMAN_CAVE ", JSON.stringify({"step": s, "skill": kind, "why": "no gem sees pane %s" % light.get("pane")}))
			return
	var post: Vector3 = light.call("_post", src)
	var h: Human = Human.new()
	h.tree = self
	h.player = player
	h.rig = rig
	var stub: CharGame = CharGame.new()
	stub.phase = &"play"
	stub.player = player
	h.start(kind, &"caves", stub, s * 31 + hash(kind))
	# She comes from a few metres off, from the way in.
	var start := Vector3.INF
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, PI]:
		var off := Vector3(0, 0, -5.0).rotated(Vector3.UP, a)
		var p := Vector3(post.x + off.x, 0.0, post.z + off.z)
		var w: Vector3 = caves.call("at", p.x, p.z, 0.3)
		if float(caves.call("gap", p.x, p.z)) < 0.05 and not _solid_at(w + Vector3(0, 0.9, 0)) and _open_way(w, caves.call("at", post.x, post.z, 0.3)):
			start = w
			break
	if start == Vector3.INF:
		start = caves.call("at", post.x, post.z - 2.0, 0.3)
	light.call("let_go")
	player.global_position = start
	player.velocity = Vector3.ZERO
	var goal: Vector3 = caves.call("place", post)
	var f := goal - start
	rig.call("reset_look", atan2(-f.x, -f.z) + 0.4)
	for i in 20:
		await physics_frame
	var t := 0.0
	var lean := -1.0
	var dropped := 0
	var blocked := 0.0
	var jumps := 0
	var off_by := {}
	var held := 0.0
	var seen := INF
	var was_on := -1
	var was_dir := Vector3.ZERO
	var was_look := Vector3.ZERO
	var pressed := -1.0
	var seek_yaw := 0.0
	var turned := 0.0
	while t < 60.0 and int(light.get("_step")) == s:
		await physics_frame
		t += DT
		h.now += DT
		h._tap -= DT
		if h._tap <= 0.0:
			h._key(&"interact", false)
		var on := int(light.get("on"))
		if was_on >= 0 and on < 0:
			dropped += 1
		var cam := root.get_camera_3d()
		if on < 0:
			seen = INF
			held = 0.0
			if CharGame.flat(player.global_position, goal) < 2.7 and h._tap < -0.5:
				# E as she comes up to it, the key for walking let go a moment after.
				h._do_press()
				pressed = t
				h._coast = float(h.k.react) * h.rng.randf_range(0.5, 1.6)
			if pressed >= 0.0 and t - pressed < h._coast:
				pass
			elif CharGame.flat(player.global_position, goal) < 2.3 and pressed >= 0.0 and t - pressed < 0.9:
				h._stand()
			else:
				h._go(goal, 1.9, DT)
				h._look_at(goal)
		else:
			if lean < 0.0:
				lean = t
			held += DT
			if held > h._coast:
				h._stand()
			var tg: Dictionary = light.call("_target", s)
			if tg.is_empty():
				t += 0.0
				was_on = on
				continue
			# What she is after, where she can see it: itself, or in the glass.
			var p: Vector3 = tg.at
			var places: Array[Vector3] = [p]
			if on == 3:
				places.append(Vector3(22.0 - p.x, p.y, p.z))
			elif on == light.HERS:
				places = [Vector3(16.0 - p.x, p.y, p.z)]
			var best := Vector3.INF
			for q in places:
				var w: Vector3 = caves.call("place", q)
				if best == Vector3.INF or on == 3:
					best = w
			var there := h.on_screen(best)
			if there and seen == INF:
				seen = t + float(h.k.react)
			if t >= seen:
				# A hand: near enough, then nearer. Its aim is out by a little, and that wanders.
				var out := deg_to_rad({&"new": 1.6, &"usual": 1.0, &"good": 0.5}[kind])
				var aim := best - cam.global_position
				aim = aim.normalized().rotated(Vector3.UP, out * sin(t * 1.7 + s)).rotated(cam.global_basis.x, out * 0.7 * sin(t * 2.3 + 1.0))
				h._look_yaw = atan2(-aim.x, -aim.z)
				h._pitch_to = rad_to_deg(asin(clampf(aim.y, -1.0, 1.0)))
			else:
				# Round, one way and all the way.
				turned += DT
				h._look_yaw = rig.global_rotation.y + (0.7 if s % 2 == 0 else -0.7) * (1.0 if fmod(turned, 1.6) < 1.1 else 0.0)
				h._pitch_to = 0.0
			var look := -cam.global_basis.z
			var g: Dictionary = light.get("_gems")[on]
			var dir: Vector3 = g.dir
			if rad_to_deg(look.angle_to(best - cam.global_position)) < 3.0 and held > 0.6:
				var tgt: Dictionary = light.call("_target", s)
				if g.get("on") == null or tgt.rid != (g.on as CollisionObject3D).get_rid():
					blocked += DT
					var by := _what(g.on)
					off_by[by] = snappedf(float(off_by.get(by, 0.0)) + DT, 0.01)
			if was_dir != Vector3.ZERO and held > 0.6 and dir.angle_to(was_dir) > 0.09 and look.angle_to(was_look) < 0.035:
				jumps += 1
			was_dir = dir
			was_look = look
		h._bumps(DT)
		h._turn(DT)
		if args.has("trace") and int(t * 60.0) % 30 == 0:
			var g2: Dictionary = light.get("_gems")[maxi(on, 0)]
			print("TRACE %d %.1f on %d at %s rest %.2f light on %s" % [s, t, on, (caves.call("local", player.global_position) as Vector3).snapped(Vector3.ONE * 0.1), light.get("_rest"), _what(g2.get("on"))])
		was_on = on
	h.let_go()
	h._stand()
	print("HUMAN_CAVE ", JSON.stringify({"step": s, "what": "%s %s" % [light.STEPS[s][0], light.STEPS[s][1]], "gem": src, "skill": kind, "won": snappedf(t, 0.1) if t < 60.0 else -1.0,
		"lean": snappedf(lean, 0.1), "dropped": dropped, "seen": snappedf(seen, 0.1) if seen < INF else -1.0, "blocked": snappedf(blocked, 0.1), "by": off_by, "jumps": jumps, "stuck": h.log.on}))
	light.call("let_go")
	stub.free()


func _what(o: Object) -> String:
	if not is_instance_valid(o):
		return "nothing"
	for m in o.get_meta_list():
		return "%s %s" % [m, o.get_meta(m)]
	var n := o as Node
	var out: Array[String] = []
	while n != null and out.size() < 3 and n != caves:
		if not String(n.name).begins_with("@"):
			out.push_front(String(n.name))
		n = n.get_parent()
	return "/".join(out)


func _open_way(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a + Vector3(0, 0.9, 0), a.lerp(b, 0.7) + Vector3(0, 0.9, 0), CollisionLayers.WORLD)
	q.hit_back_faces = true
	return root.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _solid_at(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.55
	q.shape = sh
	q.collision_mask = CollisionLayers.WORLD
	q.transform = Transform3D(Basis(), p)
	return not root.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _wait_pane() -> void:
	for i in 900:
		if int(light.get("pane")) >= 0 and float(light.get("_panes")[int(light.get("pane"))].wake) < 1.0:
			return
		if i % 60 == 0:
			(caves.get("story") as Object).call("_seek")
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await physics_frame


func _who_sees(s: int) -> int:
	for i in range(8, 12):
		var g: Dictionary = light.get("_gems")[i]
		var was: Vector3 = g.dir
		g.dir = light.call("_way_to", i, light.call("_target", s).at)
		var ok := bool(light.call("_trace", i))
		g.dir = was
		light.call("_trace", i)
		if ok:
			return i
	return -1
