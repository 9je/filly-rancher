extends "res://scenes/test/pinkies_probe.gd"
## THE MAGIC DUEL (world/magic_duel.gd) on the real ranch with the real keys, by somepony whose hooves are late.
##   -- [--frames=<abs dir> --every=0.5] [--idle] [--skip=S] [--sent=id,id] [--late=0.16] [--from=spells|haul|tricks|end (cuts what is before)] [--after]
##   [--seen]   rays from the lens to you, to Trixie and to what you have to reach: BAD if a thing of the set stands in the way
## DUEL .. lines, then DUEL_DONE; "BAD" is a failure.

var _pressed := 0.0
var _hid := {}
var _looks := 0


func _run() -> void:
	seed(7)
	if arg("frames") != "":
		DirAccess.make_dir_recursive_absolute(arg("frames"))
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	story = ranch.call("get_story")
	player = ranch.get("player")
	for f: String in ["has_scoop", "first_sight", "sight_done", "cab_intro", "cab_broken", "stray_met", "stray_told", "stray_down", "tour_done", "imp_seen",
			"lz_met", "lz_done", "saw_met", "saw_done", "rec_met", "rec_done", "ursa_boast", "ursa_done", "ursa_seen", "swarm_met", "swarm_done", "mail_met", "mail_done",
			"dash_met", "dash_done", "burp_met", "burp_done", "wind_met", "wind_done", "boom_met", "boom_done", "pk_met", "pk_done", "cider_met", "cider_done"]:
		story.call("set_flag", f)
	story.call("set_var", "pump_day", 2)
	for id: String in arg("sent").split(",", false):
		_send(id)
	s = ranch.call("magic_duel")
	p = s.get("dp")
	(ranch.get("_world") as Object).call("set_elapsed", 15 * 1200.0 + 330.0)
	var spot: Vector2 = s.STANDS
	go_to(spot, Vector2(3, 30))
	var t := 0.0
	var slow := 0
	while t < 60.0:
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		await frame()
		var c := Time.get_ticks_usec()
		s.call("tick", s.get("_phase"), s.get("_day"))
		var one := Time.get_ticks_usec() - c
		slow = maxi(slow, one)
		if one > 6000:
			print("DUEL a turn of %.1f ms at %.1f s: build %s who %d" % [one / 1000.0, t, s.get("_build"), (s.get("_who") as Dictionary).size()])
		t += root.get_process_delta_time()
		if s.get("state") == s.WAIT and int(s.get("_build")) >= 4 or t > 8.0 and bool(s.call("sent_off")):
			break
	print("DUEL laid after %.1f s, the longest turn %.1f ms, state %s, calendar %s, tricks %d" % [t, slow / 1000.0, s.get("state"), story.call("get_var", "cal_magic_duel", -1), (p.get("tricks") as Array).size()])
	if bool(s.call("sent_off")):
		if s.get("state") != s.CLOSED:
			bad("it came, and she was sent")
		print("DUEL not today")
		print("DUEL_DONE")
		quit(0)
		return
	if s.get("state") != s.WAIT or int(s.get("_build")) < 4:
		bad("not there: phase %s open %s who %s waits %s made %s" % [s.get("_phase"), s.call("_open"), s.get("_who"), p.get("waits"), p.get("_made")])
		quit(1)
		return
	await wait(2.0)
	go_to(spot, Vector2(3, 8))
	t = 0.0
	while not Cinematic.is_playing() and t < 25.0:
		await frame()
		t += root.get_process_delta_time()
	if not Cinematic.is_playing():
		bad("no film: free %s" % s.call("_free"))
		quit(1)
		return
	await big_film()
	t = 0.0
	while s.get("state") == s.BUSY and t < 5.0:
		await frame()
		t += root.get_process_delta_time()
	await wait(1.5)
	print("DUEL out: state %s, done %s, you at %s, size %s, visuals %s, visible %s" % [s.get("state"), s.call("done"), player.global_position, player.scale, (player.get_node(^"Visuals") as Node3D).position, player.visible])
	if not bool(s.call("done")) or not player.visible or not player.scale.is_equal_approx(Vector3.ONE):
		bad("not over")
	if p.is_processing():
		bad("something is left running")
	Input.action_press(&"move_forward")
	var from := player.global_position
	await wait(1.6)
	Input.action_release(&"move_forward")
	if from.distance_to(player.global_position) < 1.0:
		bad("your legs are not your own again")
	if arg("after") != "":
		for id: String in ["", "bonbon", "lyra", "minuette", "caramel", "berrypunch", "carrottop"]:
			if id != "":
				_send(id)
			go_to(s.POST, Vector2(4.5, 3.5))
			look_to(s.POST)
			await wait(2.0)
			print("DUEL the post: %s, full %.2f" % [is_instance_valid(s.get("_post")), s.call("fullness")])
			if not is_instance_valid(s.get("_post")):
				bad("no post")
	for k: String in _big:
		var l: Array = _big[k]
		l.sort()
		print("DUEL how large, %s: %.0f %% of the height (%.0f to %.0f)" % [k, l[l.size() / 2], l[0], l[-1]])
	for k: String in _hid:
		print("DUEL in the way: %s, %d of %d looks" % [k, _hid[k], _looks])
		if _hid[k] > _looks * 0.04:
			bad("%s hides it" % k)
	print("DUEL_DONE")
	quit(0)


func look_to(at: Vector2) -> void:
	var d := at - Vector2(player.global_position.x, player.global_position.z)
	(player.get_node(^"CameraPivot/CameraRig") as Node).call("reset_look", atan2(-d.x, -d.y))


func big_film() -> void:
	var cin := Cinematic.shared(self)
	var began := _t
	var part := -1.0
	var said := ""
	var which := 0
	while Cinematic.is_playing() and _t - began < 420.0:
		await frame()
		if arg("skip") != "" and _t - began > float(arg("skip")):
			cin.skip()
			await frame()
			break
		var words: String = (cin.get("_caption") as Label).text if cin.get("_caption") is Label else ""
		if words != said:
			said = words
			print("DUEL %5.1f  %s" % [_t - began, words])
		var now: int = p.get("part")
		if now != which and (now == 0 or not bool(p.get("over"))):
			if part >= 0.0:
				_told(which, part)
				part = -1.0
				let_go()
			which = now
			if now != 0:
				part = _t
				_us.clear()
				print("DUEL %5.1f  you play %d" % [_t - began, now])
		if now != 0 and bool(p.get("over")) and part >= 0.0:
			_told(which, part)
			part = -1.0
			let_go()
			which = -1
		if now != 0 and not bool(p.get("over")):
			if part < 0.0:
				part = _t
				which = now
				_us.clear()
				print("DUEL %5.1f  you play %d" % [_t - began, now])
			_us.append(int(p.get("us")))
			if arg("seen") != "" and Engine.get_process_frames() % 8 == 0:
				_look()
			if arg("idle") == "":
				match now:
					1:
						_play_spells()
					2:
						_play_haul()
					3:
						_play_trick()
	let_go()
	print("DUEL the film took %.1f s" % (_t - began))
	if Cinematic.is_playing():
		await wait(3.0)
		if Cinematic.is_playing():
			bad("it does not end")


func _told(which: int, part: float) -> void:
	if _us.is_empty():
		_us.append(0)
	_us.sort()
	print("DUEL part %d: %.1f s, a turn %.2f ms, the longest %.2f; answered %s missed %s round %s | cracks %s tonks %s | seen %s tries %s done %s" % [which, _t - part, _us[_us.size() / 2] / 1000.0, _us[-1] / 1000.0,
		p.get("answered"), p.get("missed"), p.get("round_"), p.get("cracks"), p.get("tonks"), p.get("seen"), p.get("tries"), p.get("done_tricks")])


func _to(at: Vector2, near := 0.35) -> void:
	var d := at - (p.get("_p") as Vector2)
	steer(Vector2(d.x, -d.y) if d.length() > near else Vector2.ZERO, near)


## To where it comes down; and E when it does, a little late or a little early.
func _play_spells() -> void:
	var you: Vector2 = p.get("_p")
	var press := false
	if int(p.get("_st")) == p.OUT:
		_to(p.get("_to"))
		var left: float = float(p.get("_fly")) - float(p.get("_bt"))
		press = left < 0.24 and you.distance_to(p.get("_to")) < 1.7
	else:
		_to(Vector2(-70.0, -19.8), 1.0)
	var th: Dictionary = p.get("_thrown")
	if not th.is_empty() and (th.at as Vector2).distance_to(you) < 1.6 and int(p.get("_st")) != p.OUT:
		_to(you + (you - (th.at as Vector2) + Vector2(0.01, 0)).normalized() * 3.0)
	hold(&"jump", not th.is_empty() and (th.at as Vector2).distance_to(you) < 1.6 and float(th.t) > 1.13)
	hold(&"interact", press)


## Away from the glass, then at it, and off to the side at the last.
var _leg := 0
var turn_at := 3.0

func _play_haul() -> void:
	var you: Vector2 = p.get("_p")
	var goal: Vector2 = p.call("_wall", p.THIN[mini(int(p.get("cracks")), 2)])
	turn_at = float(arg("turn")) if arg("turn") != "" else 4.0
	var side := 1.0 if goal.y < -17.0 else -1.0
	var far := goal + Vector2(12.0, 0.6 * side)
	match _leg:
		0:
			_to(far, 1.0)
			if you.distance_to(far) < 1.6:
				_leg = 1
		1:
			_to(goal + Vector2(2.6, 0))
			if you.x < goal.x + turn_at:
				_leg = 2
				_pressed = 0.0
		2:
			_to(you + Vector2(0, 3.0 * side))
			_pressed += root.get_process_delta_time()
			if _pressed > 1.1:
				_leg = 0


## One thing after another: the nearest that is not where it belongs.
func _play_trick() -> void:
	if not bool(p.get("_in_smoke")):
		steer(Vector2.ZERO)
		return
	var you: Vector2 = p.get("_p")
	var carry: Array = p.get("_carry")
	var all: Array = p.get("_errands")
	var goal := Vector2.INF
	var left := all.filter(func(e: Dictionary) -> bool: return not e.done and not carry.has(e))
	if not carry.is_empty() and (carry[0].n is StageActor or left.is_empty()):
		goal = p.place(carry[0].to)
	else:
		var best := INF
		for e: Dictionary in left:
			var at := Vector2(e.n.global_position.x, e.n.global_position.z)
			if at.distance_to(you) < best:
				best = at.distance_to(you)
				goal = at
	if goal == Vector2.INF:
		var a: Vector2 = p.place(0)
		var b: Vector2 = p.place(1)
		goal = a if you.distance_to(a) < you.distance_to(b) else b
	# (Round the end of a screen, not through it: nothing here is solid, but a pony would.)
	_to(goal, 0.3)


## From the lens to what you have to see.
var _big := {}

func _look() -> void:
	var cam := root.get_camera_3d()
	if cam == null:
		return
	_looks += 1
	var set_: Node = p.get("_set")
	var you := player.global_position + Vector3(0, 1.0, 0)
	# How large you and she are: a share of the picture's height, hoof to ear.
	for who: Array in [["you", player], ["Trixie", p.get("trixie")]]:
		var n3 := who[1] as Node3D
		var px := cam.unproject_position(n3.global_position).distance_to(cam.unproject_position(n3.global_position + Vector3(0, 2.1, 0)))
		var key_ := "part %d, %s" % [p.get("part"), who[0]]
		if not _big.has(key_):
			_big[key_] = []
		(_big[key_] as Array).append(100.0 * px / root.get_visible_rect().size.y)
	var at := {"you": you}
	at["Trixie"] = (p.get("trixie") as Node3D).global_position + Vector3(0, 1.4, 0)
	if int(p.get("part")) == 1:
		at["Trixie"] = (p.get("trixie") as Node3D).global_position + Vector3(0, 1.4, 0)
		at["the ball"] = (p.get("_ball_n") as Node3D).global_position
	for what: String in at:
		var pt: Vector3 = at[what]
		if cam.is_position_behind(pt) or not Rect2(Vector2.ZERO, root.get_visible_rect().size).has_point(cam.unproject_position(pt)):
			_hid["%s out of the picture" % what] = int(_hid.get("%s out of the picture" % what, 0)) + 1
			continue
		var from := cam.global_position
		# What is solid in the valley, and what the scene itself put there.
		var ray := PhysicsRayQueryParameters3D.create(from, pt)
		ray.collision_mask = 0x7fffffff
		ray.exclude = [player.get_rid()]
		var hit := (ranch as Node3D).get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty() and (hit.position as Vector3).distance_to(pt) > 1.6 and (hit.position as Vector3).distance_to(from) > 0.5:
			var k := "%s before %s" % [(hit.collider as Node).get_path().get_concatenated_names().right(46), what]
			_hid[k] = int(_hid.get(k, 0)) + 1
		for n: Node3D in (p.get("screens") as Array) + ([p.get("chariot")] if int(p.get("part")) == 1 else []):
			if not n.visible or int(p.get("part")) == 2:
				continue
			for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				var inv := mi.global_transform.affine_inverse()
				if mi.get_aabb().intersects_segment(inv * from, inv * pt):
					var k := "%s before %s" % [mi.name, what]
					_hid[k] = int(_hid.get(k, 0)) + 1
	assert(set_ != null)
