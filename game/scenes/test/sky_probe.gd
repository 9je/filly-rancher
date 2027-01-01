extends SceneTree
## THE TWO BIG ONES OF 2026-12-30 with real keys: the herd in Appleloosa (world/apple_herd.gd), the snowball in Cloudsdale
## (world/cloud_ball.gd), and the herd beside the train.
##   -- --people --do=herd|ball|ride|hay [--as=good|bad|idle|leave] [--kind=0..2] [--again] [--sent] [--skip] [--frames=<abs> --every=0.5]
## good: a person who has got the idea, a little late. bad: wanders, throws at nothing, rolls into walls. SKY .. lines, then SKY_DONE.
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var story: Object
var ev: Object
var out := ""
var every := 0.5
var fails := 0
var n := 0
var how := "good"
var skipping := false
var _held := {}


func _initialize() -> void:
	_run.call_deferred()


func arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a == "--" + k:
			return "1"
		if a.begins_with("--%s=" % k):
			return a.substr(k.length() + 3)
	return d


func check(ok: bool, what: String) -> void:
	print("SKY %s %s" % ["ok  " if ok else "BAD ", what])
	fails += 0 if ok else 1


func wait(s: float) -> void:
	await create_timer(s).timeout


func hold(a: StringName, on: bool) -> void:
	if bool(_held.get(a, false)) != on:
		_held[a] = on
		if on:
			ev.press(a)
		else:
			ev.release(a)


func tap(a: StringName) -> void:
	ev.press(a)
	await wait(0.08)
	ev.release(a)


func _film() -> void:
	while out != "":
		await wait(every)
		await RenderingServer.frame_post_draw
		var img: Image = preload("res://scenes/test/shot_image.gd").of(root)
		if img != null:
			img.resize(960, 540, Image.INTERPOLATE_BILINEAR)
			img.save_jpg(out.path_join("f_%04d.jpg" % n), 0.88)
			n += 1


func _skipper() -> void:
	while true:
		await wait(0.4)
		if Cinematic.is_playing() and skipping:
			Cinematic.shared(self).skip()


func _run() -> void:
	how = arg("as", "good")
	out = arg("frames")
	every = arg("every", "0.5").to_float()
	skipping = arg("skip") != ""
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	ev = load("res://test_input/real_input.gd")
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	ranch.set("_interactive", true)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	player = ranch.get("player")
	rig = ranch.get("_rig")
	story = (ranch.get("_game_state") as Object).get("story")
	await wait(1.0)
	_film()
	_skipper()
	await call("_" + arg("do", "herd"))
	for a: StringName in _held:
		hold(a, false)
	print("SKY pictures %d, bad %d" % [n, fails])
	print("SKY_DONE")
	quit(fails)


## What its own script costs a frame: run from here, by the clock.
var _costs: PackedFloat32Array = []
func _cost(n_: Node) -> void:
	n_.set_process(false)
	var was := _has(n_)
	var t0 := Time.get_ticks_usec()
	n_.call("_process", root.get_process_delta_time())
	_costs.append((Time.get_ticks_usec() - t0) / 1000.0)
	if _costs[-1] > 6.0:
		print("SKY slow: %.1f ms at %s, state %s" % [_costs[-1], n_.get("left") if "left" in n_ else n_.get("t"), n_.get("state")])
		print("SKY slow, what it had: %s then %s" % [was, _has(n_)])


## What came or went in that frame says which lines ran.
func _has(n_: Node) -> Dictionary:
	var out := {"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT)}
	for k: String in ["state", "_next", "fed", "standing", "_cool"]:
		if k in n_:
			out[k] = n_.get(k)
	for k: String in ["herd", "_pies"]:
		if k in n_:
			out[k] = (n_.get(k) as Array).size()
	return out


func _say_costs() -> void:
	_costs.sort()
	var k := _costs.size()
	if k > 0:
		print("SKY its script, ms a frame: middle %.2f, 99 of 100 under %.2f, worst %.1f (%d frames)" % [_costs[k / 2], _costs[k * 99 / 100], _costs[k - 1], k])


func bits() -> int:
	return int((ranch.get("_economy") as Object).get("bits"))


# --- Appleloosa ---------------------------------------------------------------------------------------------

func _town() -> Node3D:
	var town: Node3D = ranch.call("appleloosa")
	town.set("force_open", true)
	town.call("tick", 0, 9)
	for f: String in ["apple_ticket", "apple_met", "apple_hats", "apple_weeds", "apple_photo", "apple_duel", "apple_tags", "apple_done", "apple_hers", "apple_lever", "apple_shine", "apple_names"]:
		story.call("set_flag", f)
	return town


func _ride() -> void:
	var town := _town()
	story.call("set_var", "herd_days", 0)
	await wait(2.5)
	town.call("_ride_out")
	var herd: Node3D = (town.get("story") as Node3D).get("herd")
	var most := 0
	while not Cinematic.is_playing():
		await process_frame
	while Cinematic.is_playing():
		await process_frame
		most = maxi(most, (herd.get("_beside") as Array).size())
	check(most == 11 or skipping, "%d ran beside the train" % most)
	await wait(2.0)
	check((herd.get("_beside") as Array).is_empty(), "and none is left on the line")
	check(bool(town.get("inside")), "she is in the town")


func _hay() -> void:
	var town := _town()
	await wait(2.0)
	town.call("show_for_probe")
	var tale: Node3D = town.get("story")
	tale.call("arrived")
	await wait(1.5)
	var hay: Node3D = tale.get("hay")
	check((hay.get("bales") as Array).size() == 9, "nine bales")
	ranch.call("_place_player", town.call("at", 10.0, 24.4, 0.2), -PI * 0.5)
	rig.call("reset_look", -PI * 0.5)
	await wait(3.0)
	check(not bool(hay.get("down")), "it sways and stands")
	var g := 0.0
	hold(&"move_forward", true)
	while not bool(hay.get("down")) and g < 12.0:
		await process_frame
		g += root.get_process_delta_time()
	await wait(0.2)
	hold(&"move_forward", false)
	check(bool(hay.get("down")), "touched, it comes down (%.1f s)" % g)
	await wait(7.0)
	for b: Node3D in hay.get("bales"):
		var o: Vector3 = b.global_position - (town.get("O") as Vector3)
		check(absf(o.y - float(town.call("h", o.x, o.z))) < 0.95 + 0.93, "a bale lies at %s" % o)
	check(int(story.call("get_var", "apple_hay", 0)) == 1, "counted")
	hold(&"move_back", true)
	await wait(1.5)
	hold(&"move_back", false)
	check(player.global_position.distance_to(town.call("at", 18.6, 24.4)) > 3.0, "and she can walk away")
	tale.call("arrived")
	await wait(1.0)
	check((hay.get("bales") as Array).size() == 10, "a bale higher the next time")


func _herd() -> void:
	var town := _town()
	var tale: Node3D = town.get("story")
	var herd: Node3D = tale.get("herd")
	if arg("again") != "":
		story.call("set_flag", "herd_done")
	story.call("set_var", "herd_days", arg("kind", "0").to_int() + (3 if arg("again") != "" else 0))
	await wait(2.0)
	town.call("show_for_probe")
	tale.call("arrived")
	await wait(1.5)
	var had := bits()
	ranch.call("_place_player", herd.call("at", 3.4, -13.0, 0.2), 0.0)
	rig.call("reset_look", 0.0)
	await wait(1.0)
	check(str(town.call("offer", player.global_position)) == "ring the dinner bell", "the bell answers: '%s'" % town.call("offer", player.global_position))
	await tap(&"interact")
	await wait(0.5)
	check(int(herd.get("state")) == 1, "it has begun")
	while int(herd.get("state")) == 1:
		await process_frame
	var t0 := Time.get_ticks_msec()
	var late := 0.0
	while int(herd.get("state")) in [2, 3]:
		await process_frame
		_cost(herd)
		if Cinematic.is_playing():
			continue
		late -= root.get_process_delta_time()
		var t := float(herd.get("t"))
		if how == "leave" and t > 14.0:
			break
		if how == "idle":
			continue
		if how == "bad":
			hold(&"move_left", fmod(t, 3.1) < 1.3)
			hold(&"move_right", fmod(t, 4.7) > 3.0)
			if fmod(t, 1.3) < 0.05:
				tap(&"interact")
			continue
		# The nearest who has not had one; to him, and when his face is up, E.
		var px := float(herd.get("px"))
		var goal := {}
		for b: Dictionary in herd.get("herd"):
			if b.state in ["run", "walk", "bellow", "back"] and b.kind != "heart" and float(b.z) < 34.0 and (goal.is_empty() or float(b.z) < float(goal.z)):
				goal = b
		if goal.is_empty():
			hold(&"move_left", false)
			hold(&"move_right", false)
			continue
		var dx := float(goal.x) - px
		hold(&"move_left", dx > 0.35)
		hold(&"move_right", dx < -0.35)
		var up := bool((herd.get_script() as GDScript).call("is_up", goal))
		if absf(dx) < 0.8 and up and late <= 0.0 and float(goal.z) < 26.0:
			late = 0.55
			tap(&"interact")
	hold(&"move_left", false)
	hold(&"move_right", false)
	herd.set_process(true)
	_say_costs()
	print("SKY played %.0f s, fed %d, bales %d, mouthfuls %d" % [(Time.get_ticks_msec() - t0) / 1000.0, herd.get("fed"), herd.get("standing"), herd.get("mouthfuls")])
	if how == "leave":
		town.call("_ride_home")
		while Cinematic.is_playing() or bool(town.get("inside")):
			await process_frame
		await wait(1.0)
	var guard := 0.0
	while int(herd.get("state")) != 0 and guard < 60.0:
		await process_frame
		guard += root.get_process_delta_time()
	check(int(herd.get("state")) == 0, "it is over")
	await wait(1.0)
	check(player.is_physics_processing(), "she can walk")
	check(rig.call("is_camera_current"), "her own lens is back")
	check(not bool(tale.get("_busy")), "the town is not busy")
	print("SKY bits %d, win %s, folk %s" % [bits() - had, story.call("has_flag", "herd_done"), (tale.get("_folk") as Array).map(func(f: Dictionary) -> bool: return f.has("off"))])
	if how == "good":
		check(int(herd.get("mouthfuls")) == 3, "the Chief has had his pie")
	if how != "leave":
		await wait(4.0)
		check(absf(float(town.get("hour")) - 0.92) < 0.03, "evening again: %.2f" % town.get("hour"))


# --- Cloudsdale ----------------------------------------------------------------------------------------------

func _ball() -> void:
	var city: Node3D = ranch.call("cloudsdale")
	var shift: Node3D = city.get("shift")
	var ball: Node3D = shift.get("ball")
	city.set("force_open", true)
	if arg("sent") != "":
		shift.call("set_val", ranch.get("DELIVERED_IDS_VAR"), ["rainbowdash", "berrypunch"])
	(ranch.get("_world") as Object).call("set_elapsed", 7 * 1200.0 + 200.0)
	for f: String in ["cloud_met", "cloud_snow", "cloud_storm", "cloud_wind", "cloud_done", "dash_done"] + (["cloud_ball_done"] if arg("again") != "" else []) + (["cloud_hers"] if arg("sent") == "" else []):
		story.call("set_flag", f)
	story.call("set_var", "cloud_poured", 1)
	await wait(3.0)
	var guard := 0.0
	while shift.get("_wait") == null and guard < 40.0:
		await process_frame
		guard += root.get_process_delta_time()
	check(shift.get("_wait") != null, "the cloud is in the field")
	var had := bits()
	skipping = true
	shift.call("_ride_up")
	while not bool(city.get("inside")):
		await process_frame
	while str(shift.get("mode")) == "" :
		await process_frame
	skipping = arg("skip") != ""
	if arg("again") != "":
		shift.set("mode", "home")
		shift.set("_busy", false)
		ranch.call("_place_player", city.call("at", ball.get("KICK") + Vector3(0, 0.2, 0)), 0.6)
		await wait(1.0)
		check(str(shift.call("offer", player.global_position)) == "kick the press", "the press answers: '%s'" % shift.call("offer", player.global_position))
		await tap(&"interact")
		await wait(0.3)
	check(int(ball.get("state")) > 0, "it has begun")
	while int(ball.get("state")) == 1:
		await process_frame
	if arg("left") != "":
		ball.set("left", arg("left").to_float())
	var next := 0.0
	while int(ball.get("state")) == 2:
		await process_frame
		_cost(ball)
		var left := float(ball.get("left"))
		if how == "leave" and left < 50.0:
			break
		if left < next or next == 0.0:
			next = left - 5.0
			print("SKY %4.0f s left: %s, %d on it, at %s" % [left, ball.call("size_text"), ball.get("took"), ball.get("at")])
		if how == "idle":
			continue
		if how == "bad":
			hold(&"move_forward", fmod(left, 5.0) > 0.7)
			hold(&"move_left", fmod(left, 7.0) > 5.0)
			rig.global_rotation.y += 0.004 * sin(left * 0.4)
			continue
		# The nearest thing that would stick; she turns her head to it and leans.
		var at: Vector3 = ball.get("at")
		var r := float(ball.get("r"))
		var goal := Vector3.INF
		var best := INF
		for th: Dictionary in ball.get("things"):
			if th.on or not bool((ball.get_script() as GDScript).call("sticks", th.kind, r)):
				continue
			var d := at.distance_to(th.p) - 3.0 * float(ball.get("NEEDS")[th.kind][1])
			if d < best:
				best = d
				goal = th.p
		if goal != Vector3.INF:
			var to := goal - at
			rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-to.x, -to.z), 0.06)
		hold(&"move_forward", goal != Vector3.INF)
	hold(&"move_forward", false)
	hold(&"move_left", false)
	ball.set_process(true)
	_say_costs()
	print("SKY rolled to %s, %d on it" % [ball.call("size_text"), ball.get("took")])
	if how == "leave":
		shift.call("_ride_down") if shift.get("_lift") != null else ball.call("home")
		await wait(3.0)
	guard = 0.0
	while int(ball.get("state")) != 0 and guard < 60.0:
		await process_frame
		guard += root.get_process_delta_time()
	check(int(ball.get("state")) == 0, "it is over")
	await wait(1.0)
	check(player.is_physics_processing(), "she can walk")
	check(rig.call("is_camera_current"), "her own lens is back")
	check(not bool(shift.get("_busy")), "nothing is busy")
	print("SKY bits %d, order %s, mode %s" % [bits() - had, story.call("get_var", "cloud_order", []), shift.get("mode")])
	check(((shift.get("_folk") as Array)[0].a as Node3D).global_position.distance_to(city.call("at", shift.get("FOLK")[0][2])) < 0.3, "the workers are back at work")
	if how == "leave":
		return
	skipping = true
	await wait(5.5)
	var lift: Node3D = shift.get("_lift")
	ranch.call("_place_player", lift.global_position + Vector3(0, 0.6, -3.4), 0.0)
	await wait(0.7)
	check(str(shift.call("offer", player.global_position)) == "ride home", "the way home: '%s'" % shift.call("offer", player.global_position))
	shift.call("_ride_down")
	while bool(city.get("inside")) or Cinematic.is_playing():
		await process_frame
	await wait(1.0)
	# And the morning after.
	(ranch.get("_world") as Object).call("set_elapsed", 8 * 1200.0 + 200.0)
	await wait(4.0)
	var relic: Node3D = ball.get("_relic")
	check(is_instance_valid(relic), "it lies in the west field")
	if is_instance_valid(relic):
		ranch.call("_place_player", relic.global_position + Vector3(7.0, 0.6, 14.0), 0.46)
		rig.call("reset_look", 0.46)
		await wait(8.0)
