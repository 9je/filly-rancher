extends "res://char_games/char_game.gd"
## SPITFIRE: Wonderbolt Academy, and you are the rookie.
## 1. THE DRILL. Two rows of three cones, hers and yours, face to face, and you are her reflection. She gallops to a cone:
##    gallop to yours across from it. She jumps: jump. She stops dead: stop dead, not a hair. The ring under you closes: be
##    done before it does. Late, or twitching, and she gives the same one again (soft fail). Never the same drill twice.
## 2. One of two (turn_kind):
##    THE DIZZITRON. Into the wheel with you. Out you come, and now a straight line, please, there and back: your hooves go
##    one way and then the other, and you lean against it. Two cones down, and it is back in the wheel (soft fail). Then "Maximum
##    speed."
##    CLEAR THE SKY. Little clouds hang over the yard at the height of a jump, and she busts them too: the most of them, or
##    they all come back (soft fail).
## 3. Off come the shades, and she pins gold wings on you.
## No button but jump.
##
## THE WIKI ("Wonderbolts Academy" and its gallery, "Newbie Dash"; looked at 2026-12-30): silver-rimmed violet shades, a whistle on a red
## cord, no smile. The Dizzitron comes out from under a violet sheet: a wheel of green and violet as big as a house on three
## wooden legs, a gray gear near its rim you stand strapped in, a red box with a lever. "Can you put the Dizzitron at maximum speed?"
## Bust as many clouds as you can. A gold pin is for a lead pony, a silver one for a wing pony. And every Wonderbolt has a
## silly name: Rainbow Dash flew into the trash cans and has been "Crash" since.
## (2026-12-22: it was the drill and no more, and the same one every time.)

const LookHere := preload("res://world/look_here.gd")
const APART := 3.6
const GOLD := Color(1.0, 0.8, 0.2)
const RED := Color(1.0, 0.25, 0.2)
const PROPS: Array[StringName] = [&"cone", &"cone_lamp", &"find_dizzy", &"cc_puff", &"sf_pin", &"sf_shades", &"sf_whistle"]
## The line you are to run: how far to the end of it, cones either side, this far apart.
const LINE := 9.6
## From the wheel to where the line begins: nearer, and your own lens had the wheel's rim in it all the way (film, 2026-12-31).
const CLEAR := 2.4
const STEP := 1.9

var dir := Vector3.BACK
var right := Vector3.RIGHT
var hers: Array[Vector3] = []
var yours: Array[Vector3] = []
var tips: Array[Node3D] = []
var at_i := 1
var drill := 0
var need := 6
var orders: Array[StringName] = []
var order: StringName = &""
## "ready" (a breath), "go" (your time), "well" (done right)
var st: StringName = &"ready"
var st_t := 0.0
var span := 1.6
var still := 0.0
var ring: Decal
var mark: Decal
var pace := 1.0
var _set := false
var c := Vector3.ZERO
var rows: Array[Node3D] = []
var _demo := 0
## &"drill", &"dizzy", &"sky", &"pin"
var part_now: StringName = &"drill"
static var _last_turn := -1
var turn_kind: StringName = &"dizzy"


func begin() -> void:
	timeout = 45.0
	show_seconds = 5.0
	_last_turn = next_visit(_last_turn)
	turn_kind = [&"dizzy", &"sky"][_last_turn]
	need = by_tier(6, 7, 8)
	pace = by_tier(1.0, 0.86, 0.75)
	_drill_up()


## Each of the three about as often as the others, a run between any two that are done on the spot.
func _drill_up() -> void:
	orders.clear()
	var here: Array[StringName] = [&"jump", &"halt"]
	if randf() < 0.5:
		here.reverse()
	for i in need:
		orders.append(&"run" if i % 2 == 0 else here[(i / 2) % 2])
	if need > 6:
		orders[2] = here[1]


func arena_size() -> float:
	return 6.5


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		if not read_ahead(PROPS):
			super(delta, INF)
			return
		_set = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	c = arena(arena_size())
	dir = (player.global_position - c) * Vector3(1, 0, 1)
	dir = dir.normalized() if dir.length() > 0.5 else Vector3.BACK
	# (Her own from "Wonderbolts Academy", not Las Pegasus's jeweled ones: those stood on the end of her nose.)
	wears(&"sf_shades")
	wears(&"sf_whistle")
	# A bearing with room for both rows.
	for k in 8:
		var d := dir.rotated(Vector3.UP, 0.4 * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0))
		var s := Vector3(-d.z, 0, d.x)
		var ok := true
		for x: float in [-1.0, 0.0, 1.0]:
			ok = ok and is_open(c + s * APART * x + d * 2.6, 0.8) and is_open(c + s * APART * x - d * 2.6, 0.8)
		if ok:
			dir = d
			break
	right = Vector3(-dir.z, 0, dir.x)
	for x: float in [-1.0, 0.0, 1.0]:
		for row: Array in [[hers, -2.6], [yours, 2.6]]:
			var at := on_ground(c + right * APART * x + dir * float(row[1]))
			(row[0] as Array[Vector3]).append(at)
			# The cone stands behind the mark, out of the way of your hooves.
			var cone := at + dir * (0.95 if float(row[1]) > 0.0 else -0.95)
			rows.append(model(&"cone", on_ground(cone), 1.15, dir))
			if float(row[1]) > 0.0:
				tips.append(model(&"cone_lamp", on_ground(cone) + Vector3(0, 0.97, 0), 1.15, dir))
	ring = ground_cue(yours[1], GOLD, 1.0, 2.2)
	ring.visible = false
	mark = ground_cue(yours[1], Color(1.0, 0.55, 0.15), 0.85, 1.2)
	pony_to(hers[1], 7.0)


func _lamps(on: int) -> void:
	for i in tips.size():
		var lit := i == on
		tint(tips[i], GOLD if lit else Color(0.8, 0.78, 0.66), 1.2 if lit else 0.0)
		tips[i].scale = Vector3.ONE * (1.7 if lit else 1.15)


## She does it; `on` is the cone for a run.
func _she_does(what: StringName) -> void:
	match what:
		&"run":
			pony_to(hers[at_i] + (hers[at_i] - pony.global_position).normalized() * 0.5, 8.0)
			sound(&"race_gallop", pony.global_position)
		&"jump":
			pony_face(player.global_position)
			pony_act(&"jump")
			scene_cue(&"pinkie_boing", -8.0, 1.2)
		&"halt":
			pony_face(player.global_position)
			pony_act(&"rear")
			sound(&"gate_latch", pony.global_position)


func demo(_d: float, s: float) -> void:
	if _demo == 0 and s >= 0.6:
		_demo = 1
		say("Do what I do, rookie!")
		at_i = 2
		_she_does(&"run")
	elif _demo == 1 and s >= 1.9:
		_demo = 2
		_she_does(&"jump")
	elif _demo == 2 and s >= 3.1:
		_demo = 3
		_she_does(&"halt")
	elif _demo == 3 and s >= 4.2:
		_demo = 4
		at_i = 1
		_she_does(&"run")


func demo_focus() -> Vector3:
	return hers[1].lerp(pony.global_position, 0.6) + Vector3(0, 0.9, 0) if not hers.is_empty() else super()


func start_play() -> void:
	at_i = 1
	st = &"ready"
	st_t = -0.4
	scene_cue(&"g3_tweet")
	LookHere.at(self, hers[1])


func _give() -> void:
	order = orders[drill % orders.size()]
	st = &"go"
	st_t = 0.0
	still = 0.0
	var quick := pace * (1.0 - 0.028 * drill) * (1.5 if eased else 1.0)
	match order:
		&"run":
			span = 1.0 * quick + flat(player.global_position, yours[at_i]) / 5.2
		&"jump":
			span = 1.35 * quick
		&"halt":
			span = 1.7
	ring.visible = true
	GroundCueScript.set_color(ring, GOLD if order != &"halt" else RED)
	_lamps(at_i)
	mark.global_position = yours[at_i]
	_she_does(order)


func step(delta: float, _dist: float) -> void:
	st_t += delta
	match part_now:
		&"dizzy":
			_dizzy(delta)
			return
		&"sky":
			_sky_step(delta)
			return
		&"pin":
			_pinning()
			return
	ring.global_position = on_ground(player.global_position)
	match st:
		&"ready", &"well":
			# (A breath to begin with, and less of one as you get into it: it was half of the drill.)
			if st_t < maxf(0.45 - 0.03 * drill, 0.24):
				return
			if st == &"well" or order == &"":
				var what := orders[drill % orders.size()]
				if what == &"run":
					at_i = (at_i + (1 if (drill * 7 + int(at_i)) % 2 == 0 else 2)) % 3
			_give()
		&"go":
			var k := clampf(st_t / span, 0.0, 1.0)
			ring.scale = Vector3(lerpf(2.1, 0.55, k), 1, lerpf(2.1, 0.55, k))
			match order:
				&"run":
					if flat(player.global_position, yours[at_i]) < 1.15:
						_well()
				&"jump":
					if up_by() > 0.3:
						_well()
				&"halt":
					# A moment to pull up; after that, not a hoof.
					if st_t > 0.65 and (player_speed() > 0.7 or up_by() > 0.4):
						_wrong()
						return
					if k >= 1.0:
						_well()
			if st == &"go" and k >= 1.0:
				_wrong()


func _well() -> void:
	drill += 1
	st = &"well"
	st_t = 0.0
	ring.visible = false
	_lamps(-1)
	burst(player.global_position + Vector3(0, 0.7, 0), GOLD, 8, 0.05)
	scene_cue(&"okay_sparkle", -3.0, 0.8 + 0.06 * drill)
	if drill >= need:
		_drill_done()


func _wrong() -> void:
	scene_cue(&"g3_tweet", -9.0)
	pony_face(player.global_position)
	pony_act(&"shake")
	scene_cue(&"party_horn", -8.0, 0.7)
	if misses < 2:
		say("Again!")
	fail()


func reset_round() -> void:
	match part_now:
		&"drill":
			st = &"ready"
			st_t = -0.5
			ring.visible = false
		&"dizzy":
			_go_sub(&"back")
		&"sky":
			_hang(0.6)


func make_easier() -> void:
	pass  # `eased`: half as long again for each, less of a sway, and she is slower at the clouds.


# --- the drill is over: her cones go, and something comes out ------------------------------------

func _drill_done() -> void:
	ring.visible = false
	mark.visible = false
	for n in rows + tips:
		puff(n.global_position + Vector3(0, 0.4, 0), 0.9, Color(1, 1, 1, 0.8), 0.3, 0.45)
		n.queue_free()
	rows.clear()
	tips.clear()
	scene_cue(&"g3_tweet", -3.0)
	pony_act(&"rear")
	part_now = turn_kind
	st_t = 0.0
	_missed_at = misses
	if turn_kind == &"dizzy":
		say("Behold: the Dizzitron.")
		_dizzy_up()
	else:
		say("Clear my sky, rookie!")
		_sky_up()


# --- the Dizzitron -------------------------------------------------------------------------------

const HUB := 2.85
const ARM := 1.517
var wheel: Node3D
var _disc: Node3D
var _cage: Node3D
var _box: StaticBody3D
var along := Vector3.RIGHT
var foot := Vector3.ZERO
## {"n", "at", "down"}
var cones: Array[Dictionary] = []
var goal: Decal
## &"come", &"spin", &"thrown", &"run", &"back"
var sub: StringName = &"come"
var sub_t := 0.0
var _turned := 0.0
var _rate := 0.0
var goes := 0
## How many misses there were when this go at it began: after another one the wheel is soon done with you.
var _missed_at := 0
var _half := 1.45
var _far := false
var _from := Vector3.ZERO
var _sway := 0.0
var _level := 0.0
var _calm := 0.0
## Cones down on this go. The second one is a crash.
var _strikes := 0
var _stars: Array[Sprite3D] = []


func _go_sub(to: StringName) -> void:
	sub = to
	sub_t = 0.0


var _step := 0
var _least := INF
const TURNS: Array[float] = [0.0, 0.4, -0.4, 0.8, -0.8, 1.57]


func _dizzy_up() -> void:
	_go_sub(&"rise")
	_step = 0
	_least = INF
	pony_to(on_ground(c + dir * -3.0), 7.0)


## The wheel at one end, the line before it, whichever way has room for them. A little each tick.
func _rise() -> void:
	var i := _step
	_step += 1
	if i < TURNS.size() * 2:
		var d := (right * (1.0 if i % 2 == 0 else -1.0)).rotated(Vector3.UP, TURNS[i / 2])
		var bad := _in_the_way(c, d, 6.2, 6.2, _least) + TURNS[i / 2] * TURNS[i / 2] * 0.05
		if bad < _least:
			_least = bad
			along = d
		return
	i -= TURNS.size() * 2
	if i == 0:
		var front := along.cross(Vector3.UP)
		if front.dot(player.global_position - c) < 0.0:
			front = -front
		wheel = model(&"find_dizzy", on_ground(c - along * 6.2 - front * 0.6), 1.0, front)
		_disc = wheel.find_child("Wheel", true, false) as Node3D
		_cage = wheel.find_child("Cage", true, false) as Node3D
		foot = on_ground(wheel.global_position + front * 1.5)
		wheel.scale = Vector3.ONE * 0.05
		return
	if i == 1:
		wheel.create_tween().tween_property(wheel, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		puff(wheel.global_position + Vector3(0, 1.4, 0), 4.6, GRAPE, 1.0, 0.9)
		sound(&"delivery_thud", wheel.global_position)
		goal = ground_cue(foot, GOLD, 1.25, 2.4)
		_half = by_tier(1.75, 1.6, 1.45)
		pony_to(on_ground(_line(LINE * 0.5) - _toward() * 3.3), 7.0)
		return
	i -= 2
	if i >= _pairs() * 2:
		_go_sub(&"come")
		return
	var at := on_ground(_line(1.6 + STEP * (i / 2)) + _aside() * (1.0 if i % 2 == 0 else -1.0) * _half)
	var k := model(&"cone", at, 1.0, along)
	k.scale = Vector3.ONE * 0.05
	k.create_tween().tween_property(k, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	cones.append({"n": k, "at": at, "down": false})


## (The last of them well short of the far ring: whoever turned round in it had a cone down with her tail.)
static func _pairs() -> int:
	return int((LINE - 3.0) / STEP) + 1


func _toward() -> Vector3:
	return wheel.global_basis.z.normalized()


func _aside() -> Vector3:
	return along.cross(Vector3.UP).normalized()


## `s` metres along the line, from its beginning, CLEAR of the wheel.
func _line(s: float) -> Vector3:
	return on_ground(foot + along * (CLEAR + s))


func _dizzy(delta: float) -> void:
	sub_t += delta
	if not pony.call("is_dashing") and sub != &"spin":
		pony_face(player.global_position)
	match sub:
		&"rise":
			_rise()
		&"come", &"back":
			_turn_wheel(delta, 0.6)
			goal.global_position = foot
			goal.visible = true
			if sub == &"back" and sub_t > 0.7:
				_stand_cones()
			if sub_t > 0.5 and flat(player.global_position, foot) < 1.35 and up_by() < 0.6:
				_from = player.global_position
				_go_sub(&"spin")
				goal.visible = false
				sound(&"gate_latch", wheel.global_position)
				say(["Hold still.", "Maximum speed."][mini(goes, 1)] if misses == 0 or goes > 0 else "Again!")
		&"spin":
			_strapped(delta)
		&"thrown":
			_turn_wheel(delta, 0.0)
			var k := clampf(sub_t / 0.55, 0.0, 1.0)
			ride(_from.lerp(_line(0.6), k) + Vector3(0, sin(k * PI) * 0.7, 0), true)
			ride_facing(atan2(-along.x, -along.z), 0.0, &"struggle")
			set_flip(TAU * k)
			if k >= 1.0:
				ride_end()
				scene_cue(&"rump_thud", -3.0)
				scene_cue(&"dazed_stars", -10.0)
				puff(player.global_position + Vector3(0, 0.2, 0), 1.6, Color(0.85, 0.8, 0.65, 0.8), 0.3, 0.6)
				_far = true
				_strikes = 0
				_calm = 0.3
				_face_the_line()
				_level = 0.0
				_sway = 0.0
				goal.global_position = _line(LINE)
				goal.visible = true
				say("Straight line. There and back.")
				_go_sub(&"run")
		&"run":
			_turn_wheel(delta, 0.0)
			_reel(delta)


## You come out of it with your eyes on where you are to go: the lens was before the wheel.
func _face_the_line() -> void:
	var yaw := atan2(-along.x, -along.z)
	if player.has_method("face"):
		player.call("face", yaw)
	var r := _find_rig() if is_inside_tree() else null
	if r != null and r.has_method("reset_look"):
		r.call("reset_look", yaw)


func _turn_wheel(delta: float, rate: float) -> void:
	_rate = move_toward(_rate, rate, delta * 9.0)
	_turned += _rate * delta
	_disc.rotation.z = -_turned
	var out := Vector3(sin(_turned), cos(_turned), 0) * ARM
	_cage.position = Vector3(out.x, HUB + out.y, 0.3)
	_cage.rotation.z = -_turned


## Held by the middle, head to the rim, round and round.
func _strapped(delta: float) -> void:
	var secs := 1.9 + 0.5 * goes if misses == _missed_at else 1.1
	_turn_wheel(delta, 7.0 + 3.0 * goes)
	var out := Vector3(sin(_turned), cos(_turned), 0) * (ARM - 0.8)
	var at := wheel.to_global(Vector3(out.x, HUB + out.y, 0.75))
	ride(_from.lerp(at, smoothstep(0.0, 0.35, sub_t)), true)
	ride_facing(wheel.global_rotation.y + PI, _turned * smoothstep(0.2, 0.9, sub_t), &"struggle")
	if int(_turned / TAU) != int((_turned - _rate * delta) / TAU):
		scene_cue(&"spin_swish", -6.0, 0.8 + 0.06 * _rate)
	# (Let go of on the way over the top, so that you are thrown along the line.)
	if sub_t > secs and cos(_turned) > 0.6 or sub_t > secs + 1.5:
		_from = player.global_position
		scene_cue(&"rope_twang", -4.0)
		_go_sub(&"thrown")


## Your hooves go one way and then the other, less and less by the end of it. The second cone down is a miss.
func _reel(delta: float) -> void:
	_sway += delta * (2.1 + 0.4 * goes)
	var hard: float = by_tier(1.4, 1.8, 2.2) + 0.3 * goes
	if eased:
		hard *= 0.4
	# (None of it while you turn round at the end: with 3.2 m/s of it there two out of three never got back, 2026-12-30.)
	_calm -= delta
	if _calm <= 0.0:
		_level = minf(1.0, _level + delta / 0.9)
	hard *= _level * _level
	if player_speed() > 1.0 and player is CharacterBody3D:
		(player as CharacterBody3D).move_and_collide(_aside() * sin(_sway) * hard * delta)
	_dazed(true)
	var p := player.global_position
	for k in cones:
		if not k.down and flat(p, k.at) < 0.5 and up_by() < 0.6:
			k.down = true
			var n: Node3D = k.n
			var way: Vector3 = ((k.at as Vector3) - p).normalized()
			var tw := n.create_tween()
			tw.tween_property(n, "global_position", on_ground((k.at as Vector3) + way * 0.6) + Vector3(0, 0.12, 0), 0.25)
			tw.parallel().tween_property(n, "rotation:x", PI * 0.5, 0.25)
			scene_cue(&"bonk", -4.0, 1.4)
			if misses < 2:
				say(["That was a cone, rookie.", "THAT is what I call a crash."][mini(_strikes, 1)])
			_strikes += 1
			if eased or _strikes <= 1:
				# (One she lets pass. "New" people, who walk no ruled line, never once got back: 17 goes, 2026-12-30.)
				continue
			_dazed(false)
			goal.visible = false
			fail()
			return
	# (Out between the cones or round them: it is the line she asked for.)
	var off := absf((p - foot).dot(_aside()))
	if off > _half + 1.1 and flat(p, goal.global_position) > 1.2:
		if misses < 2:
			say("Does that look straight to you?")
		_dazed(false)
		goal.visible = false
		fail()
		return
	if flat(p, goal.global_position) < 1.15:
		sound(&"sparkle", p)
		burst(p + Vector3(0, 0.8, 0), GOLD, 8, 0.0)
		if _far:
			_far = false
			_level = 0.0
			_calm = 0.3 + 1.2 * turn_secs(_line(2.0))
			_sway = 0.0
			goal.global_position = _line(0.6)
			return
		goes += 1
		_missed_at = misses
		_dazed(false)
		goal.visible = false
		if goes >= 2:
			_pin()
		else:
			pony_act(&"nod")
			say("Adequate. Can it go faster?")
			_go_sub(&"back")


func _stand_cones() -> void:
	for k in cones:
		if k.down:
			k.down = false
			var n: Node3D = k.n
			n.global_position = k.at
			n.rotation.x = 0.0
			puff((k.at as Vector3) + Vector3(0, 0.3, 0), 0.7, Color(1, 1, 1, 0.7), 0.2, 0.4)


## Stars round your head.
func _dazed(on: bool) -> void:
	if on and _stars.is_empty():
		for i in 4:
			_stars.append(glow_sprite(&"star", player.global_position, 0.34, Color(1.0, 0.92, 0.5)))
	for i in _stars.size():
		var a := t * 5.0 + TAU * i / _stars.size()
		_stars[i].visible = on
		_stars[i].global_position = player.global_position + Vector3(sin(a) * 0.55, 2.05 + 0.08 * sin(t * 7.0 + i), cos(a) * 0.55)


func ride_lost() -> void:
	super()
	if part_now == &"dizzy" and sub in [&"spin", &"thrown"]:
		_go_sub(&"back")


## Your first look at the drill is on both rows of cones, over your shoulder: right in front of her there was nothing to copy.
const OPENS := 2.6


func play_shot() -> Array:
	if part_now == &"drill" and play_t < OPENS and yours.size() > 1:
		shot_fades = false
		return [yours[1] + dir * 5.2 + right * 2.8 + Vector3(0, 3.4, 0), c + Vector3(0, 0.6, 0)]
	shot_fades = true
	# In the wheel you are seen from before it.
	if part_now == &"dizzy" and sub in [&"spin", &"thrown"] and wheel != null:
		return [wheel.global_position + _toward() * 8.6 + along * 1.6 + Vector3(0, 3.0, 0), wheel.global_position + along * 0.7 + Vector3(0, 2.4, 0)]
	return []


# --- clear the sky ---------------------------------------------------------------------------------

const HIGH := 2.35
const GRAPE := Color(0.72, 0.55, 0.95, 0.9)
## {"n", "at", "s" (how much of it there is), "up"}
var clouds: Array[Dictionary] = []
var tally: Array[Sprite3D] = []
var yours_n := 0
var hers_n := 0
var many := 9
var _her_t := 0.0
var _her_cloud := {}


func _sky_up() -> void:
	many = by_tier(9, 11, 13)
	# (Who has how many: yours light up from one end, hers from the other.)
	for i in many:
		var a := lerpf(-1.0, 1.0, float(i) / (many - 1))
		tally.append(glow_sprite(&"star", c - dir * 6.2 + right * a * 3.2 + Vector3(0, 4.2 - a * a * 0.6, 0), 0.5, DARK))


const DARK := Color(0.4, 0.42, 0.6, 0.8)


## All of them up again, somewhere else, none on top of another.
func _hang(wait: float) -> void:
	yours_n = 0
	hers_n = 0
	_her_cloud = {}
	_her_t = -wait - by_tier(0.9, 0.6, 0.3)
	var off := randf() * TAU
	for i in clouds.size():
		var k := clouds[i]
		# (A sunflower's seeds: spread as evenly as can be, whatever the number.)
		var r := 5.6 * sqrt((i + 0.6) / clouds.size())
		var a := off + i * 2.39996
		var p := c + Vector3(sin(a), 0, cos(a)) * r
		k.at = on_ground(p) + Vector3(0, HIGH, 0)
		k.up = true
		k.s = -wait - 0.03 * i
	_count()


func _count() -> void:
	for i in tally.size():
		var mine := i < yours_n
		var hers_too := i >= many - hers_n
		tally[i].modulate = GOLD if mine else (Color(1.0, 0.42, 0.2) if hers_too else DARK)
		tally[i].scale = Vector3.ONE * (1.25 if mine or hers_too else 1.0)


func _sky_step(delta: float) -> void:
	if clouds.size() < many:
		# (One a tick.)
		var n := model(&"cc_puff", c, 0.02)
		n.visible = false
		tint(n, Color(1.0, 0.86, 0.95))
		clouds.append({"n": n, "at": c, "s": 0.0, "up": false})
		if clouds.size() == many:
			_hang(0.7)
		return
	var nose := player.global_position + Vector3(0, 1.3, 0)
	var airborne := up_by() > 0.2
	for i in clouds.size():
		var k := clouds[i]
		var n: Node3D = k.n
		if not k.up:
			continue
		k.s = float(k.s) + delta
		var grown := clampf(float(k.s) / 0.35, 0.0, 1.0)
		n.visible = grown > 0.0
		n.scale = Vector3.ONE * maxf(0.02, grown * 1.25 * (1.0 + 0.05 * sin(t * 3.0 + i)))
		n.global_position = (k.at as Vector3) + Vector3(0, 0.08 * sin(t * 1.9 + i * 1.7), 0)
		# (Your nose in it, or as near as a jump gets you: how high is easy, where is the thing.)
		if grown >= 1.0 and airborne and Vector2(nose.x - n.global_position.x, nose.z - n.global_position.z).length() < 0.95 and nose.y > HIGH - 0.75:
			_bust(k, true)
			yours_n += 1
			sound(StringName("dig_gem_%d" % clampi(yours_n, 1, 9)), n.global_position)
			_count()
			if yours_n * 2 > many:
				_sky_clear()
				return
	_her_turn(delta)
	if hers_n * 2 > many:
		pony_face(player.global_position)
		pony_act(&"rear")
		if misses < 2:
			say(["Too slow! Again!", "My gran busts more."][mini(misses, 1)])
		fail()


## She goes to the one farthest from you, and up, and it is gone. Every so often, not as fast as she can.
func _her_turn(delta: float) -> void:
	_her_t += delta
	if _her_t < 0.0:
		return
	var every: float = by_tier(2.7, 2.2, 1.85) * (1.5 if eased else 1.0)
	if _her_cloud.is_empty():
		var far := -INF
		for k in clouds:
			if k.up and float(k.s) > 0.4:
				var d := flat(k.at, player.global_position) - 0.6 * flat(k.at, pony.global_position)
				if d > far:
					far = d
					_her_cloud = k
		if not _her_cloud.is_empty():
			pony_to(_her_cloud.at, 7.5)
		return
	if not _her_cloud.up:
		_her_cloud = {}
		return
	if _her_t >= every and flat(pony.global_position, _her_cloud.at) < 1.3:
		_her_t = 0.0
		pony_act(&"jump")
		_bust(_her_cloud, false)
		hers_n += 1
		_her_cloud = {}
		_count()


func _bust(k: Dictionary, mine: bool) -> void:
	k.up = false
	var n: Node3D = k.n
	n.visible = false
	for i in 4:
		var a := TAU * i / 4.0 + randf()
		puff(n.global_position + Vector3(sin(a), 0.1, cos(a)) * 0.35, 0.9, Color(1.0, 0.93, 0.98, 0.9), 0.5, 0.5)
	scene_cue(&"cc_poomf", -4.0 if mine else -12.0, 1.25)
	if mine:
		burst(n.global_position, GOLD, 6, 0.04)


func _sky_clear() -> void:
	for k in clouds:
		if k.up:
			_bust(k, false)
	pony_to(on_ground(player.global_position + ((pony.global_position - player.global_position) * Vector3(1, 0, 1)).normalized() * 2.4), 7.0)
	say("That's an academy record.")
	_pin()


# --- the pin ----------------------------------------------------------------------------------------

var _badge: Node3D


func _pin() -> void:
	part_now = &"pin"
	st_t = 0.0
	scene_cue(&"g3_tweet", -3.0)
	pony_to(on_ground(player.global_position + ((pony.global_position - player.global_position) * Vector3(1, 0, 1)).normalized() * 2.4), 7.0)


func _pinning() -> void:
	if st_t < 0.8:
		return
	if _badge == null:
		# (Up go the shades, for once.)
		wears_no_more()
		_badge = model(&"sf_pin", pony.global_position + Vector3(0, 1.3, 0), 0.3)
		pony_face(player.global_position)
		pony_act(&"nod")
		sound(&"sparkle", pony.global_position)
	var k := clampf((st_t - 0.8) / 0.7, 0.0, 1.0)
	var to := player.global_position + Vector3(0, 1.35, 0) + (pony.global_position - player.global_position).normalized() * 0.75
	_badge.global_position = (pony.global_position + Vector3(0, 1.3, 0)).lerp(to, smoothstep(0.0, 1.0, k)) + Vector3(0, sin(k * PI) * 0.7, 0)
	_badge.scale = Vector3.ONE * lerpf(0.3, 1.15, k)
	_badge.look_at(_badge.global_position - ((pony.global_position - player.global_position) * Vector3(1, 0, 1)).normalized(), Vector3.UP)
	if k >= 1.0:
		sound(&"dig_gem_9", to)
		burst(to, GOLD, 14, 0.1)
		say("Lead pony. Don't get soppy." if misses == 0 else ("Welcome aboard, rookie." if misses < 3 else "Welcome aboard, Crash."))
		win()


## (The lens goes after her in the drill only.)
func watched() -> Vector3:
	return super() if part_now == &"drill" else Vector3.INF


func can_ask() -> bool:
	return part_now == &"drill" and super()


func count() -> String:
	return "%d/%d" % [mini(drill, need), need] if part_now == &"drill" and phase == &"play" else ""


func task() -> String:
	match part_now:
		&"dizzy":
			if sub in [&"spin", &"thrown"]:
				return "Hold on tight"
			return "Run straight between the cones" if sub == &"run" else "Run into the big wheel"
		&"sky":
			return "Jump into the small clouds"
		&"pin":
			return "Stand still for your wings"
	# (The first is a cone. "Moves" alone had strangers look for keys to pose with: 2026-12-31.)
	if phase == &"play" and drill == 0:
		return "Run to the cone she lights"
	return "Copy her: run, jump or freeze"


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play" or not want_win:
		if phase == &"play" and part_now == &"dizzy" and sub in [&"come", &"back"]:
			return {"to": foot}
		if phase == &"play" and part_now == &"dizzy" and sub == &"run":
			return {"to": _line(4.0) + _aside() * 6.0}
		return {}
	match part_now:
		&"dizzy":
			if sub in [&"come", &"back"]:
				return {"to": foot}
			if sub != &"run":
				return {}
			var s := (player.global_position - foot).dot(along) - CLEAR
			return {"to": _line(clampf(s + (1.6 if _far else -1.6), 0.0, LINE + 0.6)) - _aside() * sin(_sway + 0.5) * _level * 1.2}
		&"sky":
			var best := {}
			var least := INF
			for k in clouds:
				if k.up and k != _her_cloud and flat(k.at, player.global_position) < least:
					least = flat(k.at, player.global_position)
					best = k
			return {} if best.is_empty() else {"to": best.at, "jump": least < 1.3 and up_by() < 0.1}
		&"pin":
			return {}
	if st != &"go":
		return {}
	match order:
		&"run":
			return {"to": yours[at_i]}
		&"jump":
			return {"jump": st_t > 0.2}
		&"halt":
			return {"still": true}
	return {}
