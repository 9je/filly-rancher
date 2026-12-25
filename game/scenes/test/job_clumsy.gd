extends SceneTree
## THE SIX JOBS OF SPIKE'S PLAN, BY SOMEBODY WHO HAS NEVER PLAYED THEM (human_player.gd's hands: late, a little off,
## now and then plain wrong, and told nothing but what the game shows). How long, and how many falls.
##   godot --headless --fixed-fps 60 ... -- --job=key|hole|lantern|cake|cello|cloud [--skill=new] [--seed=1] [--sent=id]   JBC_DONE
const SKILLS := preload("res://scenes/test/human_player.gd").SKILLS
const HOUR := {"key": 670.0, "cloud": 670.0, "hole": 800.0, "lantern": 800.0, "cake": 300.0, "cello": 300.0}
const NEEDS := {"key": [], "cloud": ["key"], "hole": ["key"], "lantern": ["key", "hole"], "cake": ["key"], "cello": ["key", "cake"]}
const MOVES: Array[StringName] = [&"move_forward", &"move_left", &"move_right", &"sneak", &"interact"]
var job: Node3D
var ranch: Node
var player: CharacterBody3D
var what := "key"
var k: Dictionary = SKILLS[&"new"]
var rng := RandomNumberGenerator.new()
var now := 0.0
var _said := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var sent: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			what = a.substr(6)
		elif a.begins_with("--skill="):
			k = SKILLS[StringName(a.substr(8))]
		elif a.begins_with("--seed="):
			rng.seed = int(a.substr(7))
		elif a.begins_with("--sent="):
			sent = Array(a.substr(7).split(",", false))
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	var story: Object = ranch.get("_game_state").get("story")
	player = ranch.get("player")
	story.call("set_var", "reveal_route", "heist")
	for f: String in ["has_scoop", "first_sight", "heist_seen", "heist_jar", "rec_met", "rec_done", "cab_intro", "cab_broken"]:
		story.call("set_flag", f)
	for f: String in NEEDS[what]:
		story.call("set_flag", "heist_" + f)
	story.call("set_var", "cab_items", 3)
	story.call("set_var", "heist_day", 6)
	story.call("set_var", "delivered_ids", sent)
	(ranch.get("_world") as Object).call("set_elapsed", 7.0 * 1200.0 + float(HOUR[what]))
	for i in 120:
		await process_frame
	if what == "key":
		player.global_position = (ranch.call("vanishing_cabinet") as Node3D).call("_p", Vector2(0.6, 16.0), 0.3)
	while now < 25.0 and (job == null or int(job.get("state")) == 0):
		await _tick()
		job = (ranch.call("heist_board") as Node3D).get(what + "_job")
	if job == null or int(job.get("state")) != 1 and what != "key":
		print("BAD JBC %s never opened" % what)
		quit()
		return
	now = 0.0
	var at := job.call("spot") as Vector3
	if what != "key":
		player.global_position = ranch.call("_ground_point", at + Vector3(1.0, 0, 1.4)) + Vector3(0, 0.2, 0)
		await _tick()
		if str(job.call("offer", player.global_position)) == "":
			player.global_position = ranch.call("_ground_point", at + ((job.call("_out") as Vector3) * 1.9 if job.has_method("_out") else Vector3(0.2, 0, 2.0))) + Vector3(0, 0.2, 0)
			await _tick()
		if str(job.call("offer", player.global_position)) == "" and what == "cello":
			player.global_position = (job.call("_g", Vector3(0.2, 0, 3.4)) as Vector3) + Vector3(0, 0.3, 0)
		print("JBC offer '%s'" % job.call("offer", player.global_position))
		job.call("use")
	await call("_" + what)
	_let_go()
	var t := now
	while not bool(story.call("has_flag", "heist_" + what)) and now < t + 40.0:
		await _tick()
	print("%sJBC %s seed=%d sent=%s done=%s %.0f s falls=%s" % ["" if story.call("has_flag", "heist_" + what) else "BAD ", what, rng.seed, sent, story.call("has_flag", "heist_" + what), t, job.get("falls")])
	print("JBC_DONE")
	quit()


## A frame of it; films are watched by nopony here.
func _tick() -> void:
	await physics_frame
	now += root.get_physics_process_delta_time()
	if job != null and int(now) / 20 > _said:
		_said = int(now) / 20
		print("JBC %.0f s: state=%s falls=%s, %.1f m from it" % [now, job.get("state"), job.get("falls"), player.global_position.distance_to(job.call("spot"))])
		if int(job.get("state")) == 1:
			var c := player.get_last_slide_collision()
			var sp := player.get_world_3d().direct_space_state
			var fw := PhysicsRayQueryParameters3D.create(player.global_position + Vector3(0, 0.5, 0), job.call("spot") + Vector3(0, 0.5, 0), 0xffffffff, [player.get_rid()])
			var hit := sp.intersect_ray(fw)
			print("JBC at %s slides on %s, before it %s" % [player.global_position, (c.get_collider() as Node).get_path() if c != null else "", (hit.collider as Node).get_path() if not hit.is_empty() else ""])
			print("JBC waits: free=%s talking=%s menu_free=%s story=%s film=%s frozen=%s" % [ranch.call("scene_free"), ranch.get("people").call("is_talking"), ranch.call("_no_other_menu_open"), ranch.call("mid_story"), Cinematic.is_playing(), player.process_mode])
	if Cinematic.is_playing() and not job_is_film():
		Cinematic.shared(self).skip()


func job_is_film() -> bool:
	return job != null and what in ["lantern", "cake", "cello", "cloud"] and int(job.get("state")) in [2, 3]


func _press(a: StringName, on := true) -> void:
	if on:
		Input.action_press(a)
	else:
		Input.action_release(a)


func _tap(a: StringName) -> void:
	Input.action_press(a)
	await _tick()
	await _tick()
	Input.action_release(a)
	await _tick()


func _let_go() -> void:
	for a in MOVES:
		Input.action_release(a)


## Late, and not always as late.
func _late() -> float:
	return float(k.react) * rng.randf_range(0.7, 1.5)


func _wait(secs: float) -> void:
	var t := now + secs
	while now < t:
		await _tick()


func _head(to: Vector3) -> float:
	var d := (to - player.global_position) * Vector3(1, 0, 1)
	(player.get_node(^"CameraPivot/CameraRig") as Node).call("reset_look", atan2(-d.x, -d.z) + 0.15 * sin(now * 1.7))
	return d.length()


# --- each of them -------------------------------------------------------------------------------------

## Runs up at first; tiptoes once told. Stops when she turns, late. Knows nothing of the hedge.
func _key() -> void:
	var knows := 0.0
	var was := -1
	var since := 0.0
	var late := _late()
	var falls := 0
	var way: Array[Vector2] = [Vector2(0.5, 9.2), Vector2(0.5, 6.4), Vector2(0.75, 5.45)]
	var leg := 0
	while now < 300.0 and int(job.get("state")) != 7:
		var st: int = job.get("state")
		if st != was:
			was = st
			since = 0.0
			late = _late()
		since += 1.0 / 60.0
		if int(job.get("falls")) > falls:
			falls = job.get("falls")
			leg = 0
			knows += 1.0
		var go := st == 1 or st == 2 and since > late or st in [3, 4] and since < late and was != 4
		if st == 1:
			leg = 0
		if _head((ranch.call("vanishing_cabinet") as Node3D).call("_p", way[leg])) < 0.4:
			leg = mini(leg + 1, 2)
		_press(&"move_forward", go)
		_press(&"sneak", go and knows > 0.0)
		if st in [2, 3] and str(job.call("offer", player.global_position)) != "":
			await _wait(_late() * 0.6)
			# Sees her already looking round: thinks better of it, mostly.
			if int(job.get("state")) == 2 or rng.randf() < float(k.wrong):
				_let_go()
				(ranch.call("heist_board") as Node3D).call("use")
				await _wait(1.6)
		await _tick()


## Knocks on all three, kicks the one it thinks, whenever; once told of the thump, with it.
func _hole() -> void:
	var hint := false
	var n := 0
	while int(job.get("state")) != 3 and now < 30.0:
		await _tick()
	while now < 400.0 and int(job.get("state")) != 4 and int(job.get("through")) < 5:
		var i: int = job.get("through")
		var right: int = load("res://world/job_hole.gd").best(i)
		var kicks := 0
		for s in [0, 1, 2]:
			if not await _to_stone(i, s):
				break
			await _tap_use()
			await _wait(0.6)
		var pick := right if rng.randf() > float(k.wrong) else rng.randi() % 3
		while int(job.get("through")) == i and int(job.get("state")) != 4 and kicks < 8 and now < 400.0:
			if not await _to_stone(i, pick):
				continue
			if str(job.call("offer", player.global_position)) == "knock":
				await _tap_use()
				await _wait(0.4)
				continue
			if hint:
				# On the next thump, by ear: somewhere about it.
				while fposmod(float(job.get("_t")), 2.8) > 0.1:
					await _tick()
				await _wait(maxf(0.0, _late() * 0.7 - 0.05))
			else:
				await _wait(rng.randf_range(0.1, 1.2))
			var loud := not bool(job.call("covered"))
			await _tap_use()
			kicks += 1
			n += 1
			await _wait(0.6)
			if loud:
				hint = true
			if int(job.get("through")) == i and pick != right:
				pick = right if rng.randf() > float(k.wrong) else rng.randi() % 3
				if n % 3 == 2:
					break
	print("JBC hole through=%s kicks=%d state=%s" % [job.get("through"), n, job.get("state")])


func _tap_use() -> void:
	job.call("use")
	await _tick()


func _to_stone(i: int, s: int) -> bool:
	var t := now
	while now < t + 14.0 and int(job.get("through")) == i and int(job.get("state")) != 4:
		if int(job.get("state")) != 3:
			_press(&"move_forward", false)
			await _tick()
			continue
		var beam := job.get("_beam") as Node3D
		var to: Vector3 = job.call("_p", [-1.95, 0.0, 1.95][s], 0.0, 5.2 * (i + 1) - 1.25)
		if beam != null:
			# Away from the light, when it has seen it.
			if float(job.get("_beam_t")) < float(k.react):
				_press(&"move_forward", false)
				await _tick()
				continue
			var away := (player.global_position - beam.global_position) * Vector3(1, 0, 1)
			if away.length() > 2.0:
				_press(&"move_forward", false)
				await _tick()
				continue
			to = player.global_position + away.normalized() * 2.0
			t += 1.0 / 60.0
		if _head(to) < 0.4 and beam == null:
			_press(&"move_forward", false)
			return true
		_press(&"move_forward")
		await _tick()
	_press(&"move_forward", false)
	return false


## Steers for whoever is ahead, late; drops when the mark goes green, late.
func _lantern() -> void:
	while int(job.get("state")) < 3 and now < 30.0:
		await _tick()
	if bool(job.get("alone")):
		await _on_hoof()
		return
	var guards: Array = job.get("guards")
	var err := 0.0
	var think := 0.0
	var seen := 0.0
	while int(job.get("state")) == 3 and now < 400.0:
		think -= 1.0 / 60.0
		if think <= 0.0:
			think = _late()
			var a: float = job.get("_a")
			var h: Node3D = job.call("_house")
			var gap := 99.0
			var off := 0.0
			for g: Dictionary in guards:
				if g.stamped:
					continue
				var d: Vector3 = (g.node as Node3D).global_position - h.global_position
				var at := Vector2(d.dot(h.global_basis.x.normalized()), d.dot(h.global_basis.z.normalized()))
				var s := fposmod(atan2(at.y / 12.2, at.x / 14.0) - a - 0.45, TAU)
				if s < gap:
					gap = s
					off = -6.0
					while off < 5.2 and Vector2(at.x / (14.0 + off), at.y / (12.2 + off)).length() > 1.0:
						off += 0.2
			err = off - float(job.get("_off")) + rng.randf_range(-0.8, 0.8)
			if rng.randf() < float(k.wrong) * 0.5:
				err = -err
		_press(&"move_right", absf(err) > 0.6 and err * float(job.get("side")) > 0.0)
		_press(&"move_left", absf(err) > 0.6 and err * float(job.get("side")) < 0.0)
		seen = seen + 1.0 / 60.0 if int(job.get("under")) >= 0 else 0.0
		if seen > float(k.react) * 0.6 or rng.randf() < 0.0015:
			seen = 0.0
			await _tap(&"interact")
		await _tick()


## Up behind each of them.
func _on_hoof() -> void:
	var guards: Array = job.get("guards")
	while now < 500.0 and int(job.get("state")) != 5 and int(job.call("stamped")) < guards.size():
		var best: Dictionary = {}
		var d := INF
		for g: Dictionary in guards:
			if not g.stamped and player.global_position.distance_to((g.node as Node3D).global_position) < d:
				d = player.global_position.distance_to((g.node as Node3D).global_position)
				best = g
		if best.is_empty():
			break
		var n := best.node as Node3D
		var to := n.global_position + n.global_basis.z.normalized() * 0.9
		# Waits for his back.
		var front := (player.global_position - n.global_position).normalized().dot(-n.global_basis.z.normalized()) > 0.2
		var close := d < 8.0
		var stands := float(best.speed) <= 0.0
		if front and close and not stands:
			# Out of his way, and round him.
			var side := n.global_basis.x.normalized()
			side *= 1.0 if side.dot(player.global_position - n.global_position) > 0.0 else -1.0
			to = n.global_position + side * 7.0 + n.global_basis.z.normalized() * 3.0
		var by := _round_the_house(to)
		_head(by)
		_press(&"move_forward", int(job.get("state")) == 4)
		_press(&"sneak", close and not front)
		if str(job.call("offer", player.global_position)) != "":
			await _wait(_late() * 0.6)
			job.call("use")
			print("JBC still without: ", range(guards.size()).filter(func(i: int) -> bool: return not guards[i].stamped))
			print("JBC %d stamped after %.0f s, %s falls" % [job.call("stamped"), now, job.get("falls")])
		await _tick()


## Not through it: by the corner that is on the way.
func _round_the_house(to: Vector3) -> Vector3:
	var h: Transform3D = (job.call("_house") as Node3D).global_transform.orthonormalized()
	var a := h.affine_inverse() * player.global_position
	var b := h.affine_inverse() * to
	var through := false
	for i in 21:
		var p := a.lerp(b, i / 20.0)
		through = through or absf(p.x) < 8.0 and absf(p.z) < 5.0
	if not through:
		return to
	var side := 11.0 if a.x > 0.0 else -11.0
	return h * Vector3(side, a.y, 7.0 * signf(a.z) if absf(a.x) < 8.5 else 7.0 * signf(b.z))


func _cake() -> void:
	while int(job.get("state")) != 3 and now < 30.0:
		await _tick()
	while int(job.get("state")) == 3 and not bool(job.get("_over")) and now < 200.0:
		if job.get("_hung") == null:
			await _tick()
			continue
		await _wait(_late())
		var mid := (float(job.get("top_from")) + float(job.get("top_wide")) * 0.5) * 0.2
		var was: float = job.get("_x")
		var hung: Variant = job.get("_hung")
		while job.get("_hung") == hung and hung != null and int(job.get("state")) == 3:
			await _tick()
			var x: float = job.get("_x")
			if (was - mid) * (x - mid) <= 0.0:
				break
			was = x
		await _wait(maxf(0.0, rng.randfn(0.05, float(k.slip))))
		await _tap(&"interact")
	print("JBC cake layers=%s slices=%s" % [job.get("layers"), job.get("slices")])


func _cello() -> void:
	while int(job.get("state")) != 3 and now < 40.0:
		await _tick()
	var notes: Array = (load("res://world/job_cello.gd") as Script).get("NOTES")
	var i := 0
	var off := 0.0
	var lane := 1
	while int(job.get("state")) == 3 and now < 300.0:
		var t: float = job.get("_t")
		if t < 1.0:
			i = 0
		while i < notes.size() and float(notes[i][0]) + off < t - 0.25:
			i += 1
		if i < notes.size():
			if t > float(notes[i][0]) - 1.7 + float(k.react) and lane != int(notes[i][1]) and (i == 0 or t > float(notes[i - 1][0]) + 0.12):
				lane = int(notes[i][1])
				while int(job.get("lane")) != lane and int(job.get("state")) == 3:
					await _tap(&"move_left" if lane < int(job.get("lane")) else &"move_right")
			if t >= float(notes[i][0]) + off:
				await _tap(&"interact")
				i += 1
				off = rng.randfn(0.03, float(k.slip))
				if rng.randf() < float(k.wrong) * 0.3:
					off -= 0.4
		await _tick()
	print("JBC cello hits=%s loud=%s" % [job.get("hits"), job.get("loud")])


## Holds W; lets go when he turns round, late. Has to be caught once to know.
func _cloud() -> void:
	while int(job.get("state")) != 3 and now < 40.0:
		await _tick()
	var was := 0
	var since := 9.0
	var late := 0.3
	while int(job.get("state")) == 3 and now < 300.0:
		var he: int = job.get("guard_is")
		if (he == 0) != (was == 0):
			since = 0.0
			late = _late()
		was = he
		since += 1.0 / 60.0
		var knows := int(job.get("strikes")) + int(job.get("falls")) > 0
		_press(&"move_forward", not knows or (since > late if he == 0 else since < late))
		await _tick()
