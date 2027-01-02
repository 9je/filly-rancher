extends SceneTree
## THE DEEP EVERFREE WALKED BY SOMEBODY WHO DOES NOT KNOW IT, with the real keys: can the wolves be dodged (owner 2026-12-24:
## "Deep everfree monsters are hard to dodge!"), and the three little ones on the caps be had ("the bunnies were hard")?
##   -- --people [--as=rush,run,stop,flee,soft] [--times=3] [--from=2 --to=62] [--bog] [--trace]
## rush: sprints and never looks. run: runs and never looks. stop: runs, and stands still 0.6 s after it sees a heap stir or rise, till it
## is over. flee: runs, and turns and runs away from what rises. soft: sneaks from 12 m off, as the words say to.
## nosy-run, nosy-stop, nosy-flee: goes up to every heap to have a look, and hops about there till it is up; then as run, stop, flee.
## --bridge: over the boards (everfree_turn.gd): heed stops 0.5 s after a light comes within 4.5 m, late only 0.4 s after it is on her.
##   WOOD {json}: s, stirred, rose, caught; for each catch: how long after it rose, and what she was doing.   BOG {json}   WOOD_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const RI := preload("res://test_input/real_input.gd")
const DT := 1.0 / 60.0
const LATE := 0.6
var ranch: Node
var player: CharacterBody3D
var rig: Node3D
var deep: Node3D
var tale: Node3D
var o := Vector3.ZERO
var rng := RandomNumberGenerator.new()
var _down := {}
var args := {}
var log := {}
var t := 0.0
var _rose_at := -1.0
var _stir_at := -1.0
var _doing := ""
var _off := 0.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


func _key(a: StringName, on: bool) -> void:
	if bool(_down.get(a, false)) != on:
		_down[a] = on
		if on:
			RI.press(a)
		else:
			RI.release(a)


func _run() -> void:
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	ranch.set("_interactive", true)
	player = ranch.get("player")
	rig = ranch.get("_rig")
	var story: Object = ranch.call("get_story")
	for f: String in ["has_scoop", "stray_down", "wood_met"]:
		story.call("set_flag", f)
	deep = ranch.call("deep_everfree")
	tale = deep.get("story")
	tale.set("force_open", true)
	deep.call("_build")
	deep.set("inside", true)
	(ranch.get("rnl_world") as Node3D).visible = false
	ranch.call("in_the_wood", true)
	o = deep.get("o")
	_put(Vector2(0, 2))
	for i in 400:
		await physics_frame
		if (tale.get("wolves") as Array).size() >= 8 and bool(tale.get("_laid")):
			break
	for w: Node3D in tale.get("wolves"):
		w.connect(&"stirred", func() -> void:
			log.stirred += 1
			_stir_at = t)
		w.connect(&"rose", func() -> void:
			log.rose += 1
			_rose_at = t)
		w.connect(&"caught", func() -> void:
			log.caught.append("%.1f s after it rose, %s, at %s" % [t - _rose_at, _doing, _q().snapped(Vector2.ONE * 0.1)]))
	for who in String(args.get("as", "rush,run,stop,flee,soft")).split(","):
		for k in int(args.get("times", "3")):
			rng.seed = k * 77 + hash(who)
			await _through_it(who, k)
	if args.has("bridge"):
		for who: String in ["heed", "late"]:
			for k in int(args.get("times", "3")):
				rng.seed = k * 13
				await _over_it(who, k)
	if args.has("bog"):
		for k in int(args.get("times", "3")):
			rng.seed = k * 31
			await _bog(k)
	print("WOOD_DONE")
	quit()


func _q() -> Vector2:
	return Vector2(player.global_position.x - o.x, player.global_position.z - o.z)


func _put(at: Vector2) -> void:
	player.global_position = deep.call("at", at.x, at.y, 0.3)
	player.velocity = Vector3.ZERO
	rig.call("reset_look", PI)


## The middle of the way, `ahead` m on from here.
func _way_on(ahead: float) -> Vector2:
	var q := _q()
	var way: Array = deep.get("WAY")
	for i in way.size() - 1:
		if way[i + 1].y > q.y + ahead:
			return Vector2(way[i].x, way[i].y).lerp(Vector2(way[i + 1].x, way[i + 1].y), (q.y + ahead - way[i].y) / (way[i + 1].y - way[i].y))
	return q + Vector2(0, ahead)


## Turned by a hand: some 4 rad/s and never quite there.
func _steer(to: Vector2, dt: float) -> void:
	var d := to - _q()
	_off = lerpf(_off, rng.randf_range(-0.5, 0.5), dt * 1.5)
	var want := atan2(-d.x, -d.y) + _off
	rig.global_rotation.y += clampf(angle_difference(rig.global_rotation.y, want), -4.0 * dt, 4.0 * dt)


## The one she would mind: on its feet, or a heap with its eyes lit, in front of her or close.
func _minds() -> Node3D:
	var best: Node3D = null
	for w: Node3D in tale.get("wolves"):
		var d := w.global_position.distance_to(player.global_position)
		if d < 16.0 and (int(w.get("state")) in [1, 2] or float(w.get("wake")) > 0.25) and (best == null or d < best.global_position.distance_to(player.global_position)):
			best = w
	return best


func _through_it(who: String, k: int) -> void:
	var from := float(args.get("from", "2"))
	var to := float(args.get("to", "62"))
	for w: Node3D in tale.get("wolves"):
		w.call("reset")
	_put(Vector2(_way_at(from), from))
	log = {"as": who, "n": k, "stirred": 0, "rose": 0, "caught": [], "stood": 0.0}
	_rose_at = -1.0
	t = 0.0
	var saw := 0.0
	var tr := 0.0
	var looked := {}
	while t < 170.0 and _q().y < to:
		await physics_frame
		t += DT
		if bool(tale.get("_busy")) or Cinematic.is_playing():
			for a: StringName in _down:
				_key(a, false)
			saw = 0.0
			continue
		var w := _minds()
		saw = saw + DT if w != null else 0.0
		var near := false
		for h: Node3D in tale.get("wolves"):
			near = near or h.global_position.distance_to(player.global_position) < 12.0
		_doing = "running on"
		var goal := _way_on(3.0)
		var go := true
		var hop := false
		var how := who.trim_prefix("nosy-")
		if how != who:
			for h: Node3D in tale.get("wolves"):
				var at := Vector2(h.global_position.x - o.x, h.global_position.z - o.z)
				if int(h.get("state")) != 0:
					looked[h] = 99.0
				if int(h.get("state")) == 0 and at.y < to and at.distance_to(_q()) < 8.0 and float(looked.get(h, 0.0)) < 9.0 and (w == null or int(w.get("state")) == 0):
					goal = at
					_doing = "having a look"
					if at.distance_to(_q()) < 1.9:
						looked[h] = float(looked.get(h, 0.0)) + DT
						go = false
						hop = fmod(t, 0.9) < 0.1
					break
			if w != null and int(w.get("state")) == 0:
				# (A heap that trembles is what it came to see.)
				saw = 0.0
		if how == "stop" and saw > LATE:
			go = false
			_doing = "standing still"
			log.stood += DT
		elif how == "flee" and saw > LATE and int(w.get("state")) == 1:
			_doing = "running away"
			goal = _q() + (_q() - Vector2(w.global_position.x - o.x, w.global_position.z - o.z)).normalized() * 5.0
			# (Nobody runs up the bank: along the way, whichever end is the farther from it.)
			goal = _way_on(4.0 if goal.y > _q().y else -4.0)
		elif who == "soft" and near:
			_doing = "sneaking"
		_steer(goal, DT)
		_key(&"move_forward", go)
		_key(&"jump", hop)
		_key(&"sprint", who == "rush")
		_key(&"sneak", who == "soft" and near)
		if args.has("trace") and t > tr:
			tr += 0.5
			print("WT %.1f %s at %s %s wolf %s" % [t, who, _q().snapped(Vector2.ONE * 0.1), _doing, [w.get("state"), snappedf(w.get("wake"), 0.01), snappedf(w.global_position.distance_to(player.global_position), 0.1)] if w != null else []])
	for a: StringName in _down:
		_key(a, false)
	log["s"] = snappedf(t, 0.1)
	log["end"] = str(_q().snapped(Vector2.ONE * 0.1))
	log.stood = snappedf(log.stood, 0.1)
	print("WOOD ", JSON.stringify(log))


func _way_at(z: float) -> float:
	var way: Array = deep.get("WAY")
	for i in way.size() - 1:
		if way[i + 1].y > z:
			return lerpf(way[i].x, way[i + 1].x, (z - way[i].y) / (way[i + 1].y - way[i].y))
	return 0.0


## From the shore to the two on the caps, running the way anybody would: at the next pad, turning on the move.
func _bog(k: int) -> void:
	for a: StringName in _down:
		_key(a, false)
	for b: Node3D in tale.get("_kits"):
		if b.has_meta(&"with"):
			b.remove_meta(&"with")
	(tale.get("_line") as Array).clear()
	_put(Vector2(5.0, 65.5))
	var way: Array[Vector2] = [Vector2(6.2, 68.6), Vector2(8.6, 71.6), Vector2(11.8, 73.9), Vector2(15.2, 75.6), Vector2(11.8, 73.9), Vector2(8.6, 71.6), Vector2(5.2, 73.6)]
	var fell := 0
	var wet := false
	var had: Array[float] = []
	var b := 0.0
	var hop := 0.0
	while b < 90.0 and had.size() < 2:
		await physics_frame
		b += DT
		var n := 0
		for kit: Node3D in tale.get("_kits"):
			n += int(kit.has_meta(&"with"))
		if n > had.size():
			had.append(snappedf(b, 0.1))
		if way.is_empty():
			break
		var in_it := player.global_position.y - o.y < float(deep.get("BOG_WATER")) - 0.25
		if in_it and not wet:
			fell += 1
		wet = in_it
		if _q().distance_to(way[0]) < 0.9 and not wet:
			way.pop_front()
			continue
		_steer(way[0], DT)
		_key(&"move_forward", absf(angle_difference(rig.global_rotation.y, atan2(-(way[0] - _q()).x, -(way[0] - _q()).y))) < 1.0)
		hop -= DT
		if wet and hop <= 0.0:
			hop = 0.9
			_key(&"jump", true)
		elif hop < 0.7:
			_key(&"jump", false)
	for a: StringName in _down:
		_key(a, false)
	print("BOG ", JSON.stringify({"n": k, "had": had, "fell": fell, "s": snappedf(b, 0.1), "at": str(_q())}))


func _over_it(who: String, k: int) -> void:
	for a: StringName in _down:
		_key(a, false)
	var turn: Node3D = tale.get("turn")
	if k == 0 and who == "heed":
		_put(Vector2(-2.0, 101.0))
	else:
		# (Nothing is kept of it: the boards again from their near end.)
		while bool(tale.get("_busy")) or Cinematic.is_playing():
			await physics_frame
		_put(Vector2(-2.0, 106.6))
		turn.set("state", 3)
	var had := int(turn.get("caught"))
	var b := 0.0
	var saw := 0.0
	var clear := 0.0
	var stood := 0.0
	while b < 200.0 and not (int(turn.get("state")) in [5, 6]) and _q().y < 133.4:
		await physics_frame
		if Cinematic.is_playing() or bool(tale.get("_busy")):
			for a: StringName in _down:
				_key(a, false)
			continue
		b += DT
		var near := 99.0
		for l: Dictionary in turn.get("beams"):
			near = minf(near, Vector2(_q().x - float(l.x), _q().y - float(l.z)).length())
		var bad := int(turn.get("state")) == 3 and near < (4.5 if who == "heed" else 1.75)
		saw = saw + DT if bad else 0.0
		clear = 0.0 if bad else clear + DT
		var still := saw > (0.5 if who == "heed" else 0.4) or stood > 0.0 and clear < 0.4
		stood = stood + DT if still else 0.0
		_steer(Vector2(-2.0, _q().y + 4.0), DT)
		_key(&"move_forward", not still)
	for a: StringName in _down:
		_key(a, false)
	print("BRIDGE ", JSON.stringify({"as": who, "n": k, "s": snappedf(b, 0.1), "caught": int(turn.get("caught")) - had, "end": str(_q()), "state": turn.get("state")}))
	if int(turn.get("state")) in [5, 6]:
		print("BRIDGE over: the next ones are not to be had")
