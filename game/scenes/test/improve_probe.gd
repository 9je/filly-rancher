extends SceneTree
## THE MAYOR'S IMPROVEMENTS (world/improvements.gd), with the real keys: up to the easel, lift the flap, do the
## job the way somepony would who has not done it before, and look at what is left.
## [--pictures=<abs dir>] every place before and after, from the same spot: what tools/watercolor.py paints from.
##   -- --job=ball [--frames=<abs> --every=1] [--did=ball,press] [--first] [--quit_it]
## [--after] only what is left of the --did ones, from a few places.   Ends with IMP_DONE; "BAD" is a failure.
const Boot := preload("res://scenes/test/ps_boot.gd")
var ranch: Node
var player: CharacterBody3D
var imp: Node3D
var job: Node3D
var story: Object
var which := &"ball"
var held := {}
var worst := 0.0
var worst_at := 0.0
var slow := 0
var count := 0
var sum := 0.0
var late := {}


func _initialize() -> void:
	_run.call_deferred()


func arg(key: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a == "--" + key:
			return "1"
		if a.begins_with("--%s=" % key):
			return a.substr(key.length() + 3)
	return d


func bad(what: String) -> void:
	print("BAD ", what)


func _run() -> void:
	var all := arg("job", "ball").split(",", false)
	# [--late] all of them in one go, each from near its end.
	if arg("late") != "":
		all = PackedStringArray(["stack", "water", "press", "carpet", "saw"])
	which = StringName(all[0])
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	story = ranch.call("get_story")
	player = ranch.get("player")
	for f: String in ["has_scoop", "first_sight", "sight_done", "cab_intro", "cab_broken", "stray_met", "stray_told", "stray_down", "dash_met", "dash_raced", "dash_done", "permit_lake", "tour_done"]:
		story.call("set_flag", f)
	story.call("set_var", "stray_got", 7)
	story.call("set_var", "stray_day", 6)
	story.call("set_var", "reveal_route", "steward")
	story.call("set_var", "imp_from", 9)
	story.call("set_var", "delivered_ids", ["pinkiepie", "lyra", "carrottop"])
	if arg("first") == "":
		story.call("set_flag", "imp_seen")
	for d in arg("did").split(",", false):
		story.call("set_flag", "imp_" + d)
	(ranch.get("_world") as Object).call("set_elapsed", 10.0 * 1200.0 + 300.0)
	(ranch.get("_game_state") as Object).get("unlocks").append("permit_lake")
	ranch.call("_apply_permits")
	await wait(2.5)
	(load("res://scenes/test/frames.gd") as Script).call("on", self)
	(load("res://scenes/test/voice_watch.gd") as Script).call("on", self)
	imp = ranch.call("improvements")
	var w := 0.0
	while w < 20.0 and imp.get("_easel") == null:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await process_frame
		w += root.get_process_delta_time()
	if arg("pictures") != "":
		await _pictures(arg("pictures"))
		return _end()
	if arg("after") != "":
		await _after()
		return _end()
	if imp.get("_easel") == null:
		bad("no easel: on=%s from=%s day=%s free=%s" % [imp.call("on"), imp.call("num", "imp_from", -1), imp.get("day"), ranch.call("scene_free")])
		return _end()
	for k in all.size():
		which = StringName(all[k])
		if k > 0:
			# The next morning.
			story.call("set_var", "imp_day", -1)
			await wait(1.0)
		if not await _one():
			return _end()
		if Cinematic.is_playing():
			return _end()
	if arg("late") != "":
		await _views(&"carpet")
	_end()


func _one() -> bool:
	late = {}
	worst = 0.0
	slow = 0
	count = 0
	sum = 0.0
	job = (imp.get("jobs") as Dictionary).get(which)
	if job == null:
		bad("no job " + which)
		return false
	print("IMP lead=%s card=%s" % [imp.call("lead") != null, ranch.call("_story_lead_kind")])
	player.global_position = (imp.get("_spot") as Node3D).global_position + Vector3(0.6, 0.3, 0.3)
	_look((imp.get("_easel") as Node3D).global_position)
	await wait(1.2)
	var offer: String = imp.call("offer", player.global_position)
	var lost := 0.0
	while offer == "" and lost < 12.0:
		# Something else was on: past it, and back to the easel.
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await wait(0.5)
		lost += 0.5
		player.global_position = (imp.get("_spot") as Node3D).global_position + Vector3(0.6, 0.3, 0.3)
		await process_frame
		offer = imp.call("offer", player.global_position)
	print("IMP offer='%s'" % offer)
	if offer == "":
		bad("no offer: busy=%s playing=%s phase=%s at=%s spot=%s" % [imp.get("busy"), Cinematic.is_playing(), imp.get("phase"), player.global_position, (imp.get("_spot") as Node3D).global_position])
		return false
	await tap(&"interact")
	await until(func() -> bool: return bool(imp.get("_choosing")) and float(imp.get("_wait")) <= 0.0, 12.0, "the easel")
	await wait(3.5 if arg("first") != "" else 1.0)
	if arg("peek") != "":
		# Under every flap, and a cloud of dust by the easel.
		for k in 6:
			await tap(&"interact")
			await wait(1.1)
			await tap(&"move_right")
			await wait(0.6)
		Cinematic.shared(self).skip()
		await wait(1.0)
		await _views(&"carpet")
		return false
	var i := (imp.get("JOBS") as Array).find(which)
	var tries := 0
	while int(imp.get("_pick")) != i and tries < 8:
		await tap(&"move_right")
		await wait(0.35)
		tries += 1
	if int(imp.get("_pick")) != i:
		bad("cannot pick it")
		return false
	await wait(0.6)
	await tap(&"interact")
	await wait(1.4)
	await tap(&"interact")
	await until(func() -> bool: return int(job.get("state")) == 2, 25.0, "the start")
	var t0 := Time.get_ticks_msec()
	if arg("quit_it") != "":
		await wait(5.0)
		Cinematic.shared(self).skip()
		await until(func() -> bool: return not bool(imp.get("busy")), 10.0, "walking away")
		print("IMP walked away: done=%s day=%s sheds=%s" % [imp.call("did", which), imp.call("num", "imp_day", -1), imp.call("left_of", &"sheds") != null])
		if bool(imp.call("did", which)):
			bad("it is done all the same")
		await wait(1.0)
		return true
	if arg("late") != "":
		await wait(0.3)
		match which:
			&"press":
				job.set("_from", float(job.get("_from")) - 45.0)
			&"carpet":
				job.set("s", 19.0)
				for w: Dictionary in job.get("_who"):
					w["at"] = float(w.at) + 18.0
			&"water":
				job.set("n", 6)
	var tt := 0.0
	while int(job.get("state")) == 2 and not bool(job.get("done_")) and tt < 150.0:
		await process_frame
		var dt := root.get_process_delta_time()
		tt += dt
		count += 1
		sum += dt
		if dt > worst and count > 5:
			worst = dt
			worst_at = tt
		slow += int(dt > 0.0247)
		call("_bot_" + which, tt)
	for a: StringName in held.keys():
		hold(a, false)
	print("IMP ", which, " played %.1f s (%.1f by the clock), well=%.2f, frame worst %.1f ms at %.1f s mean %.1f, %d slow of %d" % [tt, (Time.get_ticks_msec() - t0) / 1000.0, job.get("well"), worst * 1000.0, worst_at, sum / maxi(count, 1) * 1000.0, slow, count])
	if tt >= 150.0:
		bad("never done")
	await until(func() -> bool: return not bool(imp.get("busy")), 40.0, "the end")
	if which == &"stack" and (story.call("get_var", "imp_stack_x", []) as Array).size() != 10:
		bad("not ten rings")
	print("IMP done=%s day=%s gray=%s" % [imp.call("did", which), imp.call("num", "imp_day", -1), imp.call("num", "gray_sent", 0)])
	if not bool(imp.call("did", which)):
		bad("not done")
	if bool(imp.call("today")):
		bad("two a day")
	await wait(3.0)
	return true


func _end() -> void:
	print("IMP_DONE")
	quit()


func _pictures(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var cam := Camera3D.new()
	cam.fov = 50.0
	root.add_child(cam)
	for when: String in ["now", "soon"]:
		for id: StringName in imp.get("JOBS"):
			var views: Array = (imp.get("jobs") as Dictionary)[id].call("views")
			if when == "soon":
				story.call("set_flag", "imp_" + id)
				await wait(1.5)
			for i in views.size():
				var v: Array = views[i]
				player.global_position = v[0] + (v[0] - v[1]).normalized() * 6.0
				cam.global_position = v[0]
				cam.look_at(v[1])
				cam.current = true
				await wait(1.2)
				for l: Node in root.find_children("*", "CanvasLayer", true, false):
					(l as CanvasLayer).visible = false
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/%s_%s_%d.jpg" % [dir, id, when, i], 0.92)


func _after() -> void:
	for d in arg("did").split(",", false):
		var l := imp.call("left_of", StringName(d)) as Node3D
		if l == null:
			bad("nothing left of " + d)
			continue
		await _views(StringName(d))


func _views(id: StringName) -> void:
	var cam := Camera3D.new()
	cam.fov = 55.0
	root.add_child(cam)
	for v: Array in (imp.get("jobs") as Dictionary)[id].call("views"):
		player.global_position = v[0] + (v[0] - v[1]).normalized() * 5.0
		cam.global_position = v[0]
		cam.look_at(v[1])
		cam.current = true
		await wait(2.0)


func wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await process_frame
		t += root.get_process_delta_time()


func until(f: Callable, most: float, what: String) -> void:
	var t := 0.0
	while t < most and not bool(f.call()):
		await process_frame
		t += root.get_process_delta_time()
	if t >= most:
		bad("waited too long for " + what)


func tap(a: StringName) -> void:
	Input.action_press(a)
	await process_frame
	await process_frame
	Input.action_release(a)
	await process_frame


func hold(a: StringName, on: bool) -> void:
	if bool(held.get(a, false)) == on:
		return
	held[a] = on
	if on:
		Input.action_press(a)
	else:
		Input.action_release(a)


## -1, 0 or 1 on two keys.
func lean(v: float, neg := &"move_left", pos := &"move_right") -> void:
	hold(neg, v < -0.1)
	hold(pos, v > 0.1)


func _look(at: Vector3) -> void:
	var d := at - player.global_position
	(player.get_node(^"CameraPivot/CameraRig") as Node).call("reset_look", atan2(-d.x, -d.z))


# --- how somepony plays each ---------------------------------------------------------------------------------

## Drives up, rocks it, a fifth of a second late; now and then lets it down.
func _bot_ball(t: float) -> void:
	var w: float = job.get("_w")
	if not late.has("q"):
		late["q"] = []
	var q: Array = late["q"]
	q.append(w)
	if q.size() < 12:
		return
	w = q.pop_front()
	var h: Array = job.get("houses")
	var turn: int = job.get("turn")
	if turn >= h.size():
		lean(0.0)
		return
	var to := float(h[turn].x) - float(h[turn].half) - 2.1 - float(job.get("crane_x"))
	lean(1.0 if to > 6.0 else (-signf(w) if absf(w) > 0.05 else 1.0))
	hold(&"interact", fmod(t, 7.0) > 6.8)


## On the beat, a hoof that is a little early or late; it falls for the first broom.
func _bot_press(_t: float) -> void:
	var beat: float = job.get("beat")
	var down := false
	for w: Dictionary in job.get("_who"):
		if float(w.gone) >= 0.0:
			continue
		if int(w.kind) == 1 and (float(w.at) != 15.0 or arg("kind") != ""):
			continue
		if int(w.kind) == 2:
			down = down or arg("spare") == "" and float(job.get("_small_t")) > 5.0
			continue
		var off := 0.09 * sin(float(w.at) * 5.0)
		if float(w.at) in [22.0, 39.0]:
			continue
		if beat > float(w.at) + off - 0.03 and beat < float(w.at) + off + 0.1:
			down = true
	hold(&"interact", down)


## Lets go when it is nearly over the top of the stack; now and then not nearly.
func _bot_stack(_t: float) -> void:
	var offs: Array = job.get("offs")
	var x: float = job.get("_x")
	var top := float(offs[-1]) if not offs.is_empty() else 0.0
	var aim: float = top + [0.05, -0.2, 0.25, 0.02, 1.4, 0.1, -0.3, 0.05][offs.size() % 8] * (1.0 if int(job.get("_lost")) == 0 or offs.size() != 4 else 0.1)
	hold(&"interact", float(job.get("_fall")) < 0.0 and float(job.get("_wait")) <= 0.0 and absf(x - aim) < 0.12)


## Holds, and lets go a little early or late; forgets one altogether.
func _bot_water(_t: float) -> void:
	var n: int = job.get("n")
	var want := float(job.get("_line")) + 0.05 * sin(n * 2.3) - 0.03
	if n == 3:
		want = 2.0
	hold(&"interact", float(job.get("_moving")) <= 0.0 and float(job.get("fill")) < want and n < 14)


## Pushes; stamps when somepony is near enough, but forgets the second one.
func _bot_carpet(_t: float) -> void:
	hold(&"move_right", true)
	var near := 99.0
	for w: Dictionary in job.get("_who"):
		if float(w.flat) < 0.0:
			near = minf(near, float(w.at) - float(job.get("s")))
	var asleep := int(job.get("_flat_n")) == 1 and int(job.get("_thrown")) == 0
	hold(&"interact", near < 1.7 and not asleep and Engine.get_process_frames() % 24 < 4)


## Drives at the nearest one still up, wobbling; backs off when it is stuck.
func _bot_saw(t: float) -> void:
	var at: Vector2 = job.get("at")
	var yaw: float = job.get("yaw")
	var best := Vector2.INF
	for e: Dictionary in job.get("trees"):
		if e.up and at.distance_to(e.at) < at.distance_to(best):
			best = e.at
	if best == Vector2.INF:
		lean(0.0)
		hold(&"move_forward", false)
		return
	if not late.has("p") or t - float(late.pt) > 2.5:
		late["stuck"] = late.has("p") and at.distance_to(late.p) < 0.5
		late["p"] = at
		late["pt"] = t
	var d := best - at
	var off := wrapf(atan2(-d.x, -d.y) - yaw + 0.12 * sin(t * 1.7), -PI, PI)
	lean(-off if absf(off) > 0.1 else 0.0)
	hold(&"move_forward", not bool(late.get("stuck", false)) and absf(off) < 1.2)
	# Whoever looks on has their hooves on the grass.
	for n: Variant in [job.get("mayor"), job.get("_friend")]:
		if is_instance_valid(n) and n is Node3D:
			var up: float = (n as Node3D).global_position.y - float(job.call("ground", (n as Node3D).global_position.x, (n as Node3D).global_position.z))
			if up > 0.4:
				bad("%s %.1f m over the ground" % [(n as Node3D).name, up])
	hold(&"move_back", bool(late.get("stuck", false)))
