extends "res://char_games/char_game.gd"
## STARLIGHT GLIMMER: teleport magic. She goes up in light, and the light flies: a streak of stars
## over the grass to where she will come out. Several places glow; only one has the streak end in
## it. Be standing there when she pops out and you are nose to nose. Anywhere else, she laughs and
## goes again (soft fail). No button: watch, and be there first.
##   1. One streak, a few times, each quicker than the last.
##   2. TWO: one in her colors, one with no color in it at all. In the gray one there is an equals sign.
##   3. You had her every time. So she has it again: the dial opens over her, and everything you two just did runs
##      backwards. This time she goes without a streak. But you have seen where she comes out.
##   4. "I like... kites."
## THE SHOW (galleries looked at 2026-12-25). The Cutie Re-Mark, Part 1: a round teal light under the ceiling with a white
## dial turning in it, a star in the middle and a ring of blocks round that; she rises into it upright, legs hanging, in
## a teal glow, smirking down over her shoulder; next everypony is back where they were. The Cutie Map, Part 2: two slate
## bars where a mark should be, on everypony, and her own under the paint. Rock Solid Friendship: asked what she likes, she
## grins with all her teeth and one ear down, "I like... kites"; hers is three pale blue boxes in a row on dark sticks,
## and the spool hangs in the glow of her horn.
## (Rewritten 2026-12-22: it was "walk up to her, press E", three times. 2026-12-25: 2, 3 and 4 are new.)

const LookHere := preload("res://world/look_here.gd")
const Kit := preload("res://systems/game_kit.gd")
const NEED := 4
const HERE := 1.7
const TEAL := Color(0.35, 0.95, 0.85)
const VIOLET := Color(0.8, 0.45, 1.0)

static var ask_seed := -1
var turn := 0
var rng := RandomNumberGenerator.new()
var c := Vector3.ZERO
var spots: Array[Vector3] = []
var cues: Array[Node3D] = []
var hits := 0
var need := NEED
## tag, two (streaks), spell (it all runs backwards), again (no streak), kite
var _mode: StringName = &"tag"
var sub: StringName = &""
var sub_t := 0.0
var twos := 2
## The one with nobody in it (-1: there is none).
var false_i := -1
var fly: Kit.Flight
var true_i := 0
var from := Vector3.ZERO
## gap (she stands there), fly (she is the streak), over (she has popped out)
var st: StringName = &"gap"
var st_t := 0.0
var pop_at := 2.0
var slack := 1.1
const FLY := 0.75
## Stood where she is coming out, this long: she comes out. (She kept you standing there till her time was up, 2026-12-25.)
const READY := 0.25
## Nose to nose, then off she goes again: a breath after you had her, a longer one if you did not.
var _gap := 1.0
var _here := 0.0
var _glint_t := 0.0
var _set := false
var _demo := 0


func begin() -> void:
	timeout = 44.0
	show_seconds = 4.4
	turn = ask_seed if ask_seed >= 0 else randi() % 1000
	rng.seed = 11 + turn
	need = by_tier(3, 4, 4)
	twos = by_tier(2, 2, 3)
	slack = by_tier(1.3, 1.1, 0.8)


func arena_size() -> float:
	return 7.0


## (Her five places are all round you.)
func stands_back() -> float:
	return 7.0


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		c = arena(arena_size())
		pony_to(c, 5.0)
		fly = Kit.Flight.new(pony, false)
		for i in 5:
			var a := TAU * i / 5.0 + 0.4 + 0.42 * (turn % 3)
			spots.append(open_spot(c + Vector3(sin(a), 0, cos(a)) * 5.6, 1.0, 3.0, spots, 3.5))
			var q := ground_cue(spots[i], TEAL, 1.5, 2.8)
			q.visible = false
			cues.append(q)
		_jobs = [
			func() -> void:
				dial = model(&"sg_dial", c, 1.0)
				tint(dial, TEAL, 0.7)
				dial.visible = false,
			func() -> void:
				kite = model(&"sg_kite", c, 1.25)
				kite.visible = false,
			func() -> void:
				spool = model(&"sg_spool", c, 1.0)
				spool.visible = false,
			func() -> void:
				for i in 2:
					var e := model(&"sg_equal", c, 1.0)
					e.visible = false
					equals.append(e),
		] as Array[Callable]
		for id in HER_SOUNDS:
			_jobs.append(SceneSound.stream.bind(id))
	super(delta, dist)
	if not _jobs.is_empty():
		(_jobs.pop_front() as Callable).call()
	if not done and _tape_on:
		_record()



## Every sound she will want, read one a frame at the start: the first of a kind used to stop the picture.
const HER_SOUNDS: Array[StringName] = [&"spin_swish", &"pop_up", &"rock_plonk", &"hush", &"okay_sparkle", &"fall_whistle", &"whoosh_by"]

var _jobs: Array[Callable] = []


## Gone, in a flash; every place there is glows.
func _vanish(to: int, wait: float) -> void:
	true_i = to
	from = pony.global_position
	burst(from + Vector3(0, 1.0, 0), VIOLET, 12, 0.0)
	scene_cue(&"spin_swish", -5.0, 1.4)
	pony.visible = false
	st = &"fly"
	st_t = 0.0
	_here = 0.0
	pop_at = wait
	false_i = -1
	if _mode == &"two":
		# Somewhere else altogether, and not on the way to her.
		var best := -9.0
		for i in spots.size():
			if i == to or flat(spots[i], from) < 1.5:
				continue
			var n := absf(angle_difference(atan2((spots[i] - from).x, (spots[i] - from).z), atan2((spots[to] - from).x, (spots[to] - from).z))) + rng.randf() * 0.5
			if n > best:
				best = n
				false_i = i
	_tape.clear()
	_tape_on = _mode == &"two" and hits >= need + twos - 1
	for q in cues:
		q.visible = true


func _pop_out() -> void:
	var at := spots[true_i]
	pony.visible = true
	pony.global_position = at
	pony_to(at, 1.0)
	pony_face(player.global_position)
	burst(at + Vector3(0, 1.0, 0), TEAL, 12, 0.08)
	magic(0.7, [], true)
	scene_cue(&"pop_up", -3.0, 1.1)
	for i in cues.size():
		cues[i].visible = false
		if i != true_i:
			puff(spots[i] + Vector3(0, 0.3, 0), 0.8, Color(0.6, 0.95, 0.9, 0.5), 0.8, 0.6)
	if false_i >= 0:
		_equals(spots[false_i])
	st = &"over"
	st_t = 0.0


var equals: Array[Node3D] = []
var _eq := 0


## All of them the same.
func _equals(at: Vector3) -> void:
	_eq = (_eq + 1) % equals.size()
	var e := equals[_eq]
	e.visible = true
	var way := (player.global_position - at) * Vector3(1, 0, 1)
	var b := Basis.looking_at(-way.normalized(), Vector3.UP) if way.length() > 0.3 else Basis()
	e.global_transform = Transform3D(b.scaled(Vector3.ONE * 0.05), at + Vector3(0, 0.35, 0))
	scene_cue(&"rock_plonk", -8.0, 0.7)
	puff(at + Vector3(0, 0.6, 0), 1.6, Color(0.75, 0.75, 0.8, 0.9), 0.4, 0.6)
	var tw := e.create_tween()
	tw.tween_property(e, "scale", Vector3.ONE * 1.1, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.9)
	tw.tween_property(e, "scale", Vector3.ONE * 0.05, 0.25)
	tw.tween_callback(func() -> void: e.visible = false)


## The streak: up off the grass and down into the place she will be; then that light simmers with
## the rest and tells you nothing.
func _streak(delta: float) -> void:
	var k := clampf(st_t / FLY, 0.0, 1.0)
	_glint_t -= delta
	# (A bright head on it: which end was the end nobody could say. It is gone once it is down.)
	if _head == null:
		_head = glow_sprite(&"star", from, 2.4, Color(1.0, 0.95, 0.7))
	_head.visible = k < 1.0
	_head.global_position = _along(k)
	if k < 1.0:
		while _glint_t <= 0.0:
			_glint_t += 0.016
			_bit(_along(k), VIOLET.lerp(TEAL, k).lightened(0.25))
			if false_i >= 0:
				_bit(from.lerp(spots[false_i], k) + Vector3(0, 1.0 + 1.5 * sin(k * PI) - 0.6 * k, 0), Color(0.6, 0.6, 0.66))
	elif _glint_t <= 0.0:
		_glint_t = 0.07
		glint(spots[randi() % spots.size()] + Vector3(0, 1.0, 0), TEAL)
	for i in cues.size():
		var p := 1.0 + 0.12 * sin(t * 7.0 + i)
		cues[i].scale = Vector3(p, 1, p)


func _along(k: float) -> Vector3:
	return from.lerp(spots[true_i], k) + Vector3(0, 1.0 + 1.5 * sin(k * PI) - 0.6 * k, 0)


var _head: Sprite3D


func _bit(at: Vector3, color: Color) -> void:
	var s := glow_sprite(&"star", at + Vector3(randf_range(-0.12, 0.12), randf_range(-0.12, 0.12), randf_range(-0.12, 0.12)),
		randf_range(0.4, 0.75), color)
	var tw := s.create_tween()
	# (Her first one hangs there: you are to see what a trail is. It was gone before a stranger had found her, 2026-12-31.)
	tw.tween_property(s, "scale", Vector3.ZERO, 2.4 if phase == &"show" or hits + misses == 0 else 0.6)
	tw.tween_callback(s.queue_free)


func demo(delta: float, s: float) -> void:
	if _demo == 0 and s > 0.1:
		magic(0.8)
	if _demo == 0 and s > 0.6:
		_demo = 1
		say("Catch me if you can.")
		_vanish(_far_from(pony.global_position), 2.3)
	if st == &"fly":
		st_t += delta
		_streak(delta)
		if st_t >= pop_at:
			_pop_out()
			pony_act(&"hop")


func show_from() -> Vector3:
	# (Clear of you: before the lens you were a dotted ghost over all of it.)
	return LookHere.over(self, c + Vector3(0, 0.9, 0), 9.5, 4.6) if not spots.is_empty() else Vector3.INF


func demo_focus() -> Vector3:
	if st == &"fly":
		return from.lerp(spots[true_i], clampf(st_t / FLY, 0.0, 1.0)) + Vector3(0, 0.9, 0)
	return pony.global_position + Vector3(0, 0.9, 0)


func start_play() -> void:
	pony.visible = true
	st = &"gap"
	st_t = 0.0


## One you must run to: not beside you, nor where she stands.
func _far_from(p: Vector3) -> int:
	var ok: Array[int] = []
	var best := 0
	for i in spots.size():
		var d := flat(spots[i], p)
		if d > 4.0 and flat(spots[i], pony.global_position) > 1.5:
			ok.append(i)
		if d > flat(spots[best], p):
			best = i
	# (The first ones near enough to run to with a look round first; right across comes later.)
	if hits < 2 and phase == &"play" and ok.size() > 1:
		ok.sort_custom(func(a: int, b: int) -> bool: return flat(spots[a], p) < flat(spots[b], p))
		ok.resize(ceili(ok.size() * 0.5))
	return ok[randi() % ok.size()] if not ok.is_empty() else best


func step(delta: float, _dist: float) -> void:
	st_t += delta
	sub_t += delta
	if _mode in [&"spell", &"kite"]:
		if _mode == &"spell":
			_spell(delta)
		else:
			_flies_it(delta)
		return
	match st:
		&"gap", &"over":
			if st_t > _gap - 0.45:
				magic(0.6)
			if st_t >= _gap:
				var i := _far_from(player.global_position)
				var run := maxf(flat(player.global_position, spots[i]) - HERE, 0.0) / 5.2 + 0.6 * turn_secs(spots[i])
				if _mode == &"again":
					# The same as it was. She does not think you were looking.
					i = true_i
					run = maxf(flat(player.global_position, spots[i]) - HERE, 0.0) / 5.2 + 0.6 * turn_secs(spots[i]) + 0.8
				# (Two to tell apart: a moment more for that, the first time most.)
				var look := (0.55 if hits == need else 0.3) if _mode == &"two" else 0.0
				_vanish(i, FLY * 0.5 + run + look + slack * (1.0 - 0.09 * mini(hits, 4)) * (1.7 if eased else 1.0))
		&"fly":
			if _mode == &"again":
				_all_alike(delta)
			else:
				_streak(delta)
			var here := st_t > FLY and flat(player.global_position, spots[true_i]) <= HERE and player_speed() < 1.0
			_here = _here + delta if here else 0.0
			if st_t >= maxf(pop_at, FLY) or _here > READY:
				_pop_out()
				if flat(player.global_position, spots[true_i]) <= HERE:
					_caught_her()
				else:
					_gap = 1.0
					pony_act(&"laugh")
					if _mode == &"again":
						say("Same as last time!")
					elif misses < 2:
						say("Over here!")
					fail()


func _caught_her() -> void:
	hits += 1
	_gap = 0.4
	pony_act(&"startle")
	sound(&"sparkle")
	burst(pony.global_position.lerp(player.global_position, 0.5) + Vector3(0, 1.2, 0), Color(1.0, 0.9, 0.5), 12, 0.2)
	if _mode == &"again":
		show_mood(&"gasp", 1.6)
		say("How did you KNOW?")
		_mode = &"kite"
		_go(&"oh")
	elif hits >= need + twos:
		_mode = &"spell"
		_go(&"hush")
	elif hits == need:
		_mode = &"two"
		_gap = 1.5
		say("Okay. Which one's me?")
		show_mood(&"smug", 2.0)


func _go(to: StringName) -> void:
	sub = to
	sub_t = 0.0


func _tick(at: float, delta: float) -> bool:
	return sub_t >= at and sub_t - delta < at


# --- it all runs backwards ----------------------------------------------------------------

var dial: Node3D
## What the two of you did since she last went: [you, your way, she, seen, how far her light had come]
var _tape: Array = []
var _tape_on := false
var _at := 0.0
var _her := Vector3.ZERO
var _yaw := 0.0
const HOVER := 1.25
const OVER := 4.3
const TAPE := 420


func _record() -> void:
	if _tape.size() >= TAPE:
		_tape.pop_front()
	var w := way_of(player)
	_tape.append([player.global_position, atan2(-w.x, -w.z), pony.global_position, pony.visible, st_t / FLY if st == &"fly" else -1.0])


func _open_dial(k: float) -> void:
	dial.visible = k > 0.01
	if k > 0.01:
		dial.global_transform = Transform3D(Basis(Vector3.UP, t * -2.4).scaled(Vector3(k, 1.0, k) * 1.15), _her + Vector3(0, OVER, 0))


func _spell(delta: float) -> void:
	match sub:
		&"hush":
			_tape_on = false
			if sub_t <= delta * 1.5:
				_her = pony.global_position
				_her.y = ground(_her.x, _her.z)
				var w := way_of(pony)
				_yaw = atan2(-w.x, -w.z)
				show_mood(&"angry", 1.2)
				scene_cue(&"hush", -4.0)
			if _tick(0.7, delta):
				say("Hmph. Let's see that again.")
				show_mood(&"smug", 4.0)
			if sub_t > 0.45:
				_make_room(delta)
			if sub_t > 1.2:
				fly.hold(&"idle")
				_go(&"rises")
				magic(4.5, [], true)
				scene_cue(&"spin_swish", 0.0, 0.5)
		&"rises":
			# Upright, legs hanging, and the dial over her.
			var k := smoothstep(0.0, 1.1, sub_t)
			# (Round to face whoever is looking: smirking down over her shoulder.)
			var to_lens := _to_lens()
			_yaw = lerp_angle(_yaw, atan2(-to_lens.x, -to_lens.z) + 0.5, 1.0 - exp(-4.0 * delta))
			fly.put(_her + Vector3(0, HOVER * k + 0.06 * sin(t * 3.0) * k, 0), _yaw, 0.55 * k)
			_open_dial(smoothstep(0.1, 0.9, sub_t))
			_teal(delta)
			if _tick(0.5, delta):
				scene_cue(&"okay_sparkle", -2.0, 0.6)
				jolt(0.12)
			if sub_t > 1.6:
				_go(&"back")
				_at = _tape.size() - 1.0
				scene_cue(&"fall_whistle", -5.0, 0.6)
		&"back":
			# At more than twice the pace, the last of it first.
			var was := _at
			_at -= delta * 60.0 * maxf(2.3, _tape.size() / 140.0) * (0.35 + 0.65 * smoothstep(0.0, 0.4, sub_t))
			var i := clampi(int(_at), 0, _tape.size() - 1)
			if not _tape.is_empty():
				var f: Array = _tape[i]
				ride(f[0], true)
				ride_facing(f[1])
				pony.visible = f[3]
				fly.put(f[2], _yaw)
				for q in cues:
					q.visible = not bool(f[3])
				if float(f[4]) >= 0.0 and float(f[4]) <= 1.0:
					_bit(_along(f[4]), TEAL.lerp(VIOLET, 1.0 - float(f[4])).lightened(0.25))
			_open_dial(1.0)
			if int(was / 26.0) != int(_at / 26.0):
				scene_cue(&"rock_plonk", -12.0, 1.8)
			if _at <= 0.0:
				_go(&"shut")
		&"shut":
			var k := smoothstep(0.0, 0.5, sub_t)
			_open_dial(1.0 - k)
			for q in cues:
				q.visible = false
			pony.visible = true
			if _tick(delta * 0.5, delta) or sub_t <= delta:
				ride_end()
				if not _tape.is_empty():
					pony.global_position = _tape[0][2]
				fly.let_go(ground(pony.global_position.x, pony.global_position.z))
				pony_to(pony.global_position, 1.0)
				pony_face(player.global_position)
				burst(pony.global_position + Vector3(0, 1.0, 0), TEAL, 14, 0.0)
				jolt(0.2)
			if _tick(0.5, delta):
				say("And... from the top!")
				pony_act(&"laugh")
			if sub_t > 1.5:
				_mode = &"again"
				_tape.clear()
				st = &"gap"
				st_t = 0.0
				_gap = 0.5


func _teal(delta: float) -> void:
	_glint_t -= delta
	if _glint_t <= 0.0:
		_glint_t = 0.05
		var a := randf() * TAU
		glint(pony.global_position + Vector3(sin(a) * 0.7, randf_range(0.1, 1.7), cos(a) * 0.7), TEAL)


## Nothing flies. They all glow the same.
func _all_alike(delta: float) -> void:
	_glint_t -= delta
	if _glint_t <= 0.0:
		_glint_t = 0.07
		glint(spots[randi() % spots.size()] + Vector3(0, 1.0, 0), TEAL)
	for i in cues.size():
		var p := 1.0 + 0.12 * sin(t * 7.0 + i)
		cues[i].scale = Vector3(p, 1, p)


# --- kites --------------------------------------------------------------------------------

var kite: Node3D
var spool: Node3D
var _line: MeshInstance3D


func _flies_it(delta: float) -> void:
	var her := pony.global_position
	var away := (her - player.global_position) * Vector3(1, 0, 1)
	away = away.normalized() if away.length() > 0.3 else Vector3.FORWARD
	if sub == &"oh":
		if _tick(1.2, delta):
			show_mood(&"coy", 1.6)
			say("Um. So. I like... kites.")
		if sub_t > 2.2:
			_go(&"up")
			_yaw = atan2(away.x, away.z)
			_her = on_ground(her) + away * 0.4
			kite.visible = true
			spool.visible = true
			_line = Kit.rope(self)
			magic(4.0, [spool])
			scene_cue(&"whoosh_by", -4.0, 0.8)
			show_mood(&"happy", 5.0)
			ride(player.global_position, true)
		return
	var k := 1.0 - pow(1.0 - clampf(sub_t / 1.8, 0.0, 1.0), 2.0)
	var side := away.cross(Vector3.UP)
	var at := _her + away * lerpf(1.2, 4.6, k) + side * (0.7 * sin(t * 1.3)) + Vector3(0, lerpf(0.8, 5.6, k) + 0.25 * sin(t * 2.1), 0)
	kite.global_transform = Transform3D((Basis.looking_at(-away, Vector3.UP) * Basis.from_euler(Vector3(0.45 + 0.1 * sin(t * 2.0), 0.12 * sin(t * 1.3), 0.22 * sin(t * 1.3 + 0.7)))).scaled(Vector3.ONE * lerpf(0.4, 1.25, minf(k * 2.0, 1.0))), at)
	spool.global_transform = Transform3D(Basis.looking_at(-away, Vector3.UP) * Basis(Vector3.RIGHT, -sub_t * 9.0 * (1.0 - k * 0.8)), her + away * 0.95 + side * 0.35 + Vector3(0, 1.25 + 0.04 * sin(t * 3.0), 0))
	Kit.draw_rope(_line, Kit.slack(spool.global_position, kite.global_transform * Vector3(0, -1.05, 0.1), 0.35 * k, 0.0, t), 0.012)
	ride(player.global_position, true)
	ride_facing(atan2(-away.x, -away.z), 0.12)
	pony_face(kite.global_position)
	if int(sub_t / 0.35) != int((sub_t - delta) / 0.35):
		glint(spool.global_position, TEAL)
	if _tick(2.0, delta):
		pony_act(&"hop")
	if sub_t > 3.6:
		ride_end()
		say("Not bad. Not bad at all.")
		win()


## From her to where she is seen from as she goes up.
func _to_lens() -> Vector3:
	var way := ((c - _her) * Vector3(1, 0, 1)).normalized()
	return way * 6.2 + way.cross(Vector3.UP) * 2.6


## You are nose to nose with her: a step or two to the side, or she goes up through the picture of you.
func _make_room(delta: float) -> void:
	var out := _to_lens().normalized()
	var side := out.cross(Vector3.UP)
	if ((player.global_position - _her) as Vector3).dot(side) < 0.0:
		side = -side
	var to := on_ground(_her + side * 2.3 + out * 0.3)
	if flat(player.global_position, to) < 0.05 or not is_open(to, 0.5):
		return
	var p := player.global_position.move_toward(to, 4.5 * delta)
	p.y = ground(p.x, p.z) + 0.05
	player.global_position = p


var _open_way := Vector3.ZERO
var _open_look := Vector3.INF


func play_shot() -> Array:
	var up := Vector3.UP
	shot_fades = false
	if _mode == &"tag" and hits + misses == 0:
		# (Her five places are all round you: strangers saw two rings, no pony and no trail, 2026-12-31.)
		if _open_way == Vector3.ZERO:
			_open_way = ((player.global_position - c) * Vector3(1, 0, 1)).normalized()
			if _open_way == Vector3.ZERO:
				_open_way = Vector3.BACK
		# (On her, and then along with her trail to where it comes down.)
		var to := spots[true_i].lerp(from, 0.35) if st == &"fly" else pony.global_position
		_open_look = to if _open_look == Vector3.INF else _open_look.lerp(to, 1.0 - exp(-3.0 * get_process_delta_time()))
		return [on_ground(c + _open_way * 10.5) + up * 5.4, _open_look.lerp(c, 0.3) + up * 0.8]
	if _mode == &"spell":
		var way := ((c - _her) * Vector3(1, 0, 1)).normalized()
		if sub == &"rises" or sub == &"hush" and sub_t > 0.5:
			return [_her + _to_lens() + up * 0.9, _her + up * 2.3]
		if sub in [&"back", &"shut"]:
			var mid := c.lerp(player.global_position, 0.6)
			mid.y = c.y
			return [mid + way.rotated(up, 0.5) * 9.0 + up * 5.0, mid + up * 0.7]
	if _mode == &"kite":
		var her := pony.global_position
		var away := ((her - player.global_position) * Vector3(1, 0, 1)).normalized()
		if sub == &"oh" and sub_t > 0.9:
			# (From beside the two of you: from behind you it was your own head.)
			return [her - away * 1.0 + away.cross(up) * 3.1 + up * 1.4, her + up * 1.15]
		if sub == &"up":
			return [player.global_position - away * 4.4 + away.cross(up) * 2.2 + up * 0.8, her + away * 1.0 + up * 2.9]
	return []


func reset_round() -> void:
	pass


## Taken off by something else in the middle of it: that part is over, and she is on her own legs.
func ride_lost() -> void:
	super()
	if done:
		return
	if _mode == &"spell":
		_go(&"shut")
	elif _mode == &"kite" and sub == &"up":
		sub_t = maxf(sub_t, 3.6)


## A last wink out of sight, and back at your side.
func ending(s: float, d: float) -> void:
	if _on_beat(3, s, 0.02) and kite != null and kite.visible:
		# (She winds it in with a wink.)
		puff(kite.global_position, 2.2, Color(0.7, 0.95, 0.95, 0.9))
		burst(kite.global_position, TEAL, 12, 0.0)
		kite.visible = false
		spool.visible = false
		Kit.no_rope(_line)
	if _on_beat(2, s, 0.05):
		magic(1.6, [], true)
	if _on_beat(0, s, 0.55):
		burst(pony.global_position + Vector3(0, 1, 0), VIOLET, 10, 0.0)
		scene_cue(&"spin_swish", -5.0, 1.5)
		pony.visible = false
	if _on_beat(1, s, 0.85):
		var you := player.global_position
		var at := you + ((pony.global_position - you) * Vector3(1, 0, 1)).normalized() * 2.4
		pony.global_position = at + Vector3(0, 0.05, 0)
		pony.visible = true
		pony_face(you)
		pony_act(&"hop")
		burst(at + Vector3(0, 1, 0), TEAL, 12, 0.1)
		scene_cue(&"pop_up", -3.0, 1.2)
		hearts(4)


func can_ask() -> bool:
	return _mode == &"tag" and super()


func _exit_tree() -> void:
	if pony != null and is_instance_valid(pony):
		if fly != null:
			fly.done()
		pony.visible = true
	super()


func count() -> String:
	match _mode:
		&"tag":
			return "%d/%d" % [mini(hits, need), need]
		&"two":
			return "%d/%d" % [clampi(hits - need, 0, twos), twos]
	return ""


func task() -> String:
	match _mode:
		&"two":
			return "Follow color, not the gray trail"
		&"spell":
			return "Watch her spell"
		&"again":
			return "Run where she went before"
		&"kite":
			return "Look at her kite"
	return "Run where her trail lands"


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play" or not want_win or st != &"fly":
		return {}
	return {"to": spots[true_i], "watch": _mode == &"again"}
