extends SceneTree
## THE BIG NIGHT from the board to the barn (world/night_heist.gd): is it offered, does each room hand
## over to the next, does the clock stand, is everypony where she should be, and still there after.
## The two rooms are played by pens_probe and night_probe; here they are only handed over.
##   run it with --fixed-fps 60.   HNP_DONE
var bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(yes: bool, what: String) -> void:
	bad += int(not yes)
	print("HNP %s %s" % ["ok  " if yes else "BAD ", what])


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	var cin := Cinematic.shared(self)
	cin.skip()
	var player := ranch.get("player") as CharacterBody3D
	var story: Object = ranch.call("get_story")
	story.call("set_var", "reveal_route", "heist")
	story.call("set_flag", "first_sight")
	story.call("set_var", "heist_day", 1)
	for f in ["heist_seen", "heist_jar", "heist_key", "heist_hole"]:
		story.call("set_flag", f)
	var h: Node3D = ranch.call("heist_board")
	h.call("tick", 3, 8)
	var night: Node3D = h.get("night")
	var stand: Vector3 = h.call("_b", Vector3(0.9, 0.95, -0.3))
	ranch.call("_place_player", stand, 0.0)
	h.set("_phase", 3)
	_ok(str(h.call("offer", stand)) != "go tonight", "two jobs are not enough")
	h.call("finish", &"cello")
	# (The evening after: the day of a job is that job's, heist_board.gd rests.)
	story.call("set_var", "heist_job_day", 7)
	_ok(str(h.call("offer", stand)) == "go tonight", "three are")
	_ok(bool(h.call("calling")), "the trail calls")
	h.call("use")
	await _until(func() -> bool: return int(night.get("state")) == 1 and not bool(night.get("_busy")), 20.0)
	var works: Node3D = night.get("works")
	_ok(bool(works.get("inside")), "in the works")
	var world: Object = ranch.get("_world")
	var was: float = world.call("elapsed")
	for i in 90:
		await physics_frame
	_ok(is_equal_approx(was, world.call("elapsed")), "the clock stands")
	_ok(not bool(ranch.call("scene_free")), "no scene of the valley starts")
	var pens: Node3D = night.get("pens")
	var ponies: Array = pens.get("ponies")
	_ok(ponies.size() == 12, "twelve in the pens (%d)" % ponies.size())
	for i in 5:
		ponies[i].where = 2
	ponies[5].where = 3
	ranch.call("_place_player", (pens.call("_p", 0, 0.05, 27.4) as Vector3), PI)
	await physics_frame
	_ok(str(h.call("offer", player.global_position)) == "go down", "the slide")
	h.call("use")
	await _until(func() -> bool: return int(night.get("state")) == 2 and not bool(night.get("_busy")), 10.0)
	var presses: Node3D = night.get("presses")
	_ok((presses.get("line").get("line") as Array).size() == 5, "five on the belt")
	_ok(not bool(works.get("aside")), "the hall is drawn again")
	for i in 30:
		await physics_frame
	# Three of them through, one gone, one left standing.
	var l: Array = presses.get("line").get("line")
	for i in 3:
		(presses.get("out") as Array).append((l.pop_front().node as StageActor).id)
	(presses.get("gone") as Array).append((l[0].node as StageActor).id)
	l[0].gone = true
	l[1].lost = true
	presses.emit_signal("done", presses.get("out"), presses.get("gone"))
	await _until(func() -> bool: return int(night.get("state")) == 5 and not bool(night.get("_busy")), 10.0)
	var vent: Node3D = night.get("vent")
	_ok((vent.get("queue") as Array).size() == 3, "three at the chimney")
	# One jar, and only one.
	var jar: Node3D = vent.get("jar")
	var many := (jar.get("jars") as Array).size()
	var by: Vector3 = (jar.get("jars")[1] as Node3D).global_position + Vector3(-0.9, -0.8, 0)
	ranch.call("_place_player", by, -PI * 0.5)
	for i in 80:
		await physics_frame
	_ok(str(h.call("offer", player.global_position)) == "take her", "%d jars: '%s'" % [many, h.call("offer", player.global_position)])
	h.call("use")
	for i in 120:
		await physics_frame
	_ok(int(jar.get("taken")) >= 0 and str(h.call("offer", player.global_position)) != "take her", "room for one")
	ranch.call("_place_player", vent.global_position + (vent.get("YOU") as Vector3), PI)
	# One rude noise, then each in time, then you.
	await _until(func() -> bool: return float(vent.get("_rest")) <= 0.0, 5.0)
	h.call("use")
	_ok(int(vent.get("misses")) == 1, "too soon is heard")
	var waited := 0.0
	while is_instance_valid(vent) and int(night.get("state")) == 5 and waited < 40.0:
		await physics_frame
		waited += 1.0 / 60.0
		if not is_instance_valid(vent):
			break
		if float(vent.get("_rest")) <= 0.0 and float(vent.get("t")) > float(vent.get("takes")) + float(vent.get("stops")) - 0.05 and int(vent.get("state")) == 1:
			_ok(str(h.call("offer", player.global_position)) == "open it", "the valve")
			h.call("use")
	print("HNP      up in %.0f s" % waited)
	await _until(func() -> bool: return int(night.get("state")) == 4, 60.0)
	_ok(int(night.get("state")) == 4, "home")
	_ok((story.call("get_var", "heist_out", []) as Array).size() == 3, "three out: %s" % [story.call("get_var", "heist_out", [])])
	_ok((story.call("get_var", "heist_gone", []) as Array).size() == 3, "three not: %s" % [story.call("get_var", "heist_gone", [])])
	_ok(not bool(works.get("inside")), "out of the works")
	_ok(is_equal_approx(float(player.get("speed_mult")), 1.0) and bool(player.get("sprint_on")), "your own pace again")
	_ok(player.global_position.distance_to(stand) < 8.0, "in the barn")
	_ok(not bool(h.call("tonight")), "only once")
	# Is there floor under every bed, and room over it?
	var space := player.get_world_3d().direct_space_state
	for i in 12:
		var at: Vector3 = night.call("_on_floor", h.call("_b", night.call("bed", i)))
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.4, 0), at - Vector3(0, 1.0, 0), 3))
		var side := ""
		for d: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			var w := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.7, 0), at + Vector3(0, 0.7, 0) + d * 0.6, 1))
			if not w.is_empty():
				side += " wall %s" % d
		var y: float = (hit.position as Vector3).y - at.y if not hit.is_empty() else -9.0
		_ok(absf(y) < 0.12 and side == "", "bed %d floor %.2f%s" % [i, y, side])
	for i in 120:
		await physics_frame
	_ok(player.global_position.y > stand.y - 1.0, "standing")
	_ok(not (story.call("get_var", "jar_kept", []) as Array).is_empty(), "she came home with you")
	var stool: Node3D = h.get_node_or_null(^"KeptJar")
	_ok(stool != null, "by the door")
	if stool != null:
		var out := stool.global_basis.z
		ranch.call("_place_player", stool.global_position + out * 2.6 + Vector3(0, 0.1, 0), atan2(out.x, out.z))
		for i in 240:
			await physics_frame
	print("HNP bad=%d" % bad)
	print("HNP_DONE")
	quit()


func _until(f: Callable, secs: float) -> void:
	var t := 0.0
	while not bool(f.call()) and t < secs:
		await physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
