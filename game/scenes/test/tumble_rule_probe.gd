extends SceneTree
## TUMBLE AS THE OWNER MET HER (docs/REPEATS.md 3), by real keys in the real ranch, with the watch on: WATCH_BAD lines are the
## verdict.   -s res://scenes/test/tumble_rule_probe.gd -- [--cases=hop,run,talk,news,scene,tunnel,doors] [--secs=40]
##   hop, run   across the valley, by autohop and at a gallop, from six places, turning, with stops
##   talk       walked up to and E pressed, small talk; news: with something new to tell
##   scene      a scene plays and is over; tunnel: into the wood and out again
##   doors      stood where E is for something, with her news and the camera on her
##   TRP {json}  what came of each        TRP_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const DT := 1.0 / 60.0
var args := {}
var ranch: Node3D
var player: CharacterBody3D
var rig: Node3D
var people: Node
var watch: Node


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


func _her() -> CharacterBody3D:
	return people.call("npc", &"tumble")


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	paused = false
	player = ranch.get("player")
	rig = ranch.get("_rig")
	people = ranch.get("people")
	watch = ranch.get_node("Watch")
	ranch.set("_interactive", true)
	for f in ["has_scoop", "met_fennel", "met_bramble", "met_pip", "depot_explained", "tumble_joined", "first_bloomed_delivery"]:
		ranch.call("get_story").call("set_flag", f)
	for f in ranch.call("get_region_fences"):
		f.call("set_open", true)
	people.call("populate")
	(ranch.get("_world") as Object).call("set_elapsed", 1200.0 + 200.0)
	await _wait(1.0)
	for c in String(args.get("cases", "hop,run,talk,news,scene,tunnel,doors")).split(","):
		watch.set("doing", c)
		await call("_run_" if c == "run" else "_" + c)
	watch.set("doing", "")
	print("TRP_DONE")
	quit(0)


func _wait(secs: float) -> void:
	for i in int(secs / DT):
		await physics_frame
		if paused:
			paused = false


var _sign := 1.0


## She is set down by the probe: no jump of hers.
func _set_her(at: Vector3) -> void:
	_her().global_position = at
	for r: RefCounted in watch.get("rules"):
		if String(r.call("called")) == "tumble":
			r.set("_was", Vector3.INF)


func _ground(x: float, z: float) -> Vector3:
	return ranch.call("_ground_point", Vector3(x, 0, z)) as Vector3


func _put(at: Vector3, yaw := 0.0) -> void:
	ranch.call("_place_player", at + Vector3(0, 0.15, 0), yaw)
	rig.call("reset_look", yaw)
	_set_her(at + Vector3(1.8, 0.2, 1.4))
	_her().call("set_mode_follow", player)
	await _wait(1.0)


func _travel(hop: bool) -> void:
	var secs := float(args.get("secs", "30"))
	for from: Vector2 in [Vector2(-20, -96), Vector2(0, 14), Vector2(-60, 20), Vector2(50, -40), Vector2(-90, -30), Vector2(30, 60)]:
		await _put(_ground(from.x, from.y), from.angle())
		player.set("autohop", hop)
		RealInput.press(&"move_forward")
		if hop:
			RealInput.press(&"jump")
		else:
			RealInput.press(&"sprint")
		var far := 0.0
		var stuck := 0.0
		var turn := 0.0
		var was := player.global_position
		for i in int(secs / DT):
			await physics_frame
			# As anypony goes: a slow weave, a look over her shoulder, a sharp turn off a wall, a stop now and then.
			var t := i * DT
			if stuck > 0.3:
				turn = 1.6
				stuck = 0.0
			var by := sin(t * 0.7) * 0.8 * DT + (signf(sin(t * 0.21)) * 5.0 * DT if fmod(t, 7.0) < 0.35 else 0.0)
			if turn > 0.0:
				by += 4.0 * DT
				turn -= 4.0 * DT
			rig.call("add_look_delta", by, 0.0)
			stuck = stuck + DT if player.global_position.distance_to(was) < 1.0 * DT else 0.0
			_log_her(player.global_position.distance_to(was) / DT)
			was = player.global_position
			if i % 720 == 600:
				RealInput.release(&"move_forward")
			elif i % 720 == 700:
				RealInput.press(&"move_forward")
			far = maxf(far, _her().global_position.distance_to(player.global_position))
		RealInput.release(&"move_forward")
		RealInput.release(&"jump")
		RealInput.release(&"sprint")
		player.set("autohop", false)
		await _wait(2.0)
		print("TRP ", JSON.stringify({"case": "hop" if hop else "run", "from": from, "far": snappedf(far, 0.1), "end": snappedf(_her().global_position.distance_to(player.global_position), 0.1)}))


## Her last second, a line a frame, whenever she comes at you as you stand (--log=1): how fast, how fast she means to, where to.
var _last := PackedStringArray()
var _gap_was := INF
var _quiet := 0


func _log_her(you_go: float) -> void:
	if not args.has("log"):
		return
	var t := _her()
	var gap := Vector2(t.global_position.x - player.global_position.x, t.global_position.z - player.global_position.z).length()
	var vel := Vector2(player.velocity.x, player.velocity.z).length()
	var f: RefCounted = t.get("_follow")
	var aim: Vector3 = f.call("aim", t.global_position, player.global_position, player.velocity) if not bool(f.get("settled")) else Vector3.INF
	_last.append("gap %.2f own %.1f pace %.1f you %.1f vel %.1f floor %s aim %.1f easy %.1f leap %.2f" % [gap, Vector2(t.velocity.x, t.velocity.z).length(), f.call("pace", gap, vel), you_go, vel,
		player.is_on_floor(), t.global_position.distance_to(aim) if aim != Vector3.INF else -1.0, t.get("_easy_t"), t.get("_leap_t")])
	if _last.size() > 50:
		_last.remove_at(0)
	_quiet -= 1
	if (_gap_was - gap) / DT > 5.0 and you_go < 1.0 and gap < 4.0 and _quiet < 0:
		_quiet = 120
		print("TRP_LOG\n  ", "\n  ".join(_last))
	_gap_was = gap


## HOW WIDE SHE SHAKES (soak, 2027-01-01: "tumble: shakes" in every run): you go from place to place as the soak does, by eight ways of
## the keys and the lens turning after, at a run and at a walk, and how often her heading goes back on itself by how much.
func _shake() -> void:
	var was_yaw := 0.0
	for run: bool in [true, false]:
		for legs: Array in [[Vector2(-20, -96), Vector2(40, -100), Vector2(70, -85)], [Vector2(0, 14), Vector2(-30, -10), Vector2(-60, 20), Vector2(-75, 5)], [Vector2(75, -40), Vector2(95, 20), Vector2(60, 40)]]:
			var at: Vector2 = legs[0]
			await _put(_ground(at.x, at.y), (legs[1] as Vector2 - at).angle())
			var n := 0
			var backs: Array = []
			var sign_ := 0.0
			var rows := PackedStringArray()
			var told := 0
			var pos_was := _her().global_position
			was_yaw = float(_her().get("_yaw"))
			for k in range(1, legs.size()):
				var to: Vector2 = legs[k]
				var until := 0
				while until < 900:
					until += 1
					n += 1
					var here := player.global_position
					var way := Vector3(to.x - here.x, 0, to.y - here.z)
					if way.length() < 2.0:
						break
					way = way.normalized()
					var cam := player.get_viewport().get_camera_3d()
					var f := (-cam.global_basis.z * Vector3(1, 0, 1)).normalized()
					var x := way.dot(f.cross(Vector3.UP))
					var y := way.dot(f)
					for a: Array in [[&"move_forward", y > 0.38], [&"move_back", y < -0.38], [&"move_right", x > 0.38], [&"move_left", x < -0.38], [&"sprint", run]]:
						if a[1]:
							Input.action_press(a[0])
						else:
							Input.action_release(a[0])
					rig.call("add_look_delta", clampf(angle_difference(rig.global_rotation.y, atan2(-way.x, -way.z)) * 1.4, -1, 1) * 2.5 * DT, 0.0)
					await physics_frame
					var t := _her()
					var yaw := float(t.get("_yaw"))
					var by := rad_to_deg(angle_difference(was_yaw, yaw))
					was_yaw = yaw
					var fl: RefCounted = t.get("_follow")
					var gap := Vector2(t.global_position.x - player.global_position.x, t.global_position.z - player.global_position.z).length()
					rows.append("yaw %.1f by %.2f vel %.1f/%.0f you %.1f/%.0f gap %.2f settled %s leap %.1f" % [rad_to_deg(yaw), by, Vector2(t.velocity.x, t.velocity.z).length(), rad_to_deg(atan2(-t.velocity.x, -t.velocity.z)),
						Vector2(player.velocity.x, player.velocity.z).length(), rad_to_deg(atan2(-player.velocity.x, -player.velocity.z)), gap, fl.get("settled"), float(t.get("_leap_t"))])
					pos_was = t.global_position
					if absf(by) > 0.34:
						if sign_ != 0.0 and signf(by) != sign_:
							backs.append([n, absf(by)])
						sign_ = signf(by)
					var lately := backs.filter(func(b: Array) -> bool: return n - int(b[0]) < 90)
					if lately.size() >= 9 and told < 2 and args.has("log"):
						told += 1
						print("SHAKE_LOG\n  ", "\n  ".join(rows.slice(-40)))
						backs.clear()
			for a in [&"move_forward", &"move_back", &"move_right", &"move_left", &"sprint"]:
				Input.action_release(a)
			var wide := backs.map(func(b: Array) -> float: return b[1])
			wide.sort()
			print("TRP ", JSON.stringify({"case": "shake", "run": run, "from": at, "secs": snappedf(n * DT, 0.1), "backs": wide.size(), "over1": wide.filter(func(w: float) -> bool: return w > 1.0).size(),
				"over2": wide.filter(func(w: float) -> bool: return w > 2.0).size(), "most": snappedf(wide[-1], 0.1) if wide.size() > 0 else 0.0, "told": told}))


func _hop() -> void:
	await _travel(true)


func _run_() -> void:
	await _travel(false)


func _look_at(p: Vector3) -> void:
	# (The hand on the mouse, not the head on a pole.)
	var cam := root.get_camera_3d()
	var way := p - cam.global_position
	var want := atan2(-way.x, -way.z)
	var was := rig.global_rotation.y
	var by := clampf(wrapf(want - was, -PI, PI), -3.0 * DT, 3.0 * DT)
	rig.call("add_look_delta", by * _sign, 0.0)
	if absf(by) > 0.02 and wrapf(rig.global_rotation.y - was, -PI, PI) * by < 0.0:
		_sign = -_sign


## From `off` metres she is walked up to and talked to.
func _talk_to_her(called_: String) -> void:
	for from: Vector2 in [Vector2(-20, -96), Vector2(4, 18), Vector2(-60, 20), Vector2(-90, -30)]:
		for off: float in [3.0, 7.0]:
			await _put(_ground(from.x, from.y), 0.0)
			var t := _her()
			_set_her(_ground(from.x + off, from.y) + Vector3(0, 0.1, 0))
			await _wait(1.2)
			var s := 0.0
			var pressed := 0
			var walked := 0.0
			var was := t.global_position
			while s < 15.0 and not bool(people.call("is_talking")):
				await physics_frame
				s += DT
				walked += was.distance_to(t.global_position)
				was = t.global_position
				_look_at(t.global_position)
				var gap := Vector2(t.global_position.x - player.global_position.x, t.global_position.z - player.global_position.z).length()
				if gap > 2.0:
					RealInput.press(&"move_forward")
				else:
					RealInput.release(&"move_forward")
				var card := String(ranch.get_node("HUD").call("prompt_text"))
				if card.contains("Tumble") and int(s * 60.0) % 45 == 0:
					pressed += 1
					RealInput.press(&"interact")
					await physics_frame
					await physics_frame
					RealInput.release(&"interact")
			RealInput.release(&"move_forward")
			var got := bool(people.call("is_talking"))
			print("TRP ", JSON.stringify({"case": called_, "from": from, "off": off, "talked": got, "after": snappedf(s, 0.1), "presses": pressed, "she_walked": snappedf(walked, 0.1), "card": ranch.get_node("HUD").call("prompt_text")}))
			for i in 30:
				if not bool(people.call("is_talking")):
					break
				RealInput.press(&"interact")
				await _wait(0.1)
				RealInput.release(&"interact")
				await _wait(0.3)
			await _wait(0.5)


func _talk() -> void:
	await _talk_to_her("talk")


## (She has something new to tell once you have been invited: data/dialogue/tumble_lottery.tres.)
func _forget() -> void:
	ranch.call("get_story").call("set_flag", "invited")
	((people.get("library") as Object).get("seen") as Dictionary).clear()


func _news() -> void:
	_forget()
	print("TRP news? ", people.call("has_news", &"tumble"))
	await _talk_to_her("news")


## A short scene of nothing, with her beside you, and what she does as it ends.
func _scene() -> void:
	for from: Vector2 in [Vector2(-20, -96), Vector2(4, 18), Vector2(-60, 20), Vector2(-90, -30), Vector2(50, -40)]:
		await _put(_ground(from.x, from.y), from.angle())
		var on := player.global_position
		var fwd := -rig.global_basis.z
		Cinematic.shared(self).play([{"dur": 1.2, "from": on - fwd * 6.0 + Vector3(2, 2.5, 0), "to": on - fwd * 5.0 + Vector3(2, 2.5, 0), "look": on + Vector3(0, 1, 0), "look_to": on + Vector3(0, 1, 0)}])
		await _wait(0.6)
		# (The picture you get back is often turned round.)
		rig.call("reset_look", rig.global_rotation.y + 2.0)
		while Cinematic.is_playing():
			await process_frame
		await _wait(3.0)
		print("TRP ", JSON.stringify({"case": "scene", "from": from, "off": snappedf(_her().global_position.distance_to(player.global_position), 0.1)}))


func _tunnel() -> void:
	var deep: Node3D = ranch.get("_deep")
	if deep == null:
		print("TRP tunnel: no wood")
		return
	var c := deep.get_script() as GDScript
	var mouth: Vector3 = c.get_script_constant_map()["MOUTH"]
	var out := _ground(mouth.x, mouth.z - 7.0)
	for k in 3:
		await _put(out, PI)
		print("TRP at the mouth ", out, " ", deep.get("inside"))
		deep.call("_cross", c.get_script_constant_map()["AWAY"], true)
		await _wait(6.0)
		deep.call("_cross", -(c.get_script_constant_map()["AWAY"] as Vector3), false)
		rig.call("reset_look", 0.0)
		RealInput.press(&"move_forward")
		await _wait(5.0 if k > 0 else 1.0)
		RealInput.release(&"move_forward")
		await _wait(6.0)
		print("TRP ", JSON.stringify({"case": "tunnel", "off": snappedf(_her().global_position.distance_to(player.global_position), 0.1)}))


## At whatever takes E, with her news, looking at her past it.
func _doors() -> void:
	var at: Array = []
	for n: String in ["Mailbox", "Market", "Board", "Farmhouse", "Depot"]:
		var b := ranch.get_node_or_null("Buildings/" + n) as Node3D
		if b != null:
			var z := float(b.call("apron_foot_z")) if b.has_method("apron_foot_z") else 1.0
			at.append([n, b.to_global(Vector3(0, 0, z + 0.7))])
	for s: Node3D in ranch.call("_plot_slots"):
		at.append([String(s.name), s.global_position + Vector3(0, 0, 4.4)])
	for e: Array in at:
		_forget()
		var p := _ground((e[1] as Vector3).x, (e[1] as Vector3).z)
		await _put(p, 0.0)
		var t := _her()
		_set_her(p + Vector3(2.0, 0.1, 0.6))
		var cards := {}
		for i in 180:
			await physics_frame
			_look_at(t.global_position)
			var card := String(ranch.get_node("HUD").call("prompt_text"))
			cards[card] = int(cards.get(card, 0)) + 1
		print("TRP ", JSON.stringify({"case": "doors", "at": e[0], "cards": cards, "news": people.call("has_news", &"tumble"), "others": (ranch.call("interaction_candidates") as Array).map(func(c: Dictionary) -> String: return "%s %.1f" % [c.kind, c.distance])}))


## Right up to each of the town and to Tumble as E goes down, and how far their heads are in yours while they talk (what
## systems/watch/rule_overlap.gd measures); and that she backs off at a walk.
func _town() -> void:
	var lap: GDScript = load("res://systems/watch/rule_overlap.gd")
	for id: StringName in [&"fennel", &"bramble", &"tumble"]:
		for gap: float in [0.85, 1.05, 1.3]:
			var n: CharacterBody3D = people.call("npc", id)
			if n == null or not n.is_visible_in_tree():
				print("TRP town: no ", id)
				break
			var her: Vector3 = n.global_position
			if id == &"tumble":
				ranch.call("_place_player", _ground(-20, -96) + Vector3(0, 0.1, 0), 0.0)
				her = _ground(-18, -96)
				_set_her(her)
			else:
				# You stand before her till she has turned to you.
				var off: Vector3 = _ground(her.x + 2.2, her.z)
				ranch.call("_place_player", off + Vector3(0, 0.1, 0), PI * 0.5)
			await _wait(1.5)
			her = n.global_position
			var way := ((player.global_position - her) * Vector3(1, 0, 1)).normalized()
			ranch.call("_place_player", _ground(her.x + way.x * gap, her.z + way.z * gap) + Vector3(0, 0.05, 0), atan2(way.x, way.z))
			people.call("talk", String(id))
			var early := -INF
			var late := -INF
			var fast := 0.0
			var was := n.global_position
			for i in 180:
				await physics_frame
				fast = maxf(fast, n.global_position.distance_to(was) / DT)
				was = n.global_position
				var a: Object = lap.Bodies.one(_drawn(player))
				var b: Object = lap.Bodies.one(_drawn(n))
				if a != null and b != null and i > 5:
					var d := float(lap.deep(a, b)[0])
					if i < 60:
						early = maxf(early, d)
					else:
						late = maxf(late, d)
			print("TRP ", JSON.stringify({"case": "town", "id": id, "gap": gap, "talks": people.call("is_talking"), "ends": snappedf(Vector2(n.global_position.x - player.global_position.x, n.global_position.z - player.global_position.z).length(), 0.01),
				"deep_1st_s": snappedf(early, 0.01), "deep_after": snappedf(late, 0.01), "fastest": snappedf(fast, 0.01)}))
			people.call("_on_finished", &"")
			await _wait(0.3)


func _drawn(who: Node3D) -> Node3D:
	for b: Node in get_nodes_in_group(&"pony_body_drawn") + get_nodes_in_group((load("res://actors/pony/pony_visuals.gd") as GDScript).get_script_constant_map().get("DRAWN", &"x")):
		if who.is_ancestor_of(b):
			return b as Node3D
	return null
