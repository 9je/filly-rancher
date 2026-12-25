extends "res://scenes/test/crusade_probe.gd"
## THE CRUSADERS' CAMP (world/crusader_camp.gd) on the real ranch with the real keys.
##   -- --job=camp [--tales=olden,hum|all] [--picks=0,2 (which card, each time; else by chance)] [--spot=0] [--sent=..] [--day=3]
##      [--toast=3 (marshmallows, late)] [--idle (picks nothing)] [--up=S (gets up in the middle of it)] [--left=duck,.. (the day after)]
##      [--then=owl,.. (after the camp)] [--small=flies,owl,bin,window (world/night_small.gd)] [--wall=x,z (flat walls seen from there, for the window)]
##      [--frames=<abs dir> --every=1]
## CRUSADE .. lines, then CRUSADE_DONE; "BAD" is a failure.
const Tales := preload("res://world/camp_tales.gd")


func one(_id: String, day: int) -> void:
	let_go()
	var c: Node3D = ranch.call("crusader_camp")
	s = c
	if arg("wall") != "":
		await walls(c)
		return
	if arg("small") != "":
		for id in arg("small").split(","):
			await small(id, day)
		return
	if arg("left") != "":
		for id in arg("left").split(","):
			await door(c, id, day)
		return
	var world: Object = ranch.get("_world")
	story.call("set_flag", "late_cart_seen")
	story.call("set_var", "cart_woke", day)
	world.call("set_elapsed", day * 1200.0 + 700.0)
	var spot: Array = c.SPOTS[int(arg("spot", "0"))]
	var here: Vector3 = c.call("g", spot[0].x, spot[0].y)
	var b := Basis(Vector3.UP, spot[1])
	put(c.call("g", (here + b * Vector3(0, 0, 27)).x, (here + b * Vector3(0, 0, 27)).z), here)
	await wait(1.0)
	world.call("set_elapsed", day * 1200.0 + float(arg("from", "800")))
	print("CRUSADE camp due %s, others %s, crusaders %s, free %s, bare %s" % [c.call("due", day, 3), c.call("_others", day, 3), ranch.call("crusaders").get("state"), ranch.call("scene_free"),
		c.SPOTS.map(func(q: Array) -> String: return "%s lived %s" % [ranch.call("crusaders").call("_bare", q[0]), ranch.call("crusaders").call("_lived_in", q[0])])])
	var t := 0.0
	var worst := 0.0
	while int(c.get("_made")) < 11 and t < 40.0:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await frame()
		t += root.get_process_delta_time()
		if int(t * 60.0) % 5 == 0:
			var k := Time.get_ticks_usec()
			c.call("tick", 3, day)
			worst = maxf(worst, (Time.get_ticks_usec() - k) / 1000.0)
	print("CRUSADE camp stands after %.1f s at %s, longest step %.1f ms, crew %d, left %s" % [t, c.get("_spot"), worst, (c.get("crew") as Array).size(), c.call("left")])
	if c.get("state") != 1:
		bad("no camp: state %s" % c.get("state"))
		return
	here = c.call("here")
	b = Basis(Vector3.UP, (c.get("_root") as Node3D).rotation.y)
	# Seen from a way off, then up to it.
	put(c.call("g", (here + b * Vector3(6, 0, 24)).x, (here + b * Vector3(6, 0, 24)).z), here)
	var till := _t + float(arg("afar", "2"))
	while _t < till:
		look_to(here, 0.2)
		await frame()
	put(c.call("g", (here + b * Vector3(1.5, 0, 9)).x, (here + b * Vector3(1.5, 0, 9)).z), here)
	t = 0.0
	var log_: Vector3 = c.call("at", 0.0, 3.6)
	while String(c.call("offer", player.global_position)) == "" and t < 9.0:
		go(log_, 0.5)
		look_to(here, 0.15)
		await frame()
		t += root.get_process_delta_time()
	steer(Vector3.ZERO)
	print("CRUSADE camp offers '%s' at %.1f m, card %s" % [c.call("offer", player.global_position), player.global_position.distance_to(log_), ranch.call("current_interaction")])
	if (c.get("crew") as Array).is_empty():
		await wait(3.0)
		return
	await tap(&"interact")
	await wait(1.0)
	if not bool(c.get("busy")):
		bad("not sat down")
		return
	var tales: Array = Tales.TALES.map(func(x: Dictionary) -> String: return x.id) if arg("tales") == "all" else Array(arg("tales").split(",", false))
	for id: String in tales:
		c.set("_tonight", 0)
		await menu(c)
		cards_out(c)
		c.call("tell", id)
		await tale(c, id)
		if arg("up") != "":
			break
	for i in int(arg("toast", "0")):
		await menu(c)
		var n: int = (c.get("cards").get("cards") as Array).size()
		while int(c.get("cards").get("at")) < n - 2:
			await tap(&"move_right")
			await wait(0.15)
		await tap(&"interact")
		await wait(0.3)
		if c.get("state") != 4:
			bad("no marshmallow (state %s)" % c.get("state"))
		var at_heat: float = [0.72, 0.2, 1.2, 0.93, 0.5][i % 5]
		while c.get("state") == 4 and float(c.get("_toast_t")) <= 0.0 and float(c.get("_heat")) < at_heat:
			await frame()
		await tap(&"interact")
		print("CRUSADE marshmallow at %.2f, eaten %s" % [c.get("_heat"), c.get("_eaten")])
		await wait(2.0)
	if bool(c.get("busy")) and arg("night") != "":
		await menu(c)
		while c.get("cards").call("word") != "Good night":
			await tap(&"move_right")
			await wait(0.2)
		await tap(&"interact")
		await wait(0.5)
	if bool(c.get("busy")):
		await wait(1.5)
		hold(&"move_back", true)
		await wait(0.8)
		let_go()
	if bool(c.get("busy")) or player.get("carried") != Vector3.INF:
		bad("does not get up (state %s, carried %s)" % [c.get("state"), player.get("carried")])
	var from := player.global_position
	hold(&"move_back", true)
	await wait(1.4)
	let_go()
	if from.distance_to(player.global_position) < 0.8:
		bad("your legs are not your own again")
	await wait(1.5)
	if (c.get("crew") as Array).any(func(a: StageActor) -> bool: return not a.visible):
		bad("one of them is still in the tent")
	_us.sort()
	if not _us.is_empty():
		print("CRUSADE camp a frame: median %d us, 99th %d us, worst %d us" % [_us[_us.size() / 2], _us[_us.size() * 99 / 100], _us[-1]])
	print("CRUSADE told %s, left %s" % [story.call("get_var", "camp_told", []), story.call("get_var", "camp_left", {})])
	if arg("then") != "":
		for id in arg("then").split(","):
			await small(id, day)


func cards_out(c: Node3D) -> void:
	c.get("cards").call("put_away")
	(c.get("_then") as Array).clear()


func menu(c: Node3D) -> void:
	var t := 0.0
	while not (c.get("cards") as Control).visible and t < 20.0:
		await frame()
		t += root.get_process_delta_time()
	if t >= 20.0:
		bad("no cards (state %s, then %d)" % [c.get("state"), (c.get("_then") as Array).size()])
	await wait(0.6)


func tale(c: Node3D, id: String) -> void:
	var picks := arg("picks").split(",", false)
	var from := _t
	var n := 0
	var asked := 0.0
	while c.get("state") == 3 and _t - from < 90.0:
		if bool(c.get("_asking")) and arg("idle") == "":
			asked += root.get_process_delta_time()
			if asked > 1.4:
				asked = 0.0
				var want := int(picks[n % picks.size()]) if not picks.is_empty() else rng.randi() % 3
				while int(c.get("cards").get("at")) != want:
					await tap(&"move_right" if int(c.get("cards").get("at")) < want else &"move_left")
					await wait(0.2)
				print("CRUSADE %s: '%s'" % [id, c.get("cards").call("word")])
				await tap(&"interact")
				if bool(c.get("_asking")):
					bad("%s: the card is not taken" % id)
				n += 1
		if arg("up") != "" and _t - from > float(arg("up")):
			break
		await frame()
		if Cinematic.is_playing():
			bad("%s: a scene begins over it: %s" % [id, ranch.call("_scene_who") if ranch.has_method("_scene_who") else ranch.get_children().filter(func(q: Node) -> bool: return q.get("state") != null and int(q.get("state") if q.get("state") is int else 0) != 0).map(func(q: Node) -> String: return "%s %s" % [q.name, q.get("state")])])
			break
	print("CRUSADE %s took %.1f s" % [id, _t - from])
	if _t - from > 80.0:
		bad("%s does not end" % id)


## What lies by the door the day after.
func door(c: Node3D, id: String, day: int) -> void:
	(ranch.get("_world") as Object).call("set_elapsed", day * 1200.0 + 200.0)
	story.call("set_var", "camp_left", {"id": id, "day": day - 1})
	var house := ranch.get_node(^"Buildings/Farmhouse") as Node3D
	var out := house.to_global(Vector3(1.0, 0, 11.0))
	put(c.call("g", out.x, out.z), house.global_position)
	var t := 0.0
	while c.get("left_by_door") == null and t < 12.0:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await frame()
		t += root.get_process_delta_time()
	var l: Node3D = c.get("left_by_door")
	if l == null:
		bad("%s is not there" % id)
		return
	var till := _t + 3.0
	while _t < till:
		look_to(l.global_position, 0.2)
		await frame()
	if id == "duck":
		for i in 3:
			var was := l.global_position
			look_to(player.global_position * 2.0 - l.global_position, 1.0)
			await wait(2.2)
			look_to(l.global_position, 1.0)
			print("CRUSADE duck went %.1f m, %.1f m off" % [was.distance_to(l.global_position), l.global_position.distance_to(player.global_position)])
			await wait(1.2)
	t = 0.0
	while String(l.call("word", player.global_position)) == "" and t < 8.0:
		go(l.global_position, 1.0)
		look_to(l.global_position, 0.2)
		await frame()
		t += root.get_process_delta_time()
	steer(Vector3.ZERO)
	print("CRUSADE %s offers %s" % [id, ranch.call("current_interaction")])
	await tap(&"interact")
	await wait(2.5)
	(ranch.get("_world") as Object).call("set_elapsed", day * 1200.0 + 700.0)
	t = 0.0
	while c.get("left_by_door") != null and t < 5.0:
		await frame()
		t += root.get_process_delta_time()
	if c.get("left_by_door") != null or not (story.call("get_var", "camp_left", {}) as Dictionary).is_empty():
		bad("%s is still there" % id)


## Where a flat piece of wall 1.8 m wide and 1.6 high stands, from there.
func walls(c: Node3D) -> void:
	var at := arg("wall").split_floats(",")
	put(c.call("g", at[0], at[1]), Vector3.ZERO)
	await wait(2.0)
	var from: Vector3 = c.call("g", at[0], at[1], 0.0)
	var space := player.get_world_3d().direct_space_state
	for i in 48:
		var way := Vector3(sin(TAU * i / 48.0), 0, cos(TAU * i / 48.0))
		var q := PhysicsRayQueryParameters3D.create(from + Vector3(0, 2.1, 0), from + Vector3(0, 2.1, 0) + way * 26.0, 0xFFFFFFFF, [player.get_rid()])
		var hit := space.intersect_ray(q)
		if hit.is_empty() or absf(hit.normal.y) > 0.1:
			continue
		var side: Vector3 = hit.normal.cross(Vector3.UP).normalized()
		var flat := true
		for dx: float in [-0.9, -0.45, 0.0, 0.45, 0.9]:
			for dy: float in [-0.7, 0.0, 0.7]:
				var p: Vector3 = hit.position + side * dx + Vector3(0, dy, 0)
				var h2 := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + hit.normal * 1.5, p - hit.normal * 0.5, 0xFFFFFFFF, [player.get_rid()]))
				if h2.is_empty() or (h2.position as Vector3).distance_to(p) > 0.06:
					flat = false
		if flat:
			print("CRUSADE wall %s yaw %.2f off %.1f of %s" % [(hit.position as Vector3).snapped(Vector3.ONE * 0.01), atan2(hit.normal.x, hit.normal.z), from.distance_to(hit.position), (hit.collider as Node).get_path()])


## One of the small things of the night, come upon and used.
func small(id: String, day: int) -> void:
	var n: Node3D = ranch.call("night_small")
	s = n
	(ranch.get("_world") as Object).call("set_elapsed", day * 1200.0 + 860.0)
	var p: Vector2 = (n.call("_spots") as Dictionary)[StringName(id)]
	var out := Vector3(0, 0, 13)
	if id == "window":
		out = Basis(Vector3.UP, n.WINDOW_YAW) * out
	put(n.call("g", p.x + out.x, p.y + out.z), n.call("g", p.x, p.y))
	var t := 0.0
	while not (n.get("up") as Dictionary).has(StringName(id)) and t < 12.0:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await frame()
		t += root.get_process_delta_time()
	if t >= 12.0:
		bad("%s is not there" % id)
		return
	print("CRUSADE %s there after %.1f s" % [id, t])
	var aim: Vector3 = n.call("g", p.x, p.y, 0.8) if id != "window" else n.WINDOW
	var till := _t + (12.0 if id == "window" else 4.0)
	while _t < till:
		look_to(aim, 0.2)
		await frame()
	var bits: int = int((ranch.get("_economy") as Object).get("bits"))
	if id == "flies":
		# Round behind the one that is nearest the jar, and at it.
		till = _t + 75.0
		while _t < till and not (n.get("_done") as Dictionary).has(&"flies"):
			var best := Vector3.INF
			for f: Vector3 in n.get("_flies"):
				if f.x != INF and (best == Vector3.INF or Vector2(f.x, f.z).length() < Vector2(best.x, best.z).length()):
					best = f
			if best == Vector3.INF:
				break
			var o := Vector3(best.x, 0, best.z)
			go(n.call("g", p.x + o.x * (1.0 + 2.2 / maxf(o.length(), 0.3)), p.y + o.z * (1.0 + 2.2 / maxf(o.length(), 0.3))), 0.2)
			look_to(aim, 0.1)
			await frame()
		steer(Vector3.ZERO)
		print("CRUSADE flies in %s after %.0f s" % [n.get("_in"), _t - till + 75.0])
	else:
		t = 0.0
		var near := 3.0 if id == "window" else 1.6
		while player.global_position.distance_to(Vector3(aim.x, player.global_position.y, aim.z)) > near and t < 8.0:
			go(aim, near)
			look_to(aim if id == "window" else aim + (aim - player.global_position).rotated(Vector3.UP, 0.9) * Vector3(1, 0, 1), 0.2)
			await frame()
			t += root.get_process_delta_time()
		steer(Vector3.ZERO)
		print("CRUSADE %s offers %s" % [id, ranch.call("current_interaction")])
		for i in 3 if id == "owl" else 1:
			if id != "window":
				await tap(&"interact")
			till = _t + 4.5
			while _t < till:
				if id != "bin":
					look_to(player.global_position + (aim - player.global_position).rotated(Vector3.UP, -0.75) * Vector3(1, 0, 1) * 4.0, 0.15)
				await frame()
	await wait(1.5)
	print("CRUSADE %s bits %d, a frame %s us" % [id, int((ranch.get("_economy") as Object).get("bits")) - bits, n.get("us")])
