extends SceneTree
## HURRICANE FLUTTERSHY (world/hurricane.gd) on the real ranch with the real keys, by somepony whose hooves are late.
##   -- [--frames=<abs dir> --every=0.25] [--shy_gone] [--dash_gone] [--idle (never touches a key)] [--skip=S]
## WIND .. lines, then WIND_DONE; "BAD" is a failure.
const Boot := preload("res://scenes/test/ps_boot.gd")
const LATE := 0.20
const KEYS: Array[StringName] = [&"move_left", &"move_right", &"move_forward", &"move_back"]
var ranch: Node
var player: CharacterBody3D
var s: Node3D
var story: Object
var _shot := 0
var _shot_t := 0.0
var _t := 0.0
var _seen: Array = []
var _held := {}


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


func let_go() -> void:
	for a: StringName in _held:
		hold(a, false)
	_seen.clear()


## After the hoop, as it was a fifth of a second ago; and over what comes at you.
func follow() -> void:
	var to := Vector2(float(s.get("slot").x) - float(s.get("up")), float(s.get("slot").y) - float(s.get("gap")))
	for f: Dictionary in s.get("flung"):
		var ahead: float = f.at.x - float(s.get("angle"))
		if bool(f.on) and ahead > 0.0 and ahead < 0.8 and absf(float(f.at.y) - float(s.get("up")) - 0.7) < 1.8 and absf(float(f.at.z) - float(s.get("gap"))) < 1.8:
			to = Vector2(3.0 if float(f.at.y) < float(s.get("up")) + 0.9 else -3.0, 0.0)
	_seen.append([_t, to])
	while _seen.size() > 1 and _t - float(_seen[1][0]) >= LATE:
		_seen.pop_front()
	var d: Vector2 = _seen[0][1]
	hold(&"move_forward", d.x > 0.5)
	hold(&"move_back", d.x < -0.5)
	hold(&"move_left", d.y > 0.5)
	hold(&"move_right", d.y < -0.5)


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
	for e: Dictionary in (load("res://systems/story_calendar.gd") as Script).get("ORDER"):
		if e.id != &"hurricane" and e.id != &"rainboom_day":
			for f: Variant in (e.begun as Array) + [e.done]:
				story.call("set_flag", f)
	for f: String in ["has_scoop", "first_sight", "sight_done", "permit_lake", "tour_done", "imp_seen", "beach_open"]:
		story.call("set_flag", f)
	story.call("set_var", "pump_day", 5)
	for g: Array in [["dash_gone", "rainbowdash"], ["shy_gone", "fluttershy"]]:
		if arg(g[0]) != "":
			var l: Array = story.call("get_var", ranch.DELIVERED_IDS_VAR, [])
			l.append(g[1])
			story.call("set_var", ranch.DELIVERED_IDS_VAR, l)
	s = ranch.call("hurricane")
	# (Bought, as a player has by now.)
	for f: Node in ranch.call("get_region_fences"):
		if (f.call("region") as Resource).get("id") == &"lake":
			var got: Variant = (ranch.get("_game_state") as Object).get("unlocks")
			var id := String((f.call("region") as Object).call("permit_id"))
			if not got.has(id):
				got.append(id)
	ranch.call("_apply_permits")
	print("WIND the Lake is open: ", ranch.call("is_region_open", &"lake"))
	# (Its turn is given here; whose turn it is has its own test.)
	story.call("set_var", "cal_hurricane", 17)
	(ranch.get("_world") as Object).call("set_elapsed", 17 * 1200.0 + 300.0)
	await wait(1.0)
	put((s.call("here") as Vector3) + Vector3(-6, 0, -11))
	var t := 0.0
	while s.get("state") != s.WAIT and s.get("state") != s.BUSY and t < 40.0:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await frame()
		t += root.get_process_delta_time()
	print("WIND stands after %.1f s, state %s, cast %s" % [t, s.get("state"), s.call("cast")])
	if s.get("state") != s.WAIT and s.get("state") != s.BUSY:
		print("BAD they are not there: day %s phase %s" % [s.get("_day"), s.get("_phase")])
		quit(1)
		return
	put((s.call("here") as Vector3) + Vector3(-3, 0, -5))
	t = 0.0
	while (s.get("state") != s.WAIT or not bool(s.get("_met_now")) or Cinematic.is_playing()) and t < 30.0:
		await frame()
		t += root.get_process_delta_time()
	put((s.call("here") as Vector3) + Vector3(-0.6, 0, -1.6))
	t = 0.0
	while s.call("offer", player.global_position) == "" and t < 20.0:
		await frame()
		t += root.get_process_delta_time()
	if s.call("offer", player.global_position) == "":
		print("WIND why not: state %s met %s open %s free %s far %.1f floor %s" % [s.get("state"), s.get("_met_now"), s.call("_open"), s.call("_free"), s.call("_far"), player.is_on_floor()])
		print("WIND scene_free %s: sleeping %s game %s palace %s menus shut %s talking %s mid_story %s clouds %s beach %s gala %s; out_and_free %s" % [ranch.call("scene_free"), ranch.get("_sleeping"), ranch.call("at_a_game"),
			ranch.get("_in_palace"), ranch.call("_no_other_menu_open"), (ranch.get("people") as Object).call("is_talking"), ranch.call("mid_story"), ranch.call("in_the_clouds"), ranch.call("on_the_beach"), ranch.call("at_the_gala"), (ranch.get("happenings") as Object).call("out_and_free")])
	print("WIND offered '%s' after %.1f s" % [s.call("offer", player.global_position), t])
	await wait(0.4)
	Input.action_press(&"interact")
	await frame()
	await frame()
	Input.action_release(&"interact")
	t = 0.0
	while not Cinematic.is_playing() and t < 5.0:
		await frame()
		t += root.get_process_delta_time()
	if not Cinematic.is_playing():
		print("BAD E does nothing")
		quit(1)
		return
	await fly()
	print("WIND left: done %s, state %s, you at %s, visuals %s" % [story.call("has_flag", "wind_done"), s.get("state"), player.global_position, (player.get_node(^"Visuals") as Node3D).position])
	await wait(2.5)
	if not bool(story.call("has_flag", "wind_done")) or s.get("state") != s.HOME or player.global_position.distance_to(s.call("here")) > 6.0:
		print("BAD it was not left as it should be")
	Input.action_press(&"move_forward")
	var from := player.global_position
	await wait(1.2)
	Input.action_release(&"move_forward")
	if from.distance_to(player.global_position) < 1.0:
		print("BAD her legs are not her own again")
	print("WIND_DONE")
	quit(0)


func put(at: Vector3) -> void:
	player.global_position = ranch.call("_ground_point", at) + Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	player.call("face", atan2(player.global_position.x - s.MIDDLE.x, player.global_position.z - s.MIDDLE.z))


func fly() -> void:
	var names := ["film", "rise", "ring", "fall", "push", "up"]
	var began := _t
	var last := -1
	var since := _t
	var down := false
	var idle := arg("idle") != ""
	while Cinematic.is_playing() and _t - began < 300.0:
		await frame()
		if arg("skip") != "" and _t - began > float(arg("skip")):
			Cinematic.shared(self).skip()
			while Cinematic.is_playing():
				await frame()
			let_go()
			print("WIND skipped at %.1f s" % float(arg("skip")))
			return
		var m: int = s.get("mode")
		if m != last:
			print("WIND %s: %.1f s (power %.0f, in the wake %.1f of %.1f s, knocked %d, dodged %d, beats %d, good %d)" % [names[maxi(last, 0)], _t - since, s.get("power"), s.get("in_secs"), s.get("ring_secs"), s.get("knocks"), s.get("dodged"), s.get("beats"), s.get("good")])
			since = _t
			last = m
			let_go()
		if idle:
			continue
		if m == s.RING:
			follow()
		elif m == s.PUSH:
			var now: bool = float(s.get("_beat")) > s.BEAT - 0.14
			if now != down:
				down = now
				hold(&"jump", down)
	let_go()
	if _t - began >= 300.0:
		print("BAD it never ends")
