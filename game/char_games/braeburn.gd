extends "res://char_games/char_game.gd"
## BRAEBURN: "Welcome to Appleloosa!"
## 1. THE TOUR. A cactus, a water tower, an apple cart, the town sign. A ring travels with him: stay in it. The next stop lights up
##    before he is off to it. Run up to what he shows you and it goes off, and so does he, the sooner. Out of his ring for
##    long and he loses you (soft fail). The first stretch at a trot, then at a gallop.
## 2. One of two (turn_kind):
##    HORSE-DRAWN HORSE-DRAWN CARRIAGES. You pull him, on two wheels that cut every corner: get HIM to the lit stop before its
##    ring is full, and no wheel into a cactus (soft fail: out he goes). Then you switch. He pulls. He does not slow down.
##    Hop for the apples. He stops; you do not.
##    BUCKBALL. A ball comes down; he runs to and fro with the basket. E bucks it straight over the field: be the one who sees
##    where he will be by then. Wide, and it is not a goal (soft fail). Then the tumbleweed joins in.
##
## THE WIKI ("Over a Barrel", "Buckball Season", their galleries; looked at 2026-12-30): he rears up with his hat in the air and
## will not stop talking: "horse-drawn carriages!" (a stallion pulls a full one by), "and horse-drawn horse-drawn carriages!" (one
## stallion draws another, and both look at us). In Buckball Season he comes to Ponyville with a red ball under one leg, a
## smile as wide as his hat, and Appleloosa's team that never loses.
## (2026-12-30: it was the tour and no more: whoever was good at it stood and waited for 21 s of 36.)

const LookHere := preload("res://world/look_here.gd")
const STOPS := 4
const Pose := preload("res://encounters/smash_pose.gd")
const NEXT := Color(0.45, 0.95, 0.85)
const MARK_NEAR := 3.7
## How far outside his way each stands. (At 1.8 he ran you through the tower's legs, and cart and sign stood between you
## and him: 2026-12-25. You still see it from the same place.)
const MARK_OUT := 3.4

var her_start := Vector3.ZERO
var stops: Array[Vector3] = []
var marks: Array[Node3D] = []
var ring: Node3D
var ring_r := 3.3
var speed := 3.0
var leg := 0
var legs := 4
## &"tour", &"cart", &"ball"
var part_now: StringName = &"tour"
static var _last_turn := -1
var turn_kind: StringName = &"cart"
const CART_PROPS: Array[StringName] = [&"dg_cart", &"cactus", &"apple", &"ursa_hay"]
const BALL_PROPS: Array[StringName] = [&"bb_ball", &"basket", &"ap_tumble"]
var c := Vector3.ZERO
var toward := Vector3.BACK
var across := Vector3.RIGHT
var walking := false
var presenting := 0.0
var out_t := 0.0
var _shown := 0
var _next: Decal
var _rung := false
var _bot_seen_walk := false


var _set_up := false


func begin() -> void:
	_last_turn = next_visit(_last_turn)
	turn_kind = [&"cart", &"ball"][_last_turn]


## (He laid his tour out round wherever he stood, the only one who never looked for room: 2026-12-24, a well and a
## barrel in the middle of it, and whoever followed him ran into them.)
## (8, not 9.5: the valley has one such place, so he was set down 30 times in 30 where it could not be laid out, the
## Depot's roof over his cart. His rounds take 7; the four marks outside them each find their own open spot. 2026-12-31.)
func arena_size() -> float:
	return 8.0


## Setup waits for the first frame: by then everything is in the tree and positions are real.
func _process_game(delta: float, dist: float) -> void:
	if not _set_up:
		if not read_ahead(CART_PROPS if turn_kind == &"cart" else BALL_PROPS):
			super(delta, INF)
			return
		_set_up = true
		_setup()
	super(delta, show_dist(dist))


func _setup() -> void:
	show_seconds = 6.0
	timeout = 45.0
	legs = by_tier(3, 4, 4)
	if pony != null:
		pony.set(&"scene_hold", true)
	c = arena(arena_size())
	toward = player.global_position - c
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.1 else Vector3.BACK
	her_start = on_ground(c - toward * 4.0)
	across = toward.cross(Vector3.UP)
	var plan := [[-5.0, 1.0], [-6.0, 7.0], [5.0, 7.0], [5.0, 1.0]]
	for i in STOPS:
		var at := open_spot(her_start + across * plan[i][0] + toward * plan[i][1], 0.8)
		stops.append(at)
		var out := (at - her_start - toward * 4.0)
		out.y = 0.0
		marks.append(_landmark(i, open_spot(at + out.normalized() * MARK_OUT, 1.0, 10.0, stops, 2.8), -out))
	ring = marker(her_start, Color(1.0, 0.85, 0.3))
	ring.scale = Vector3(3.5, 1.0, 3.5)
	# (Not on the tour: his is the ring to be in, and one at the place he is bound for was a second one to stand in. 2026-12-31.)
	_next = ground_cue(stops[0], NEXT, 1.3, 1.8)
	_next.visible = false
	_go(0)


func demo(_d: float, _st: float) -> void:
	_follow_ring()
	if _shown == 0 and walking and not pony.call("is_dashing"):
		_shown = 1
		_arrive()
		leg = 1
		_light_next()
		say("Welcome to Appleloosa!")


func start_play() -> void:
	if not open_line(player.global_position, pony.global_position):
		LookHere.stand(self, on_ground(pony.global_position + _flat_way(player.global_position - pony.global_position) * 2.0), pony.global_position)
	LookHere.at(self, pony.global_position)


func _flat_way(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.1 else toward


func step(delta: float, _dist: float) -> void:
	st_t += delta
	if part_now == &"cart":
		_cart(delta)
		return
	if part_now == &"ball":
		_buckball(delta)
		return
	_follow_ring()
	var inside := flat(player.global_position, pony.global_position) < ring_r
	# (Green, you are with him; gold, come in. It went red when you were out of it, and that said "keep out": 2026-12-31.)
	GroundCueScript.set_color(ring as Decal, Color(0.45, 1.0, 0.5) if inside or not walking else Color(1.0, 0.85, 0.3))
	if presenting > 0.0:
		presenting -= delta
		if leg > 0 and not _rung and flat(player.global_position, marks[_stop(leg - 1)].global_position) < MARK_NEAR:
			_ring_it(marks[_stop(leg - 1)])
			presenting = minf(presenting, 0.6)
		return
	if walking:
		# (There before you, he looks round for you as long as he would have on the way: a short stretch took him a second,
		# and one step behind was lost.)
		if inside and not pony.call("is_dashing"):
			_arrive()
			leg += 1
			if leg >= legs:
				_next.visible = false
				ring.visible = false
				part_now = turn_kind
				if turn_kind == &"cart":
					_hitch_up()
				else:
					_kick_off()
				return
			_light_next()
			return
		var there := stops[_stop(leg)]
		var with_him := inside or flat(player.global_position, there) < flat(pony.global_position, there)
		out_t = 0.0 if with_him else out_t + delta
		if out_t > 1.6:
			_lost()
		return
	# Waiting at a stop: on he goes once you are with him.
	pony_face(player.global_position)
	if inside:
		_go(leg)


func reset_round() -> void:
	if part_now != &"tour":
		return
	# Back to the stop he last showed you.
	out_t = 0.0
	walking = false
	pony_to(stops[_stop(maxi(leg - 1, 0))], speed)
	presenting = 1.5


func make_easier() -> void:
	ring_r = 5.0
	ring.scale = Vector3(5.2, 1.0, 5.2)
	speed = 2.4


func act_word() -> String:
	return "Kick"


func count() -> String:
	match part_now:
		&"cart":
			return "%d/%d" % [_picked, apples.size()] if st in [&"switch", &"ride", &"flung", &"done"] else ""
		&"ball":
			return "%d/%d" % [goals, goals_need]
	return "%d/%d" % [mini(leg, legs), legs]


func task() -> String:
	if part_now == &"cart":
		if st in [&"switch", &"ride", &"flung", &"done"]:
			return "Jump for the gold apples"
		return "Pull to the ring, dodge cactus" if st == &"pull" else "Stand in front of the cart"
	if part_now == &"ball":
		return "Kick it into his basket: E" if st == &"bounce" else "Run under the falling ball"
	return "Follow Braeburn, stay in his ring"


func bot(want_win: bool) -> Dictionary:
	if not _set_up:
		return {}
	if phase != &"play":
		return {"to": player.global_position}
	var p: Vector3 = pony.global_position
	if part_now == &"cart":
		return _bot_cart(want_win)
	if part_now == &"ball":
		return _bot_ball(want_win)
	if not want_win and walking and flat(player.global_position, p) < ring_r:
		_bot_seen_walk = true
	if _bot_seen_walk and not want_win:
		return {"to": her_start + Vector3(0, 0, -20)}
	if presenting > 0.0 and not _rung and leg > 0:
		var m := marks[_stop(leg - 1)].global_position
		return {"to": m, "look": m + Vector3(0, 1.0, 0)}
	if flat(player.global_position, p) < 1.6:
		return {"to": Vector3.INF, "look": p + Vector3(0, 1.0, 0)}
	return {"to": p, "speed": 6.0, "look": p + Vector3(0, 1.0, 0)}


func _go_on(to: StringName) -> void:
	st = to
	st_t = 0.0


var st: StringName = &""
var st_t := 0.0


# --- horse-drawn horse-drawn carriages -----------------------------------------------------------

const GOLD := Color(1.0, 0.85, 0.3)
## From the one who pulls to the middle of the cart, and how high its bed is.
const SHAFT := 1.75
const BED := 0.62
## How far round the middle he runs with you.
const LAP := 5.0
var kart: Node3D
var kart_at := Vector3.ZERO
var kart_way := Vector3.BACK
## {"n", "at"}
var spikes: Array[Dictionary] = []
var _goal: Node3D
var _goal_i := 0
var _given := 0
var _limit := 7.0
var _bump := 0.0
var _creak := 0.0
## {"n", "at", "a", "cue"}
var apples: Array[Dictionary] = []
var _lap_a := 0.0
var _lap_end := 0.0
var _hop := -1.0
var _picked := 0
var _hay: Node3D
var _fly_from := Vector3.ZERO


func _hitch_up() -> void:
	kart_at = open_spot(c, 1.2, 4.0)
	kart_way = -toward
	kart = model(&"dg_cart", kart_at, 1.0, kart_way)
	kart.scale = Vector3.ONE * 0.05
	kart.create_tween().tween_property(kart, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	puff(kart_at + Vector3(0, 0.6, 0), 2.6, Color(0.85, 0.72, 0.5, 0.9), 0.5, 0.6)
	scene_cue(&"cart_bell", -6.0)
	pony_to(kart_at - kart_way * 1.6, 7.0)
	say("And horse-drawn carriages!")
	_next.global_position = on_ground(kart_at + kart_way * SHAFT)
	_go_on(&"plant")


## (He stands behind you in the cart: with the lens at its usual 3.5 m it was his hat you looked at. Filmed 2026-12-31.)
func stands_back() -> float:
	return 6.4 if part_now == &"cart" and st in [&"wait", &"pull", &"out"] else 0.0


func _cart(delta: float) -> void:
	_stand_back(true)
	match st:
		&"plant":
			# (One a tick.)
			if spikes.size() < by_tier(2, 3, 3):
				var i := spikes.size()
				var at := on_ground(c + across.rotated(Vector3.UP, TAU * i / by_tier(2, 3, 3) + 0.5) * (2.9 + 0.7 * (i % 2)))
				if flat(at, player.global_position) < 1.3:
					at = on_ground(at + (at - player.global_position).normalized() * 1.2)
				var n := model(&"cactus", at, 0.62, toward)
				puff(at + Vector3(0, 0.4, 0), 1.0, Color(0.85, 0.72, 0.5, 0.8), 0.3, 0.5)
				spikes.append({"n": n, "at": at})
				return
			_go_on(&"wait")
		&"wait":
			_next.visible = true
			_aboard(delta)
			if st_t > 0.8 and flat(player.global_position, _next.global_position) < 1.2:
				say("You pull, partner!")
				_next.visible = false
				sound(&"gate_latch", kart_at)
				kart_at = on_ground(player.global_position - kart_way * SHAFT)
				_limit = by_tier(9.0, 7.5, 6.5)
				_goal_i = randi() % STOPS
				_new_goal()
				_go_on(&"pull")
		&"pull":
			_pull(delta)
		&"out":
			pony_face(player.global_position)
			# (Out on his tail in the dust, and up again.)
			if st_t > 1.1:
				_next.global_position = on_ground(kart_at + kart_way * SHAFT)
				_go_on(&"wait")
		&"switch":
			_switch()
		&"ride":
			_ride_on(delta)
		&"flung":
			_flung()
		&"done":
			if st_t > 0.9:
				say("Smoothest ride in Appleloosa!" if _picked >= apples.size() else "Aw. We just switched.")
				pony_act(&"rear")
				win()


## Behind whoever pulls, as a thing on two wheels goes: it cuts the corner.
func _trail(puller: Vector3, delta: float) -> void:
	var was := kart_at
	var off := (kart_at - puller) * Vector3(1, 0, 1)
	if off.length() < 0.05:
		off = -kart_way
	kart_way = -off.normalized()
	kart_at = on_ground(puller - kart_way * SHAFT)
	var ran := flat(was, kart_at)
	_creak += ran
	kart.global_transform = Transform3D(Basis.looking_at(-kart_way, Vector3.UP) * Basis(Vector3.RIGHT, 0.03 * sin(_creak * 5.0)), kart_at + Vector3(0, 0.03 * absf(sin(_creak * 3.0)), 0))
	if int(_creak / 2.4) != int((_creak - ran) / 2.4):
		sound(&"wheel_ratchet", kart_at)
		puff(kart_at + Vector3(0, 0.15, 0), 0.8, Color(0.85, 0.72, 0.5, 0.7), 0.3, 0.5)


## He stands up in it, as tall as he can.
func _aboard(_delta: float) -> void:
	if pony.call("is_dashing") and st_t < 1.2:
		return
	if pony.call("is_dashing"):
		pony_to(pony.global_position, 1.0)
	pony.global_position = kart_at - kart_way * 0.25
	pony_up(BED)
	pony_face(pony.global_position + kart_way * 4.0)


func _new_goal() -> void:
	_goal_i = (_goal_i + [1, 2, 3][randi() % 3]) % STOPS
	if _goal != null:
		_goal.queue_free()
	_goal = drop_cue(stops[_goal_i], true, 1.6)
	_goal_t = 0.0
	var m := marks[_goal_i]
	burst(m.global_position + Vector3(0, 2.0, 0), GOLD, 6, 0.0)
	sound(&"sparkle", m.global_position)
	_goal_secs = (_limit + 1.2 * turn_secs(stops[_goal_i])) * (1.5 if eased else 1.0)


var _goal_t := 0.0
var _goal_secs := 7.0


func _pull(delta: float) -> void:
	_trail(player.global_position, delta)
	_aboard(delta)
	_goal_t += delta
	drop_fill(_goal, _goal_t / _goal_secs)
	if flat(kart_at, stops[_goal_i]) < 1.7 or flat(player.global_position, stops[_goal_i]) < 0.7:
		_given += 1
		_ring_it(marks[_goal_i])
		pony_act(&"rear")
		if _given >= by_tier(4, 5, 6):
			_goal.queue_free()
			_goal = null
			_go_on(&"switch")
			return
		if _given == 2:
			say("Giddyup! I mean, please!")
		_new_goal()
		return
	for k in spikes:
		if flat(kart_at, k.at) < 0.78 or flat(player.global_position, k.at) < 0.42:
			var n: Node3D = k.n
			var tw := n.create_tween()
			tw.tween_property(n, "rotation:x", 0.35, 0.08)
			tw.tween_property(n, "rotation:x", 0.0, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			_spill("Watch the cactus! ...Ow.")
			return
	if _goal_t >= _goal_secs:
		_spill("My granny pulls faster!")


## Over it goes, and he is out.
func _spill(words: String) -> void:
	scene_cue(&"rump_thud", -2.0)
	jolt(0.15)
	pony_up(0.0)
	pony.global_position = on_ground(kart_at - kart_way * 1.5)
	puff(pony.global_position + Vector3(0, 0.3, 0), 1.8, Color(0.85, 0.72, 0.5, 0.9), 0.4, 0.6)
	show_mood(&"dazed", 1.5)
	if misses < 3:
		say(words)
	if _goal != null:
		_goal.queue_free()
		_goal = null
	# (Clear of the spines, both of you.)
	var best := -INF
	var spot := kart_at
	for i in 12:
		var p := on_ground(c + Vector3(cos(TAU * i / 12.0), 0, sin(TAU * i / 12.0)) * 5.0)
		var room := 4.0
		for k in spikes:
			room = minf(room, flat(k.at, p))
		var worth := room * 2.0 - 0.6 * flat(p, kart_at)
		if worth > best and is_open(p, 0.8):
			best = worth
			spot = p
	# (Its shafts along the edge of the field, not into the thorns again.)
	var out := ((spot - c) * Vector3(1, 0, 1)).normalized()
	kart_way = out.cross(Vector3.UP) * (1.0 if out.cross(Vector3.UP).dot(kart_way) > 0.0 else -1.0)
	kart_at = spot
	var tw := kart.create_tween()
	tw.tween_property(kart, "global_transform", Transform3D(Basis.looking_at(-kart_way, Vector3.UP), spot), 0.7).set_trans(Tween.TRANS_QUAD)
	_go_on(&"out")
	fail()


func _switch() -> void:
	if spikes.size() > 0:
		var k: Dictionary = spikes.pop_back()
		puff((k.at as Vector3) + Vector3(0, 0.5, 0), 1.2, Color(0.85, 0.72, 0.5, 0.8), 0.3, 0.5)
		(k.n as Node3D).queue_free()
		return
	if apples.is_empty():
		say("Okay! Now YOU ride.")
		pony_up(0.0)
		pony_to(on_ground(kart_at + kart_way * SHAFT), 6.0)
		_lap_a = atan2(kart_at.z - c.z, kart_at.x - c.x)
		# (He comes to rest wherever there is most room for a heap of hay ahead of him.)
		var best := -INF
		for i in 8:
			var a := _lap_a + TAU * 1.35 + TAU * i / 16.0
			var at := _lap(a) + _along(a) * 4.6
			var room := 20.0
			for m in marks:
				if is_instance_valid(m):
					room = minf(room, flat(m.global_position, at))
			if not is_open(at, 1.2):
				room -= 20.0
			if room > best:
				best = room
				_lap_end = a
		_hay = model(&"ursa_hay", on_ground(_lap(_lap_end) + _along(_lap_end) * 4.6), 0.9)
		_pick_i = 0
		apples.append({})
		return
	if _pick_i < 5:
		var a := _lap_a + 1.5 + (_lap_end - _lap_a - 2.0) * _pick_i / 4.0
		var at := on_ground(_lap(a)) + Vector3(0, BED + 2.55, 0)
		if _pick_i == 0:
			apples.clear()
		var n := model(&"apple", at, 2.6)
		tint(n, GOLD, 0.35)
		apples.append({"n": n, "at": at, "a": a, "cue": ground_cue(on_ground(at), GOLD, 0.8, 1.6)})
		_pick_i += 1
		return
	if st_t < 1.0:
		return
	_from_you = player.global_position
	_go_on(&"ride")


var _pick_i := 0
var _from_you := Vector3.ZERO


func _lap(a: float) -> Vector3:
	return on_ground(c + Vector3(cos(a), 0, sin(a)) * LAP)


func _along(a: float) -> Vector3:
	return Vector3(-sin(a), 0, cos(a))


## He pulls, flat out, round and round; you stand up in it and hop for the apples.
func _ride_on(delta: float) -> void:
	var a := atan2(pony.global_position.z - c.z, pony.global_position.x - c.x)
	var k := clampf(st_t / 0.45, 0.0, 1.0)
	if st_t > 0.45:
		_lap_a += maxf(0.0, wrapf(a - _lap_a, -PI, PI))
		pony_to(_lap(_lap_a + 0.7), 7.0 + minf(st_t, 3.0))
		if st_t - delta <= 0.45:
			say("Hold on to your hat!")
			scene_cue(&"whoosh_by", -6.0)
			show_mood(&"grin", 20.0)
	_trail(pony.global_position, delta)
	if _hop < 0.0 and k >= 1.0 and hopped_off():
		_hop = 0.0
	var up := 0.0
	if _hop >= 0.0:
		_hop += delta / 0.62
		up = 4.0 * _hop * (1.0 - _hop) * 1.1
		if _hop >= 1.0:
			_hop = -1.0
			up = 0.0
			sound(&"delivery_thud", kart_at)
	var seat := kart_at + Vector3(0, BED + up, 0) - kart_way * 0.2
	ride(_from_you.lerp(seat, k) + Vector3(0, sin(k * PI) * 0.8, 0), true)
	ride_facing(atan2(-kart_way.x, -kart_way.z), 0.0, &"")
	for p in apples:
		var n: Node3D = p.n
		if not n.visible:
			continue
		n.rotation.y += delta * 2.5
		if flat(kart_at, p.at) < 1.1 and up > 0.45:
			n.visible = false
			(p.cue as Node3D).visible = false
			_picked += 1
			sound(StringName("dig_gem_%d" % clampi(_picked * 2, 1, 9)), p.at)
			burst(p.at, GOLD, 10, 0.0)
	if _lap_a >= _lap_end - 0.1 or st_t > 16.0:
		# He stops. You do not.
		_fly_from = player.global_position
		pony_to(pony.global_position, 1.0)
		pony_act(&"rear")
		scene_cue(&"fall_whistle", -4.0, 1.2)
		puff(pony.global_position + Vector3(0, 0.2, 0), 2.2, Color(0.85, 0.72, 0.5, 0.9), 0.4, 0.6)
		say("Whoa there!")
		_go_on(&"flung")


func _flung() -> void:
	var k := clampf(st_t / 0.8, 0.0, 1.0)
	var to := _hay.global_position + Vector3(0, 0.95, 0)
	ride(_fly_from.lerp(to, k) + Vector3(0, sin(k * PI) * 2.2, 0), true)
	var way := to - _fly_from
	ride_facing(atan2(-way.x, -way.z), 0.0, &"struggle")
	set_flip(TAU * k)
	if k < 1.0:
		return
	ride_end()
	scene_cue(&"rump_thud")
	scene_cue(&"cc_poomf", -6.0)
	for i in 8:
		var a := TAU * i / 8.0
		puff(to + Vector3(cos(a) * 0.8, 0.2, sin(a) * 0.8), 1.1, Color(1.0, 0.88, 0.45, 0.9), 0.7, 0.7)
	pony_face(to)
	show_mood(&"oh", 1.5)
	_go_on(&"done")


func ride_lost() -> void:
	super()
	if part_now == &"cart" and st in [&"ride", &"flung"]:
		_go_on(&"done")


## (The lens goes after him on his tour, not when he is behind you in the cart.)
func watched() -> Vector3:
	return super() if part_now == &"tour" else Vector3.INF


func can_ask() -> bool:
	return part_now == &"tour" and super()


## His lap is seen whole, from your side of it.
func play_shot() -> Array:
	if part_now == &"cart" and st in [&"ride", &"flung"]:
		return [on_ground(c) + toward * 11.0 + Vector3(0, 6.0, 0), on_ground(c) + Vector3(0, 1.2, 0)]
	if part_now == &"ball" and st == &"over":
		return [pony.global_position + toward * 4.2 + across * 1.2 + Vector3(0, 1.7, 0), pony.global_position + Vector3(0, 1.3, 0)]
	# (From aside and above, the two of you in it. He walks off, and behind you he walked into the lens: it was all hat.)
	if part_now == &"tour" and walking and play_t < LookHere.HELD:
		var both := player.global_position.lerp(pony.global_position, 0.5) + Vector3(0, 0.8, 0)
		var at := LookHere.over(self, both, 8.0, 4.4)
		return [at, both] if at != Vector3.INF else LookHere.opening(self, pony.global_position)
	return []


func _bot_cart(want_win: bool) -> Dictionary:
	if st == &"wait":
		return {"to": _next.global_position}
	if st == &"ride":
		for p in apples:
			var ahead := wrapf(float(p.a) - atan2(kart_at.z - c.z, kart_at.x - c.x), -PI, PI) * LAP
			if (p.n as Node3D).visible and ahead > 0.6 and ahead < 2.8:
				return {"jump": _hop < 0.0}
		return {}
	if st != &"pull":
		return {}
	if not want_win:
		return {"to": spikes[0].at}
	# Round the outside of the cactuses, wide.
	var p := player.global_position
	var to := stops[_goal_i]
	for k in spikes:
		var q := Geometry2D.get_closest_point_to_segment(Vector2(k.at.x, k.at.z), Vector2(p.x, p.z), Vector2(to.x, to.z))
		if q.distance_to(Vector2(k.at.x, k.at.z)) < 1.7:
			var out := (((p + to) * 0.5 - c) * Vector3(1, 0, 1)).normalized()
			if out.length() < 0.5:
				out = toward
			var mid := on_ground(c + out * 6.0)
			if flat(mid, p) > 1.4:
				return {"to": mid}
	return {"to": to + (to - p).normalized() * 0.4}


# --- buckball ----------------------------------------------------------------------------------------

## From where the balls come down to the line he runs on.
const FIELD := 7.0
const SIDE := 3.3
const FLIGHT := 0.72
var pail: Node3D
var ball: Node3D
var weed: Node3D
var goals := 0
var goals_need := 4
var _land := Vector3.ZERO
var _land_cue: Node3D
var _aim: Decal
var _run_t := 0.0
var _weed_t := 0.0
var _bucked_from := Vector3.ZERO
var _fall_secs := 1.5
var _bucked := false


func _kick_off() -> void:
	goals_need = by_tier(3, 4, 5)
	_clear_field()
	pail = model(&"basket", pony.global_position, 0.05)
	ball = model(&"bb_ball", c + Vector3(0, 14, 0), 1.25)
	ball.visible = false
	weed = model(&"ap_tumble", _on_line(0.0), 1.0)
	weed.visible = false
	_aim = ground_cue(_on_line(0.0), GOLD, 1.0, 2.0)
	_aim.visible = false
	say("Now THIS here's buckball!")
	scene_cue(&"g3_tweet", -6.0)
	pony_to(_on_line(0.0), 7.0)
	_go_on(&"ready")


## What of the tour stands on your side of the field goes: the water tower stood between the lens and all of it (filmed
## 2026-12-31).
func _clear_field() -> void:
	for m in marks:
		if not is_instance_valid(m) or (m.global_position - c).dot(toward) < 0.5:
			continue
		puff(m.global_position + Vector3(0, 0.8, 0), 2.4, Color(0.85, 0.72, 0.5, 0.9), 0.5, 0.6)
		var body: Node = m.get_meta(&"solid") if m.has_meta(&"solid") else null
		if is_instance_valid(body):
			body.queue_free()
		var tw := m.create_tween()
		tw.tween_property(m, "scale", Vector3.ONE * 0.02, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(m.hide)


## On his line, `x` to the side of its middle.
func _on_line(x: float) -> Vector3:
	return on_ground(c - toward * (FIELD - 3.0) + across * x)


## Where he is `ahead` seconds from now.
func _his_x(ahead := 0.0) -> float:
	return SIDE * sin(_run_t + ahead * _run_rate())


func _run_rate() -> float:
	return (by_tier(0.95, 1.15, 1.35) + 0.12 * goals) * (0.75 if eased else 1.0)


func _weed_x(ahead := 0.0) -> float:
	return 3.6 * sin(_weed_t * 0.9 + ahead * 0.9 + 1.0)


func _buckball(delta: float) -> void:
	if st != &"ready" and st != &"over":
		_run_t += delta * _run_rate()
		# (On his own legs, a little after a point that runs ahead of him.)
		pony_to(_on_line(_his_x(0.17)), 12.0)
		if weed.visible:
			_weed_t += delta
			var at := on_ground(c - toward * (FIELD * 0.5 - 3.0) + across * _weed_x())
			weed.global_position = at + Vector3(0, 0.55 + 0.25 * absf(sin(_weed_t * 5.0)), 0)
			weed.rotation += Vector3(0.6, 0.2, 2.4 * cos(_weed_t * 0.9 + 1.0)) * delta * 2.0
	if st != &"over":
		pail.global_position = pony.global_position + Vector3(0, 1.22, 0)
		pail.scale = Vector3.ONE * move_toward(pail.scale.x, 0.72, delta * 3.0)
	match st:
		&"ready":
			if st_t > 1.0 and not pony.call("is_dashing") or st_t > 3.0:
				_run_t = 0.0
				_toss()
		&"falling":
			var k := clampf(st_t / _fall_secs, 0.0, 1.0)
			ball.global_position = _land + Vector3(0, 0.35 + 11.0 * (1.0 - k * k), 0)
			ball.rotation.x += delta * 5.0
			drop_fill(_land_cue, k)
			if k >= 1.0:
				_land_cue.queue_free()
				scene_cue(&"pinkie_boing", -10.0, 1.2)
				_aim.global_position = _on_line((_land - c).dot(across))
				_aim.visible = true
				_go_on(&"bounce")
		&"bounce":
			# It hops on the spot, lower and lower. While it hops it is yours.
			ball.global_position = _land + Vector3(0, 0.35 + absf(sin(st_t * 4.2)) * maxf(0.12, 0.9 - 0.16 * st_t), 0)
			ball.rotation.x += delta * 2.0
			_aim.scale = Vector3.ONE * (1.0 + 0.12 * sin(st_t * 8.0))
			if eased:
				GroundCueScript.set_color(_aim, Color(0.5, 1.0, 0.5) if _good() else GOLD)
			if st_t > by_tier(7.5, 6.0, 5.0):
				_wide("It ain't gonna buck itself!")
		&"kicked":
			# (Down to where her hooves will be.)
			ball.global_position = ball.global_position.lerp(_land + Vector3(0, 0.75, 0), 0.3)
			if st_t >= Pose.HIT:
				_off_it_goes()
		&"shot":
			_shot(delta)
		&"scored", &"missed":
			if st_t > (0.7 if st == &"scored" else 1.0):
				_toss()
		&"over":
			_over(delta)


func _good() -> bool:
	var x := (_land - c).dot(across)
	return absf(_his_x(Pose.HIT + FLIGHT) - x) < _wideness() and not (weed.visible and absf(_weed_x(Pose.HIT + FLIGHT * 0.5) - x) < 0.8)


func _wideness() -> float:
	return by_tier(1.25, 1.1, 0.95) * (1.25 if eased else 1.0)


## Up there somewhere, and coming down.
func _toss() -> void:
	var x := randf_range(1.2, 2.6) * (1.0 if randf() < 0.5 else -1.0)
	_land = on_ground(c + toward * randf_range(2.4, 3.8) + across * x)
	_land_cue = drop_cue(_land, true, 1.1)
	_fall_secs = by_tier(1.5, 1.25, 1.05)
	ball.visible = true
	ball.scale = Vector3.ONE * 1.25
	_bucked = false
	scene_cue(&"fall_whistle", -14.0, 1.4)
	_go_on(&"falling")


func can_act() -> bool:
	return part_now == &"ball" and st == &"bounce" and flat(player.global_position, _land) < 1.9


func act() -> void:
	if not can_act():
		return
	_aim.visible = false
	Pose.kick_at(player, _land, 1.2)
	_go_on(&"kicked")


func _off_it_goes() -> void:
	_bucked_from = ball.global_position
	scene_cue(&"bonk", -2.0, 0.8)
	sound(&"boom_launch", _bucked_from)
	jolt(0.1)
	burst(_bucked_from, GOLD, 6, 0.0)
	_go_on(&"shot")


func _shot(delta: float) -> void:
	var x := (_land - c).dot(across)
	var k := clampf(st_t / FLIGHT, 0.0, 1.0)
	var to := _on_line(x) + Vector3(0, 1.7, 0)
	ball.global_position = _bucked_from.lerp(to, k) + Vector3(0, sin(k * PI) * 1.4, 0)
	ball.rotation.x -= delta * 16.0
	# (In the weed's way half over: back it comes.)
	if weed.visible and k > 0.45 and k - delta / FLIGHT <= 0.45 and absf(_weed_x() - x) < 0.8:
		puff(ball.global_position, 1.6, Color(0.85, 0.72, 0.5, 0.9), 0.4, 0.5)
		_wide("Dang tumbleweeds.")
		return
	if k < 1.0:
		return
	if minf(absf(_his_x() - x), absf((pony.global_position - c).dot(across) - x)) > _wideness():
		puff(on_ground(to) + Vector3(0, 0.4, 0), 1.4, Color(0.85, 0.72, 0.5, 0.9), 0.3, 0.5)
		_wide(["Lead me, partner!", "I was RIGHT over there!"][misses % 2])
		return
	goals += 1
	ball.visible = false
	pail.scale = Vector3.ONE * 1.0
	sound(StringName("dig_gem_%d" % clampi(goals * 2, 1, 9)), to)
	scene_cue(&"applause", -12.0)
	burst(to, GOLD, 12, 0.05)
	if goals >= goals_need:
		_go_on(&"over")
		scene_cue(&"cc_poomf", -2.0)
		jolt(0.15)
		return
	if goals == 2 and tier > 0 and not weed.visible:
		weed.visible = true
		_weed_t = 0.0
		say("Ooh, she plays too!")
		show_mood(&"grin", 2.0)
	elif goals == 1:
		show_mood(&"grin", 2.0)
	_go_on(&"scored")


func _wide(words: String) -> void:
	_aim.visible = false
	if ball.visible:
		var tw := ball.create_tween()
		tw.tween_property(ball, "global_position", on_ground(ball.global_position + across * 1.6 - toward * 1.0) + Vector3(0, 0.3, 0), 0.5)
		tw.tween_property(ball, "scale", Vector3.ONE * 0.05, 0.3)
	if misses < 3:
		say(words)
	_go_on(&"missed")
	fail()


## The last one goes in so hard that the basket comes down over his ears.
func _over(_delta: float) -> void:
	var k := clampf(st_t / 0.6, 0.0, 1.0)
	var v: Node3D = pony.get(&"visuals")
	var head := pony.global_position + Vector3(0, 1.55, 0) + (v.global_basis.z.normalized() * -0.45 if v != null else Vector3.ZERO)
	pail.global_position = (pony.global_position + Vector3(0, 1.22, 0)).lerp(head + Vector3(0, 0.75, 0), k) + Vector3(0, sin(k * PI) * 1.6, 0)
	pail.rotation.x = PI * k
	pail.scale = Vector3.ONE * lerpf(1.0, 0.85, k)
	if st_t < 1.0:
		if pony.call("is_dashing"):
			pony_to(pony.global_position, 1.0)
		pony_face(player.global_position)
		return
	if st_t - get_physics_process_delta_time() < 1.0:
		scene_cue(&"rump_thud", -8.0, 1.4)
		say("Mmmmpleloosa!" if misses < 3 else "Mmf. Good game.")
		pony_act(&"rear")
	if st_t > 1.7:
		win()


func _bot_ball(want_win: bool) -> Dictionary:
	if st in [&"falling", &"bounce"]:
		if not want_win and st == &"bounce":
			return {"to": _land, "act": can_act() and not _good()}
		return {"to": _land + toward * 1.0, "look": _on_line(0.0) + Vector3(0, 1, 0), "act": st == &"bounce" and st_t > 0.2 and _good()}
	return {}


# --- pieces ---------------------------------------------------------------------------

## He turns round and you are not there: back to the last stop.
func _lost() -> void:
	pony_act(&"startle")
	say("Y'all keep up now!")
	fail()


## Where he is off to next.
func _light_next() -> void:
	_next.global_position = on_ground(stops[_stop(leg)])


## You ran up to it: round it goes, each a note higher.
func _ring_it(m: Node3D) -> void:
	_rung = true
	sound(StringName("dig_gem_%d" % clampi(leg, 1, 9)), m.global_position)
	burst(m.global_position + Vector3(0, 1.3, 0), Color(1.0, 0.85, 0.3), 8, 0.0)
	var tw := m.create_tween()
	tw.tween_property(m, "rotation:y", m.rotation.y + TAU, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _go(i: int) -> void:
	walking = true
	# (A moment to come round from what he just showed you, which is solid.)
	out_t = -1.0
	var fast := i >= 1
	if fast:
		# He cannot wait to show you the rest: up he rears, and he gallops it.
		scene_cue(&"whoosh_by", -8.0, 1.2)
		puff(on_ground(pony.global_position) + Vector3(0, 0.2, 0), 1.6, Color(0.85, 0.72, 0.5, 0.9))
		show_mood(&"grin", 3.0)
	pony_to(stops[_stop(i)], speed * (2.0 if i >= STOPS else (1.75 if fast else 1.0)))


## Round the four, then across the middle and back.
func _stop(i: int) -> int:
	return i if i < STOPS else [1, 3, 0][(i - STOPS) % 3]


func _arrive() -> void:
	walking = false
	_rung = false
	presenting = 1.0
	var m := marks[_stop(leg)]
	pony_face(m.global_position)
	pony_act(&"rear")
	sound(&"sparkle", m.global_position)
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3(1.2, 1.2, 1.2), 0.15)
	tw.tween_property(m, "scale", Vector3.ONE, 0.25)


func _follow_ring() -> void:
	if pony != null:
		ring.global_position = on_ground(pony.global_position) + Vector3(0, 0.05, 0)


## Appleloosa, in four props: a cactus, the water tower, an apple cart, the town sign.
## A cactus, a water tower, an apple cart, the town sign, each turned to face the tour.
func _landmark(i: int, at: Vector3, front: Vector3) -> Node3D:
	# Solid: you ran through the cart and stood inside the tower (filmed 2026-12-25).
	var body := StaticBody3D.new()
	body.collision_layer = PROPS_MASK
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = [0.4, 0.95, 0.85, 0.5][i]
	cyl.height = 3.0
	cs.shape = cyl
	body.add_child(cs)
	# (The lens goes by it, and the wood between it and her is cut away: toon.gdshader.)
	body.add_to_group(&"lens_passes")
	add_child(body)
	body.global_position = at + Vector3(0, 1.5, 0)
	gives_way(body)
	var m := model([&"cactus", &"water_tower", &"apple_cart", &"town_sign"][i], at, 1.0, front)
	m.set_meta(&"solid", body)
	return m
