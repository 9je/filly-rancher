extends "res://scenes/test/human_days.gd"
## AT HOME (2026-12-31): the same hands and eyes as human_days.gd, but she stays on the ranch: gets up, goes from pen to pen, says hello,
## stands about, sits a while, looks at what moves, goes to bed. What happens to her there, and how long nothing does.
##   -- --day=5 --from=40 --secs=240 [--seed=1] [--sent] (three of hers were sent yesterday)
##   HOME {json}   one thing that happened: t, what      HOMEGAP seconds from..to      HOMESUM {json}      HOMEFRAME ms at t, what was on
const AT_HOME := 34.0

var _yard := Vector3.ZERO
var _h_last := 0.0
var _h_on := {}
var _h_gaps: Array[float] = []
var _h_n := {}
var _h_said := false
var _h_e := 0
var _h_e_ok := 0
var _h_worst: Array = []
var _h_us := 0
var _h_all: Array[float] = []


func _history() -> void:
	super()
	# (--before: as it was without the rail and the lamps.)
	if args.has("before"):
		ranch.set_meta(&"no_home_life", true)
		# (The ranch has made them by now.)
		for v: String in ["_home_knots", "_home_lamps", "_home_yard", "_home_pass", "_home_slumber", "_home_evening"]:
			var made: Variant = ranch.get(v)
			ranch.set(v, null)
			if made is Node:
				(made as Node).free()
		print("HOME before: rail %s lamps %s" % [ranch.call("home_knots"), ranch.call("home_lamps")])
	var mid := Vector3.ZERO
	var pens := _pens()
	for p: Node3D in pens:
		mid += p.global_position / float(pens.size())
	_yard = mid
	if args.has("sent"):
		var gone := 0
		for p: Object in pens:
			for inst: Object in (p.call("ponies") as Array).duplicate():
				if gone < 3 and (p.call("ponies") as Array).size() > 1:
					ranch.call("deliver_pony", inst.get("uid"))
					gone += 1
		print("HOME sent %d" % gone)


func _next() -> void:
	h._look_yaw = NAN
	var dayt := fposmod(float(world.call("elapsed")), DAY_S)
	if dayt > 1060.0 and not args.has("awake"):
		plan = {"k": &"bed", "to": _door_of(^"Buildings/Farmhouse"), "until": t + 70.0}
		return
	var pens := _pens()
	# (Twilight and her book, and in the middle of it she stays; the cushion by the gate: she goes and sees.)
	var party: Node3D = ranch.get("_home_slumber")
	if party != null and not _h_said:
		_h_said = true
		print("HOME party: evening %s where %s homes_real %s somepony %s day %s ponies %s" % [party.call("evening", party.get("_day")), party.call("_where"), ranch.call("homes_real"),
			(ranch.call("crusader_camp") as Object).call("somepony", party.get("_day"), 3), party.get("_day"), pens.map(func(p: Node3D) -> int: return (p.call("ponies") as Array).size())])
	if party != null and party.get("pen") != null and not bool(party.call("alone")):
		if bool(party.get("busy")):
			plan = {"k": &"look", "until": t + 4.0}
			return
		if int(party.get("state")) == 1 and int(party.get("_done_day")) != int(party.get("_day")) and rng.randf() < 0.5:
			plan = {"k": &"pens", "to": party.call("at", Vector2(-3.4, 4.2)), "until": t + 20.0}
			return
	var pi: Node3D = ranch.get("_home_pass")
	if pi != null and is_instance_valid(pi.get("_seat")) and not bool(pi.get("busy")) and rng.randf() < 0.4:
		plan = {"k": &"pens", "to": (pi.get("_seat") as Node3D).global_position, "until": t + 20.0}
		return
	var r := rng.randf()
	if r < 0.55 and not pens.is_empty():
		var pen: Node3D = pens[rng.randi() % pens.size()]
		var side := Vector3(0, 0, 5.6).rotated(Vector3.UP, rng.randf_range(-1.2, 1.2))
		plan = {"k": &"pens", "to": (pen.call("gate_point") as Vector3) if rng.randf() < 0.4 else pen.global_position + side, "until": t + 26.0}
	elif r < 0.8:
		plan = {"k": &"look", "until": t + rng.randf_range(5.0, 14.0)}
	else:
		var a := rng.randf() * TAU
		plan = {"k": &"walk", "to": _yard + Vector3(cos(a), 0, sin(a)) * rng.randf_range(8.0, 22.0), "until": t + 20.0}


## (Nothing far off draws her away: this is about home.)
func _things() -> Array[Node3D]:
	return super().filter(func(n: Node3D) -> bool: return CharGame.flat(n.global_position, _yard) < AT_HOME)


func _press(p: String) -> void:
	_h_e += 1
	super(p)


func _judge(dt: float) -> void:
	super(dt)
	_watch()


func _seen() -> Dictionary:
	var on := {}
	var m: Object = ranch.call("pen_moments")
	if m != null and not (m.get("now") as Dictionary).is_empty():
		on["moment:" + String(m.get("now").kind)] = true
	var hb: Object = ranch.call("pen_habits")
	if hb != null:
		for p: Object in _pens():
			for inst: Object in p.call("ponies"):
				var b: Variant = p.call("body_for", inst.get("uid"))
				if is_instance_valid(b) and bool(hb.call("busy", b)) and CharGame.flat(b.global_position, player.global_position) < 20.0:
					on["habit:" + String(inst.get("data_id"))] = true
	if Cinematic.is_playing():
		on["scene"] = true
	if bool(enc.call("any_live")):
		on["game"] = true
	var by: Object = ranch.get("_passing")
	if by != null and not StringName(by.get("now")) in [&"", &"out"]:
		on["pass:" + String(by.get("now"))] = true
	for b: Node in get_nodes_in_group(&"barks"):
		on["bark"] = true
	for extra: StringName in [&"home_life"]:
		for n: Node in get_nodes_in_group(extra):
			var w := String(n.call("on")) if n.has_method("on") else ""
			if w != "":
				on["life:" + w] = true
	return on


var _card_t := 0.0


func _watch() -> void:
	var pi: Node = ranch.get("_home_pass")
	var pa: Node = ranch.get("_home_slumber")
	if pi != null and int(pi.get("state")) == 2 or pa != null and bool(pa.get("busy")) and String(pa.call("offer", player.global_position)) != "":
		_card_t += 1.0 / 60.0
		if _card_t > 1.6:
			_card_t = 0.0
			_tap_key(KEY_E)
	var on := _seen()
	if args.has("words") and Engine.get_physics_frames() % 300 == 0:
		print("HOMEAT %.0f plan %s at %s prompt '%s' party %s/%s game %s free %s story %s" % [t, plan, player.global_position.snapped(Vector3.ONE * 0.1), ranch.call("current_prompt") if ranch.has_method("current_prompt") else "",
			pa.get("state") if pa != null else -1, pa.get("step") if pa != null else "", enc.call("any_live"), ranch.call("_nothing_on"), ranch.call("mid_story")])
		for b: Node in get_nodes_in_group(&"barks"):
			print("HOMEWORDS %.0f %s: %s" % [t, b.get_parent().name, (b as Label3D).text])
	for k: String in on:
		if not _h_on.has(k):
			_h_n[k] = int(_h_n.get(k, 0)) + 1
			if t - _h_last > 0.5 and _h_on.is_empty():
				_h_gaps.append(t - _h_last)
				if t - _h_last > 20.0:
					print("HOMEGAP %.0f from %.0f to %.0f, then %s; %.0f m from the pens" % [t - _h_last, _h_last, t, k, CharGame.flat(player.global_position, _yard)])
			print("HOME %.1f %s" % [t, k])
	if not on.is_empty():
		_h_last = t
	_h_on = on
	# (The clock's own time from one physics frame to the next: the engine's monitors are written once a second. On a busy PC some of
	# it is other programs, so what counts is what comes back at the same moment run after run.)
	var now_us := Time.get_ticks_usec()
	var ms := float(now_us - _h_us) / 1000.0
	_h_us = now_us
	if t > 3.0:
		_h_all.append(ms)
		if ms > 8.0:
			_h_worst.append([snappedf(ms, 0.1), snappedf(t, 0.1), ",".join(on.keys())])


func _report() -> void:
	super()
	if t - _h_last > 0.5:
		_h_gaps.append(t - _h_last)
	_h_worst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var quiet := 0.0
	for g in _h_gaps:
		quiet += g
	print("HOMESUM day %d from %s sent %s: %.0f s lived, quiet %.0f s (%.0f%%), longest %.0f s, E %d times, things %s" % [day + 1, args.get("from", "40"), args.has("sent"),
		t, quiet, 100.0 * quiet / maxf(t, 1.0), _h_gaps.max() if not _h_gaps.is_empty() else 0.0, _h_e, _h_n])
	_h_all.sort()
	print("HOMEFRAME middle %.1f ms, over 8 ms: %d of %d, worst %s" % [_h_all[_h_all.size() / 2] if not _h_all.is_empty() else 0.0, _h_worst.size(), _h_all.size(), _h_worst.slice(0, 8)])
