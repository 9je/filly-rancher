extends "res://char_games/char_game.gd"
## DERPY HOOVES: mail mishaps. Her whole delivery is coming down out of the sky: the letters, and
## everything else that was on the cart (the show: a flowerpot, a barrel, a present, on
## Twilight's head). A gold ring on the grass is a letter: be under it. A red one is not a
## letter: do not be. Caught letters fly into her mailbox, its flag goes up a notch each. Miss
## one, or get flattened, and she is so, so sorry (soft fail).
## (Rewritten 2026-12-22: it was three letters, one at a time, with a shadow nobody could see.)
## SHOW: a letter comes down, she catches it on her nose; the barrel just misses her. No button.

const NEED := 5
const HIGH := 11.0
const CATCH := 1.35
## (As wide as what comes down, and you: it was a hoof wider than either.)
const FLAT_R := 0.85
## A letter hangs over the grass this long before it is lost.
const LATE_BY := 0.3
## The run from one letter to the next is allowed this much over a straight one: to see it, and to go round a barrel
## (half a second was all there was, 2026-12-25: two of every three were down before anybody could have been there).
const SPARE := 0.95
const GOLD := Color(1.0, 0.82, 0.25)
const HEAVY: Array[StringName] = [&"flower_tub", &"barrel", &"present", &"crate"]

var c := Vector3.ZERO
var box := Vector3.ZERO
var box_n: Node3D
var caught := 0
var need := NEED
var fall := 2.7
## {"node", "cue", "land", "from", "t", "fall", "letter": bool, "spin": Vector3}
var drops: Array[Dictionary] = []
var next_t := 0.5
var wave := 0
var stun := 0.0
var _set := false
var _demo := 0


func begin() -> void:
	timeout = 44.0
	show_seconds = 4.6
	need = by_tier(NEED + 1, 8, 10)
	fall = by_tier(2.6, 2.25, 1.95)


func arena_size() -> float:
	return 6.5


## (All round you: seen from further back.)
func stands_back() -> float:
	return 7.5


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		c = arena(arena_size())
		var to := ((player.global_position - c) * Vector3(1, 0, 1)).normalized()
		pony_to(open_spot(c - to * 4.6, 0.9, 3.0), 5.0)
		box = open_spot(c - to * 4.4 + to.cross(Vector3.UP) * 2.0, 0.7, 3.0)
		box_n = model(&"party_mailbox", box + Vector3(0, 0.25, 0), 1.35, to)
	super(delta, dist)


func _throw(land: Vector3, letter: bool, secs: float) -> void:
	land = on_ground(land)
	var id: StringName = &"letter" if letter else HEAVY[randi() % HEAVY.size()]
	var n := model(id, land + Vector3(0, HIGH, 0), 2.3 if letter else 1.0)
	if id == &"present":
		tint(n, Color(1.0, 0.55, 0.78))
	# (As wide as it counts: inside the gold you have it, inside the red it has you.)
	var q := drop_cue(land, letter, (_reach() if letter else FLAT_R) / 0.9)
	drops.append({"node": n, "cue": q, "land": land, "from": land + Vector3(randf_range(-2.0, 2.0), HIGH, randf_range(-2.0, 2.0)),
		"t": 0.0, "fall": secs, "letter": letter, "spin": Vector3(randf_range(1.0, 3.0), randf_range(-2.0, 2.0), 0)})
	if letter:
		scene_cue(&"letters_flutter", -8.0)
	else:
		scene_cue(&"fall_whistle", -9.0, randf_range(0.9, 1.1))


## Everything in the air, a frame further down. `under`: who may catch it, or be under it.
func _fall(delta: float, under: Node3D) -> void:
	for i in range(drops.size() - 1, -1, -1):
		var d := drops[i]
		# (Seeing stars, you can not go for a letter: they flutter up there till you can. One knock was two misses, or three.)
		d.t += delta * (0.25 if d.letter and stun > 0.0 else 1.0)
		var u := clampf(d.t / d.fall, 0.0, 1.0)
		var n: Node3D = d.node
		var land: Vector3 = d.land
		drop_fill(d.cue, u)
		if d.letter:
			n.global_position = (d.from as Vector3).lerp(land + Vector3(0, 1.3, 0), u) + Vector3(sin(u * 11.0) * 0.8 * (1.0 - u), 0, 0)
			var to := player.global_position - n.global_position
			n.rotation = Vector3(1.15 + sin(d.t * 5.0) * 0.25, atan2(to.x, to.z), sin(d.t * 8.0) * 0.45)
		else:
			# Hangs up there, and then it does not.
			n.global_position = (d.from as Vector3).lerp(land, u * u)
			n.rotation = (d.spin as Vector3) * (1.0 - u) * 2.0
		if u < 1.0:
			continue
		if d.letter and phase == &"play" and d.t < float(d.fall) + LATE_BY and flat(under.global_position, land) > _reach():
			# (It flutters over the grass a moment: a step late is not lost.)
			continue
		drops.remove_at(i)
		(d.cue as Node3D).queue_free()
		var here := flat(under.global_position, land)
		if d.letter:
			_letter_down(n, land, here <= _reach(), under)
		else:
			_thud(n, land, here <= FLAT_R, under)
		if done:
			return


func _reach() -> float:
	return CATCH * (1.4 if eased else 1.0)


func _letter_down(n: Node3D, land: Vector3, got_it: bool, under: Node3D) -> void:
	if not got_it:
		# Face down in the grass.
		n.global_position = land + Vector3(0, 0.08, 0)
		n.rotation = Vector3(0, randf() * TAU, 0)
		var tw := n.create_tween()
		tw.tween_interval(1.2)
		tw.tween_property(n, "scale", Vector3.ZERO, 0.3)
		if phase == &"play":
			if misses < 2:
				say("I don't know what went wrong!")
			fail()
		return
	burst(under.global_position + Vector3(0, 1.5, 0), GOLD, 9, 0.06)
	sound(&"forage_pick", land)
	# Up, over, and into the box.
	var tw := n.create_tween()
	var top := land.lerp(box, 0.5) + Vector3(0, 3.6, 0)
	tw.tween_property(n, "global_position", top, 0.28).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "global_position", box + Vector3(0, 1.2, 0), 0.24).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(n, "scale", Vector3.ONE * 0.5, 0.24)
	tw.tween_callback(func() -> void:
		n.queue_free()
		sound(&"mail_arrive", box)
		var bump := box_n.create_tween()
		bump.tween_property(box_n, "scale", Vector3(1.6, 1.15, 1.6), 0.08)
		bump.tween_property(box_n, "scale", Vector3.ONE * 1.35, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))
	if phase == &"play":
		caught += 1
		if caught >= need:
			say("All of them! Muffin?")
			_clear()
			win()


func _thud(n: Node3D, land: Vector3, on_somepony: bool, under: Node3D) -> void:
	n.global_position = land + Vector3(0, 0.4 if n.name.begins_with("crate") else 0.0, 0)
	n.rotation = Vector3.ZERO
	puff(land + Vector3(0, 0.2, 0), 1.8, Color(0.8, 0.75, 0.6, 0.7), 0.5, 0.6)
	scene_cue(&"rump_thud", -4.0, randf_range(0.8, 1.0))
	jolt(0.3 if on_somepony else 0.12)
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3(1.25, 0.65, 1.25), 0.06)
	tw.tween_property(n, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.5)
	tw.tween_property(n, "scale", Vector3.ZERO, 0.25)
	tw.tween_callback(n.queue_free)
	if phase != &"play":
		pony_act(&"startle")
		return
	if on_somepony:
		scene_cue(&"bonk", -2.0)
		if under.has_method("play_once"):
			under.call("play_once", &"startle")
		_stars_round(under)
		stun = 0.9
		if misses < 2:
			say("My bad!")
		fail()


## Seeing stars.
func _stars_round(who: Node3D) -> void:
	for i in 5:
		var s := glow_sprite(&"star", who.global_position + Vector3(0, 1.9, 0), 0.34, GOLD)
		var tw := s.create_tween()
		tw.tween_method(func(k: float) -> void:
			var a := TAU * (i / 5.0 + k)
			if is_instance_valid(who):
				s.global_position = who.global_position + Vector3(cos(a) * 0.55, 1.95, sin(a) * 0.55), 0.0, 1.5, 1.4)
		tw.tween_callback(s.queue_free)


func _clear() -> void:
	for d in drops:
		(d.node as Node3D).queue_free()
		(d.cue as Node3D).queue_free()
	drops.clear()


func demo(delta: float, st: float) -> void:
	if _demo == 0 and st >= 0.5:
		_demo = 1
		say("Oops! My deliveries!")
		scene_cue(&"letters_burst", -4.0)
		_throw(pony.global_position, true, 1.7)
	elif _demo == 1 and st >= 2.3:
		_demo = 2
		_throw(pony.global_position.lerp(c, 0.42), false, 1.5)
	_fall(delta, pony)


func demo_focus() -> Vector3:
	return pony.global_position + Vector3(0, 1.7, 0)


func start_play() -> void:
	next_t = 0.2


func step(delta: float, _dist: float) -> void:
	stun = maxf(0.0, stun - delta)
	_fall(delta, player)
	if done:
		return
	next_t -= delta
	# One letter in the air at a time (two late on), so there is always one thing to do.
	var letters := drops.filter(func(d: Dictionary) -> bool: return d.letter).size()
	if next_t <= 0.0 and letters < (2 if caught >= 3 and not eased else 1):
		next_t = 1.1
		wave += 1
		var at := _spot(player.global_position, 3.4, 5.6)
		# (Time to look round for it and to get there: the first one comes down in the middle, and you may be ten metres off.)
		var secs := fall * (1.3 if eased else 1.0) + 0.7 * turn_secs(at)
		secs = maxf(secs, (flat(player.global_position, at) - CATCH) / 5.2 + 1.2)
		if caught == 0:
			# (The first one takes its time: that is the one you find out by.)
			secs += 1.4
		# Two in the air can both be had: the second is down a short run from the first, and that much after it
		# (2026-12-24: they came down at once on opposite sides, and one of them was lost whatever you did).
		for d: Dictionary in drops:
			if d.letter:
				at = _spot(d.land, 2.6, 4.2)
				secs = maxf(secs, float(d.fall) - float(d.t) + maxf(0.0, flat(at, d.land) - CATCH) / 5.2 + by_tier(SPARE + 0.2, SPARE, SPARE - 0.25) + 0.5 * turn_secs(at))
		_throw(at, true, secs)
		# And what else: first where you stand, then in your way as well.
		if wave >= 2 and not eased:
			_drop_heavy(player.global_position, fall * 0.72)
		if wave >= 4:
			_drop_heavy(at + (player.global_position - at).normalized().rotated(Vector3.UP, randf_range(-0.6, 0.6)) * 2.6, fall * 0.8)
	var low: Vector3 = drops[0].land if not drops.is_empty() else player.global_position
	if not pony.call("is_dashing"):
		pony_face(low)


## NEVER ON TOP OF A LETTER THAT IS JUST COMING DOWN (2026-12-24: the barrel was meant for where you stand, and you stand
## under a letter: catch it and be flattened, or step out and lose it). It takes that much longer, and lands when you
## have it and can be off.
func _drop_heavy(land: Vector3, secs: float) -> void:
	for d: Dictionary in drops:
		var left := float(d.fall) - float(d.t)
		if d.letter and flat(d.land, land) < CATCH + FLAT_R and absf(left - secs) < 0.9:
			secs = left + 0.9
	_throw(land, false, secs)


func _spot(p: Vector3, near: float, far: float) -> Vector3:
	var a := randf() * TAU
	# Where you are looking: the first two right in front, later on well out to the sides too, and only from the
	# seventh behind you (2026-12-25: you can not run for what comes down where you are not looking).
	var see := look_dir()
	var wide := 0.35 if wave <= 2 else (1.3 if wave <= 6 else PI)
	a = atan2(see.x, see.z) + randf_range(-wide, wide)
	for k in 14:
		var turn := 0.45 * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0)
		var q := p + Vector3(sin(a + turn), 0, cos(a + turn)) * randf_range(near, far)
		if flat(q, c) < 6.0 and flat(q, box) > 1.6 and flat(q, pony.global_position) > 1.6 and is_open(q, 0.8) and open_line(p, q):
			return on_ground(q)
	return open_spot(c, 0.8, 4.0)


func reset_round() -> void:
	next_t = maxf(next_t, 0.5)


func make_easier() -> void:
	pass  # `eased`: slower letters, a wider catch, nothing aimed at you.


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play" or not want_win:
		return {}
	var letter := {}
	for d in drops:
		if d.letter and (letter.is_empty() or d.t / d.fall > letter.t / letter.fall):
			letter = d
	var to: Vector3 = letter.land if not letter.is_empty() else player.global_position
	# Round anything about to land on the way.
	for d in drops:
		if d.letter:
			continue
		var land: Vector3 = d.land
		var left: float = d.fall - d.t
		var near := flat(player.global_position, land)
		if near < 1.5 and left < 1.2:
			var out := ((player.global_position - land) * Vector3(1, 0, 1))
			out = out.normalized() if out.length() > 0.1 else Vector3.RIGHT
			var on := ((to - player.global_position) * Vector3(1, 0, 1)).normalized()
			return {"to": player.global_position + (out + on * 0.6).normalized() * 2.0}
	return {"to": to}
