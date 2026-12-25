extends "res://char_games/char_game.gd"
## PINKIE PIE: pops up everywhere, and nowhere she could fit.
##   1. PEEK-A-BOO: a barrel, a bush and a present; she pops out of one (boing, confetti) and ducks
##      again a moment later. Reach her and press E before she ducks.
##   2. ALL THREE AT ONCE: every one of them jumps and rattles, and only one holds a Pinkie: it leaks
##      confetti and hops the highest. Open a wrong one and somebody else was in there.
##   3. THE PARTY CANNON: she rolls it out. E, and you are in it; the ring of light swings to and fro
##      past the cake. E again and she fires you. Hit the cake.
## (2026-12-22: it was the peek-a-boo and no more.)

const CrittersScript := preload("res://encounters/critters.gd")
const TAGS := 3
const FINDS := 3
## What she leaves you over the run to her (N55): she used to stay out 3.2 s wherever she was
## and go round her three props in order, so you could wait at the next one and never move.
const RUN := 5.2
const LEEWAY := 1.5
const DOWN_TIME := 0.8
## The next one rustles this long before she is out of it: somewhere to be off to, and to look at (2026-12-25: she came
## up behind you, and the run to her began with looking for her).
const RUSTLE := 0.6
var _next := -1
const TAG := 2.3
const FLY := 1.25
const RANGE := 9.5
const SWING := 0.62

var spots: Array = []
var things: Array[Node3D] = []
var sizes: Array[float] = []
var at := 0
var up := false
var up_t := 0.0
var down_t := 0.0
var hits := 0
var found := 0
var up_time := 3.0
var leeway := LEEWAY
var need := TAGS
var finds := FINDS
## peek, shake, cannon
var stage: StringName = &"peek"
var shake_t := -1.0
var shake_len := 3.2
var _shake_run := 0.0
var _shown := 0
var base := Vector3.ZERO

var cannon: Node3D
var barrel: Node3D
var cake: Node3D
var ring: Decal
var cannon_at := Vector3.ZERO
var cannon_way := Vector3.FORWARD
var aim_t := 0.0
var aim_rate := 1.5
var hit_r := 1.7
## roll (it comes in), wait (get in), aim, fly, splat
var shot: StringName = &"roll"
var shot_t := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO

var _set := false


func _init() -> void:
	# Her show can run again when you ask her (E beside her mid-game; char_game.gd G1).
	replayable = true


func arena_size() -> float:
	return 7.2


## Set up on the first frame, once everything is in the tree (positions are real then).
func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	timeout = 32.0
	show_seconds = 3.8
	leeway = by_tier(LEEWAY, 1.1, 0.8)
	need = by_tier(TAGS, 3, 4)
	finds = by_tier(FINDS, 3, 3)
	shake_len = by_tier(3.2, 2.6, 2.1)
	aim_rate = by_tier(1.35, 1.7, 2.1)
	base = arena(arena_size())
	# A cider barrel, a bush, a party present: any of them could hold a Pinkie.
	for k in 3:
		var a := PI * 0.5 + TAU * float(k) / 3.0
		var p := open_spot(base + Vector3(cos(a), 0, sin(a)) * 5.5, 1.6, 3.0)
		var n: Node3D
		match k:
			0:
				n = model(&"barrel", p, 1.05)
			1:
				n = model(&"wild_bush", p, 1.1)
			_:
				n = model(&"present", p, 1.0, player.global_position - p)
				tint(n, Color(1.0, 0.55, 0.78))
		things.append(n)
		sizes.append(n.scale.x)
		spots.append(p)


func demo(_d: float, st: float) -> void:
	if _shown == 0:
		_shown = 1
		pony_act(&"hop")
		say("Peek-a-boo! Tag me!")
		# To the nearest of them...
		for k in 3:
			if flat(pony.global_position, spots[k]) < flat(pony.global_position, spots[at]):
				at = k
		var p: Vector3 = spots[at]
		pony_to(p + ((pony.global_position - p) * Vector3(1, 0, 1)).normalized() * 0.9, 6.0)
	elif _shown == 1 and st >= 1.5:
		# ...in...
		_shown = 2
		puff(pony.global_position + Vector3(0, 0.8, 0), 2.0, Color(1.0, 0.8, 0.9, 0.9))
		_squash(at)
		pony.visible = false
		up_t = 1.0
		at = _next_spot()
	elif _shown == 2 and st >= 2.3:
		# ...and out of another one altogether.
		_shown = 3
		_pop(at)
		up = false


func demo_reset() -> void:
	_shown = 0


func demo_focus() -> Vector3:
	if not _set:
		return super()
	return (spots[at] if _shown == 2 else pony.global_position) + Vector3(0, 1.0, 0)


## (Not while there is no Pinkie to ask.)
func can_ask() -> bool:
	return super() and stage == &"peek" and up


func start_play() -> void:
	up = false
	pony.visible = false
	_pop(_next_spot())


## Never where she just was, nor beside you: one of the far ones, picked at random.
func _next_spot() -> int:
	var far: Array[int] = []
	var best := 0
	for k in spots.size():
		if k == at and up_t > 0.0:
			continue
		var d := flat(player.global_position, spots[k])
		if d > 5.0:
			far.append(k)
		if d > flat(player.global_position, spots[best]):
			best = k
	return far[randi() % far.size()] if not far.is_empty() else best


func _boing(pitch := 1.0) -> void:
	scene_cue(&"pinkie_boing", -4.0, pitch)


func _pop(k: int) -> void:
	at = k
	_next = -1
	var p: Vector3 = spots[at]
	var out := p + ((player.global_position - p) * Vector3(1, 0, 1)).normalized() * 1.0
	out.y = p.y
	pony.global_position = out
	pony_to(out, 1.0)
	pony.visible = true
	pony_face(player.global_position)
	pony_act(&"hop")
	_confetti(out + Vector3(0, 1.3, 0), 10)
	_squash(k)
	_boing()
	up = true
	up_t = 0.0
	# The run to her, and a little over; a little less over each time you get her.
	up_time = maxf(flat(player.global_position, out) - TAG, 0.0) / RUN + 0.35 + leeway * (1.0 - 0.12 * hits) + turn_secs(out)


func _rustle(k: int) -> void:
	var n := things[k]
	var tw := n.create_tween()
	for i in 6:
		tw.tween_property(n, "rotation:z", 0.14 if i % 2 == 0 else -0.14, 0.07)
	tw.tween_property(n, "rotation:z", 0.0, 0.07)
	_confetti((spots[k] as Vector3) + Vector3(0, 1.2, 0), 4, 0.7)
	scene_cue(&"pop_up", -9.0, 1.3)


func _squash(k: int) -> void:
	var n := things[k]
	var s := sizes[k]
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3(s * 1.2, s * 0.7, s * 1.2), 0.07)
	tw.tween_property(n, "scale", Vector3.ONE * s, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _confetti(p: Vector3, n: int, wide := 1.2) -> void:
	for i in n:
		var c := Color.from_hsv(randf(), 0.7, 1.0)
		var bit := model(&"confetti", p, 1.1)
		tint(bit, c, 0.2)
		bit.rotation = Vector3(randf(), randf(), randf()) * TAU
		var tw := bit.create_tween()
		tw.tween_property(bit, "global_position", p + Vector3(randf_range(-wide, wide), randf_range(0.3, 1.4), randf_range(-wide, wide)), 0.6)
		tw.tween_property(bit, "global_position:y", p.y - 1.2, 0.8)
		tw.parallel().tween_property(bit, "rotation:x", bit.rotation.x + 7.0, 0.8)
		tw.tween_callback(bit.queue_free)


func step(delta: float, _dist: float) -> void:
	match stage:
		&"peek":
			if up:
				up_t += delta
				if up_t >= up_time:
					# Ducked before you got her.
					up = false
					pony.visible = false
					fail()
			else:
				down_t -= delta
				if _next < 0 and down_t <= RUSTLE:
					_next = _next_spot()
					_rustle(_next)
				if down_t <= 0.0:
					_pop(_next)
		&"shake":
			_shake(delta)
		&"cannon":
			_cannon(delta)


func can_act() -> bool:
	match stage:
		&"peek":
			return up and flat(player.global_position, pony.global_position) <= TAG
		&"shake":
			return shake_t > 0.5 and _nearest() >= 0
	return shot == &"aim" and shot_t > 0.25 or shot == &"wait" and flat(player.global_position, cannon_at) < 2.4


func act() -> void:
	match stage:
		&"peek":
			hits += 1
			up = false
			sound(&"sparkle")
			say("You found me!" if hits == 1 else "Hee! You're good!")
			pony.visible = false
			down_t = DOWN_TIME
			if hits >= need:
				stage = &"shake"
				shake_t = -0.9
				down_t = 0.0
		&"shake":
			_open(_nearest())
		&"cannon":
			if shot == &"wait":
				shot = &"aim"
				shot_t = 0.0
				aim_t = 0.0
				_boing(1.4)
			else:
				_fire()


# --- all three at once --------------------------------------------------------------------

func _nearest() -> int:
	for k in 3:
		if flat(player.global_position, spots[k]) < 2.2:
			return k
	return -1


func _shake(delta: float) -> void:
	var was := shake_t
	shake_t += delta
	if shake_t < 0.0:
		return
	if was < 0.0:
		at = _next_spot()
		_shake_run = flat(player.global_position, spots[at]) / RUN + turn_secs(spots[at])
		_boing(0.8)
	for k in 3:
		var n := things[k]
		var real := k == at
		# Hers goes up higher, and cannot keep it in.
		var beat := absf(sin(shake_t * (7.0 if real else 5.6) + k * 1.3))
		n.global_position = (spots[k] as Vector3) + Vector3(0, beat * (0.55 if real else 0.2), 0)
		n.rotation.z = 0.16 * sin(shake_t * 17.0 + k)
		if real and int(shake_t / 0.32) != int(was / 0.32):
			_confetti(n.global_position + Vector3(0, 1.2, 0), 2, 0.8)
		elif int(shake_t / 0.45) != int(was / 0.45):
			puff(spots[k] + Vector3(0, 0.15, 0), 0.7, Color(0.85, 0.95, 0.7, 0.6), 0.2, 0.5)
	if shake_t >= shake_len + _shake_run:
		# Too long about it: she pops out, blows a raspberry, and in again.
		_settle()
		fail()


func _settle() -> void:
	for k in 3:
		things[k].global_position = spots[k]
		things[k].rotation.z = 0.0
	shake_t = -1.0


func _open(k: int) -> void:
	if k < 0:
		return
	_settle()
	_squash(k)
	_boing(1.2)
	var p: Vector3 = spots[k]
	if k != at:
		_somebody_else(p)
		fail()
		return
	found += 1
	sound(&"sparkle", p)
	_confetti(p + Vector3(0, 1.3, 0), 16, 1.8)
	if found < finds:
		# Out of the top of it, and straight down again.
		pony.global_position = p + Vector3(0, 0.1, 0)
		_peek_up(p)
		return
	_roll_in()


## Up out of it for a moment, all teeth.
func _peek_up(p: Vector3) -> void:
	var out := on_ground(p + ((player.global_position - p) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, 1.2) * 1.3)
	pony.global_position = out + Vector3(0, 0.05, 0)
	pony_to(out, 1.0)
	pony.visible = true
	pony_face(player.global_position)
	pony_act(&"laugh")
	shake_t = -1.0
	var tw := create_tween()
	tw.tween_interval(0.8)
	tw.tween_callback(func() -> void:
		if stage == &"shake" and not done:
			puff(pony.global_position + Vector3(0, 0.8, 0), 2.0, Color(1.0, 0.8, 0.9, 0.9))
			pony.visible = false)


func _somebody_else(p: Vector3) -> void:
	var n: Node3D = CrittersScript.chicken(Color(0.93, 0.68, 0.3)) if misses % 2 == 0 else CrittersScript.bunny()
	add_child(n)
	n.scale = Vector3.ONE * 1.3
	n.global_position = p + Vector3(0, 0.6, 0)
	if misses % 2 == 0:
		scene_cue(&"cluck")
	var out := ((p - base) * Vector3(1, 0, 1)).normalized()
	n.look_at(n.global_position + out, Vector3.UP)
	var tw := n.create_tween()
	for i in 5:
		tw.tween_property(n, "global_position", on_ground(p + out * (0.9 * i + 0.45)) + Vector3(0, 0.7 if i == 0 else 0.35, 0), 0.14)
		tw.tween_property(n, "global_position", on_ground(p + out * 0.9 * (i + 1)), 0.14)
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(n.queue_free)


func reset_round() -> void:
	scene_cue(&"pinkie_giggle", -6.0)
	down_t = DOWN_TIME
	if stage == &"shake":
		shake_t = -0.8


# --- the party cannon ---------------------------------------------------------------------

func _roll_in() -> void:
	stage = &"cannon"
	shot = &"roll"
	shot_t = 0.0
	# Where there is a straight clear shot: from one side of her yard across to the other.
	var best := -1
	var first := ((base - player.global_position) * Vector3(1, 0, 1)).normalized()
	if first == Vector3.ZERO:
		first = Vector3.FORWARD
	for k in 12:
		var d := first.rotated(Vector3.UP, TAU * k / 12.0)
		var a := base - d * 4.6
		var n := 0
		n += 2 if is_open(a, 1.3) else -6
		for s: float in [-SWING, 0.0, SWING]:
			var z := a + d.rotated(Vector3.UP, s) * RANGE
			n += 1 if is_open(z, 1.2) else (-6 if s == 0.0 else 0)
			n += 1 if open_line(a, z) else 0
		for p: Vector3 in spots:
			if flat(p, a) < 2.2:
				n -= 4
		n -= 1 if k in [5, 6, 7] else 0
		if n > best:
			best = n
			cannon_way = d
			cannon_at = on_ground(a)
	cannon = model(&"party_cannon", cannon_at - cannon_way * 5.0, 1.25, cannon_way)
	barrel = cannon.find_child("Barrel", true, false) as Node3D
	var to := on_ground(cannon_at + cannon_way * RANGE)
	cake = model(&"cake", to, 0.05)
	cake.create_tween().tween_property(cake, "scale", Vector3.ONE * 3.4, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ring = ground_cue(to, Color(1.0, 0.5, 0.75), 1.5, 2.6)
	ring.visible = false
	# She has it by the lip, and comes in with it backwards.
	pony.visible = true
	pony.global_position = _her_place() - cannon_way * 5.0 + Vector3(0, 0.05, 0)
	pony_to(_her_place(), 6.0)
	scene_cue(&"party_horn", -4.0)
	show_mood(&"grin", 3.0)


func _her_place() -> Vector3:
	return on_ground(cannon_at + cannon_way.cross(Vector3.UP) * 2.0 - cannon_way * 0.4)


func _aim() -> float:
	return SWING * sin(aim_t * aim_rate + 1.9)


func _cannon(delta: float) -> void:
	shot_t += delta
	match shot:
		&"roll":
			cannon.global_position = on_ground((cannon_at - cannon_way * 5.0).lerp(cannon_at, smoothstep(0.0, 1.0, minf(shot_t, 1.0))))
			if shot_t >= 1.0:
				shot = &"wait"
				shot_t = 0.0
				ring.visible = true
				pony_face(player.global_position)
		&"wait", &"aim":
			aim_t += delta
			var way := cannon_way.rotated(Vector3.UP, _aim())
			cannon.basis = Basis.looking_at(-way, Vector3.UP).scaled(Vector3.ONE * 1.25)
			barrel.rotation.x = -0.42
			var on_cake := absf(_aim()) * RANGE < hit_r
			ring.global_position = on_ground(cannon_at + way * RANGE)
			ring.modulate = Color(1.0, 0.85, 0.3) if on_cake else Color(1.0, 0.5, 0.75)
			if shot == &"aim":
				# (In up to the ears. The view is down the barrel.)
				ride(_mouth(way) - Vector3(0, 0.75, 0), true)
				var r := _find_rig()
				if r != null and r.has_method("frame_point"):
					r.call("frame_point", cake.global_position + Vector3(0, 0.6, 0), 0.1)
				pony_face(cake.global_position)
				if hopped_off() and shot_t > 0.4:
					ride_end()
					shot = &"wait"
			elif int(shot_t / 2.4) != int((shot_t - delta) / 2.4):
				# (In you get!)
				pony_act(&"hop")
				_boing(1.1)
				_confetti(_mouth(way), 5, 0.6)
		&"fly":
			var k := clampf(shot_t / FLY, 0.0, 1.0)
			ride(_from.lerp(_to, k) + Vector3(0, sin(k * PI) * 5.0, 0), true)
			set_flip(TAU * 2.0 * k)
			if int(shot_t / 0.06) != int((shot_t - delta) / 0.06):
				_confetti(player.global_position + Vector3(0, 0.6, 0), 1, 0.4)
			if k >= 1.0:
				set_flip(0.0)
				ride_end()
				_landed()
		&"splat":
			if shot_t > 0.7:
				say("PARTY!!!")
				win()


func _mouth(way: Vector3) -> Vector3:
	return cannon.global_position + way * 1.15 + Vector3(0, 1.5, 0)


func _fire() -> void:
	var way := cannon_way.rotated(Vector3.UP, _aim())
	shot = &"fly"
	shot_t = 0.0
	_from = player.global_position
	_to = on_ground(cannon_at + way * RANGE)
	ring.visible = false
	scene_cue(&"party_pop", 0.0)
	jolt(0.4)
	pony_act(&"rear")
	_confetti(_mouth(way), 14, 2.0)
	puff(_mouth(way), 2.6, Color(1.0, 0.85, 0.95, 0.9))
	# (It kicks.)
	var tw := cannon.create_tween()
	tw.tween_property(cannon, "global_position", on_ground(cannon_at - way * 0.8), 0.08)
	tw.tween_property(cannon, "global_position", cannon_at, 0.5).set_trans(Tween.TRANS_BACK)


func _landed() -> void:
	if flat(_to, cake.global_position) > hit_r:
		# Grass. She has to laugh.
		puff(_to + Vector3(0, 0.3, 0), 2.0, Color(0.8, 0.95, 0.6, 0.9))
		if player.has_method("stumble"):
			player.call("stumble", 1.0)
		scene_cue(&"rump_thud", -4.0)
		pony_act(&"laugh")
		shot = &"wait"
		shot_t = 0.0
		ring.visible = true
		misses += 1
		show_mood(&"laugh", 1.8)
		return
	shot = &"splat"
	shot_t = 0.0
	var c := cake.global_position
	cake.visible = false
	jolt(0.5)
	scene_cue(&"party_pop", 2.0, 0.7)
	sound(&"bloom_fanfare", c)
	for i in 9:
		var a := TAU * i / 9.0
		puff(c + Vector3(sin(a) * 0.8, 0.5 + 0.7 * (i % 3), cos(a) * 0.8), 1.7, [Color(1.0, 0.75, 0.87), Color(1.0, 0.98, 0.92), Color(1.0, 0.55, 0.75)][i % 3], 0.6, 0.8)
	for i in 6:
		var s := model([&"strawberry", &"cupcake"][i % 2], c + Vector3(0, 1.0, 0), [0.45, 1.3][i % 2])
		var out := on_ground(c + Vector3(sin(i * 1.05), 0, cos(i * 1.05)) * randf_range(1.8, 3.0))
		var tw := s.create_tween()
		tw.tween_property(s, "global_position", (c + out) * 0.5 + Vector3(0, 2.4, 0), 0.3).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "global_position", out + Vector3(0, 0.12, 0), 0.3).set_ease(Tween.EASE_IN)
	_confetti(c + Vector3(0, 1.4, 0), 26, 2.6)
	# The cannon has done its bit; and she was over there a moment ago.
	puff(cannon.global_position + Vector3(0, 0.8, 0), 3.0, Color(1.0, 0.85, 0.95, 0.9))
	cannon.visible = false
	puff(pony.global_position + Vector3(0, 0.8, 0), 2.0, Color(1.0, 0.8, 0.9, 0.9))
	var by := _beside_spot(player.global_position)
	pony_to(by, 1.0)
	pony.global_position = by + Vector3(0, 0.05, 0)
	pony_face(player.global_position)
	pony_act(&"hop")
	_boing(1.2)


func _exit_tree() -> void:
	if is_instance_valid(player):
		set_flip(0.0)
	super()
	if is_instance_valid(pony):
		pony.visible = true


func make_easier() -> void:
	leeway = maxf(leeway, LEEWAY) * 1.8
	shake_len *= 1.6
	aim_rate *= 0.7
	hit_r = 2.4


func hint_point() -> Vector3:
	if phase != &"play":
		return Vector3.INF
	if stage == &"shake" and shake_t > 0.0:
		return spots[at]
	return cannon_at if stage == &"cannon" and shot == &"wait" else Vector3.INF


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play":
		return {}
	match stage:
		&"peek":
			if want_win and not up and _next >= 0:
				var s: Vector3 = spots[_next]
				return {"to": s + ((player.global_position - s) * Vector3(1, 0, 1)).normalized() * 1.7}
			if not want_win or not up:
				return {"to": Vector3.INF}
			return {"to": pony.global_position, "act": can_act(), "look": pony.global_position + Vector3(0, 1.0, 0)}
		&"shake":
			if shake_t <= 0.0:
				return {"to": Vector3.INF}
			var p: Vector3 = spots[at if want_win else (at + 1) % 3]
			var stop := p + ((player.global_position - p) * Vector3(1, 0, 1)).normalized() * 1.7
			return {"to": stop if flat(player.global_position, p) > 2.0 else Vector3.INF, "act": can_act() and spots[_nearest()] == p, "look": p + Vector3(0, 1, 0)}
	if shot == &"wait" or shot == &"roll":
		var by := cannon_at + cannon_way.cross(Vector3.UP) * -1.9
		return {"to": by if flat(player.global_position, cannon_at) > 2.3 else Vector3.INF, "act": can_act()}
	if shot == &"aim":
		return {"to": Vector3.INF, "act": (absf(_aim()) * RANGE < 0.9) == want_win, "watch": true}
	return {"to": Vector3.INF}
