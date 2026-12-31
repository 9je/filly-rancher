extends SceneTree
## SWARM OF THE CENTURY (world/swarm.gd) on the real ranch with the real keys, by somepony who looks where she goes and
## no further: she heads for the light on the grass and takes the open side of whatever is in front of her.
##   -- [--frames=<abs dir> --every=0.5]     SWARM .. lines, then SWARM_DONE; "BAD" is a failure.
const Boot := preload("res://scenes/test/ps_boot.gd")
var ranch: Node
var player: CharacterBody3D
var s: Node3D
var story: Object
var _side := 1.0
var _shot := 0
var _shot_t := 0.0
var _worst := 0.0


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
	var dir := arg("frames")
	if dir != "":
		_shot_t += root.get_process_delta_time()
		if _shot_t >= float(arg("every", "0.5")):
			_shot_t = 0.0
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % _shot), 0.85)
			_shot += 1


func wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await frame()
		t += root.get_process_delta_time()


func open(way: Vector3, far: float) -> bool:
	for up: float in [0.5, 1.1]:
		var from := player.global_position + Vector3(0, up, 0)
		var q := PhysicsRayQueryParameters3D.create(from, from + way * far, 0xFFFFFFFF, [player.get_rid()])
		var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and (hit.normal as Vector3).y < 0.6:
			return false
	return true


## Hold the stick toward `to` till near it, round whatever is there. Seconds, or -1.
func go(to: Callable, near: float, most: float, what: String) -> float:
	var t := 0.0
	var seen := player.global_position
	var seen_t := 0.0
	var stuck := 0
	var rig: Node = player.get_node(^"CameraPivot/CameraRig")
	while t < most:
		var at: Vector3 = to.call()
		var d := (at - player.global_position) * Vector3(1, 0, 1)
		if d.length() < near or s.get("state") != s.MARCH and s.get("state") != s.WAIT:
			break
		var way := d.normalized()
		var best := way
		for a: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.6, -1.6, 2.1, -2.1]:
			var w := way.rotated(Vector3.UP, a * _side)
			if open(w, minf(3.0, d.length())):
				best = w
				if absf(a) > 0.3:
					_side = signf(a * _side)
				break
		rig.call("reset_look", atan2(-best.x, -best.z))
		Input.action_press(&"move_forward")
		await frame()
		var dt := root.get_process_delta_time()
		t += dt
		seen_t += dt
		if seen_t > 1.5:
			if seen.distance_to(player.global_position) < 0.8:
				stuck += 1
				_side = -_side
				# Somepony who is stuck turns about and tries another way.
				for a: StringName in [&"move_back", &"move_left" if stuck % 2 == 0 else &"move_right"]:
					Input.action_press(a)
				Input.action_release(&"move_forward")
				await wait(0.5 + 0.3 * (stuck % 4))
				for a: StringName in [&"move_back", &"move_left", &"move_right"]:
					Input.action_release(a)
				print("SWARM stuck at %.1f, %.1f on the way to %s" % [player.global_position.x, player.global_position.z, what])
			seen = player.global_position
			seen_t = 0.0
	Input.action_release(&"move_forward")
	print("SWARM %s: %.1f s, stuck %d, in line %s of %s, slips %s, speed %.1f" % [what, t, stuck, s.get("crowd").get("joined") if s.get("crowd") != null else 0,
		s.get("crowd").call("total") if s.get("crowd") != null else 0, s.get("slips"), player.velocity.length()])
	if t >= most:
		print("BAD never got to ", what)
	return t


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
			"burp_met", "burp_done", "apple_met", "apple_done", "caves_met", "caves_found", "cloud_met", "cloud_done", "ursa_boast", "ursa_done"]:
		story.call("set_flag", f)
	s = ranch.call("swarm_day")
	(ranch.get("_world") as Object).call("set_elapsed", 15 * 1200.0 + 300.0)
	await wait(2.0)
	var spot: Vector3 = s.call("here")
	player.global_position = ranch.call("_ground_point", spot + Vector3(-14, 0, 0)) + Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	var t := 0.0
	while s.get("state") == s.CLOSED and t < 25.0:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await frame()
		t += root.get_process_delta_time()
	print("SWARM stands after %.1f s, state %s" % [t, s.get("state")])
	if s.get("state") == s.CLOSED:
		print("BAD she is not there: day %s phase %s" % [s.get("_day"), s.get("_phase")])
		quit(1)
		return
	await go(func() -> Vector3: return spot, 5.0, 20.0, "Pinkie")
	t = 0.0
	while s.get("state") != s.MARCH and t < 20.0:
		await frame()
		t += root.get_process_delta_time()
	print("SWARM the film: %.1f s" % t)
	if s.get("state") != s.MARCH:
		print("BAD it does not begin: ", Boot.why(ranch))
	if arg("off") != "":
		await _walks_off()
		print("SWARM_DONE")
		quit(0)
		return
	var began := Time.get_ticks_msec()
	var total := 0.0
	for i in 4:
		for flit in 4:
			total += await go(func() -> Vector3: return s.call("next_at"), 2.2, 60.0, "instrument %d" % (i + 1))
			if s.call("offer", player.global_position) != "":
				break
			await wait(0.3)
		var said: String = s.call("offer", player.global_position)
		Input.action_press(&"interact")
		await frame()
		await frame()
		Input.action_release(&"interact")
		await wait(0.4)
		if (s.get("has") as Array).size() != i + 1:
			print("BAD E took nothing: '%s'" % said)
	total += await go(func() -> Vector3: return s.call("_g", s.OUT), 5.5, 90.0, "the way out")
	print("SWARM in all %.1f s of play" % total)
	t = 0.0
	while not bool(story.call("has_flag", "swarm_done")) and t < 25.0:
		await frame()
		t += root.get_process_delta_time()
	print("SWARM the end: %.1f s, done %s, left on a back: %d" % [t, story.call("has_flag", "swarm_done"), get_nodes_in_group(&"swarm_band").size()])
	if t >= 25.0:
		print("BAD it does not end")
	await wait(0.5)
	print("SWARM_DONE")
	quit(0)


## --off: she says hello to it, takes the first instrument or not, and walks away over the fields. Is she let go, and can the
## hello be had again?
func _walks_off() -> void:
	await wait(3.0)
	for to: Vector2 in [Vector2(-56, -34), Vector2(-61, -56), Vector2(-60, -71)]:
		await go(func() -> Vector3: return s.call("_g", to), 4.0, 40.0, "away %s" % to)
	var t := 0.0
	while bool(ranch.call("mid_story")) and t < 60.0:
		await wait(1.0)
		t += 1.0
	print("%s let go after %.0f s more: state %s, mid_story %s, at %.0v" % ["SWARM" if t < 60.0 else "BAD not", t, s.get("state"), ranch.call("mid_story"), player.global_position])
	await wait(10.0)
	print("SWARM ten seconds on: state %s, on a back: %d, music %s" % [s.get("state"), get_nodes_in_group(&"swarm_band").size(), s.get("_music")])
	for to: Vector2 in [Vector2(-61, -56), Vector2(-56, -34)]:
		await _back_to(to)
	await _back_to(s.SPOT)
	t = 0.0
	while s.get("state") != s.BUSY and t < 25.0:
		await wait(0.2)
		t += 0.2
	print("%s the hello again: state %s after %.0f s" % ["SWARM" if s.get("state") == s.BUSY else "BAD no", s.get("state"), t])
	t = 0.0
	while s.get("state") != s.MARCH and t < 25.0:
		await wait(0.2)
		t += 0.2
	print("%s it marches again, instruments %s" % ["SWARM" if s.get("state") == s.MARCH else "BAD not", s.get("has")])


func _back_to(to: Vector2) -> void:
	player.global_position = s.call("_g", to, 0.3)
	player.velocity = Vector3.ZERO
	await wait(2.0)
