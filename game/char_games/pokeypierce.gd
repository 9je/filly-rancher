extends "res://char_games/char_game.gd"
## POKEY PIERCE: he pops balloons with his horn, and cannot help himself.
## 1. Run and JUMP into the first balloon of the string: it pops and bounces you up to the next. To the end without touching the
##    grass; then one back the other way that bends. Land early and the string blows itself back up (soft fail).
## 2. One of two (turn_kind):
##    THE BIG ONE. He blows one up as big as a shed and has you hold it. Then his horn itches. Round the meadow you go behind it
##    while the air comes out, rude noises and all: lean, and take the little ones on the way before it is empty (soft fail).
##    THE HEN. A hen has gone up in a basket on three balloons. A stair of balloons winds up after her: all the way up, pop by
##    pop, and she comes down. On the last one. He looks at it.
## No button but jump: nothing here is offered on E (N53: too many games were chase and press E).
##
## THE WIKI ("Call of the Cutie", "Party of One", "Griffon the Brush Off" and the gallery of his own page; looked at 2026-12-30): a blue unicorn
## with a safety pin for a mark, at every party there is, and in "Call of the Cutie" he pops the balloons at the cute-ceañera one after
## another with his horn and a smile. He says almost nothing. Nopony minds.
## (2026-12-30: it was three strings and no more.)

const LookHere := preload("res://world/look_here.gd")
const SPACING := 2.8
const RUN_UP := 3.2
const FIRST_Y := 2.5
const RISE := 0.7
## Her nose, over her feet: what does the popping.
const NOSE := 1.3
const COLORS: Array[Color] = [Color(1.0, 0.42, 0.5), Color(1.0, 0.72, 0.25), Color(0.45, 0.83, 0.45),
	Color(0.36, 0.7, 1.0), Color(0.76, 0.5, 1.0)]

var reach := 0.9
var assist := 0.8
var dir := Vector3(0, 0, 1)
var side := Vector3(1, 0, 0)
## One per balloon: {"node", "at", "body", "string", "up"}
var balloons: Array[Dictionary] = []
var round_i := 0
var rounds: Array = [3, 3]
var next_i := 0
var start := Vector3.ZERO
var _center := Vector3.ZERO
var _set := false
var _cue: Decal
var _demo := 0
var _demo_i := 0
var _land_t := 0.0
var _rest := 0.0
## &"strings", &"big", &"hen"
var part_now: StringName = &"strings"
static var _last_turn := -1
var turn_kind: StringName = &"big"
const PROPS: Array[StringName] = [&"balloon", &"balloon_string", &"balloon_weight", &"confetti", &"back_basket"]


func begin() -> void:
	timeout = 42.0
	_last_turn = next_visit(_last_turn)
	turn_kind = [&"big", &"hen"][_last_turn]
	show_seconds = 4.6
	show_lens = false
	rounds = by_tier([3, 3], [3, 4], [4, 5])
	assist = by_tier(0.8, 0.6, 0.45)


func arena_size() -> float:
	return 8.0


## (The string runs back over your own head, and the next one is behind you.)
func stands_back() -> float:
	return 6.5


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		if not read_ahead(PROPS):
			super(delta, INF)
			return
		_set = true
		_lay()
	for i in balloons.size():
		var b: Dictionary = balloons[i]
		var n: Node3D = b["node"]
		n.position.y = (b["at"] as Vector3).y + sin(t * 1.7 + i * 1.3) * 0.06
		n.rotation.z = sin(t * 1.3 + i) * 0.06
	super(delta, dist)


## The clearest lane near him, long enough for the longest string.
func _lay() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	var away := pony.global_position - player.global_position
	away.y = 0.0
	away = away.normalized() if away.length_squared() > 0.01 else Vector3.BACK
	var lane := clear_lane(away, 8.5, 8.5)
	_center = lane[0]
	dir = lane[1]
	# He starts at the end nearer to you, so you see the string run away from you.
	var to_p := player.global_position - _center
	if to_p.dot(dir) > 0.0:
		dir = -dir
	_string(rounds[0])


## Blow up a string of `count`, centered on the lane, climbing along `dir`.
func _string(count: int) -> void:
	for b in balloons:
		(b["root"] as Node3D).queue_free()
	balloons.clear()
	next_i = 0
	side = dir.cross(Vector3.UP).normalized()
	var from := _center - dir * (SPACING * (count - 1) * 0.5 - 0.5)
	start = on_ground(from - dir * RUN_UP)
	# The second string bends to one side and back, the third snakes.
	var bend := 0.0 if round_i == 0 else 1.1 + 0.3 * tier
	var turns := PI if round_i < 2 else TAU
	for i in count:
		var g := on_ground(from + dir * SPACING * i + side * bend * sin(turns * i / maxf(1.0, count - 1)))
		var at := Vector3(g.x, from.y, g.z)
		at.y = ground(from.x, from.z) + FIRST_Y + RISE * i
		balloons.append(_balloon(i, g, at))
	if _cue == null:
		_cue = marker(start)
	# (Under the balloon, not where the run at it begins: it is the balloon you are to jump at.)
	_cue.global_position = on_ground(balloons[0]["at"])
	_light_next()


func _balloon(i: int, g: Vector3, at: Vector3) -> Dictionary:
	var r := Node3D.new()
	add_child(r)
	r.global_position = Vector3(g.x, 0, g.z)
	var c := COLORS[(i + round_i * 2) % COLORS.size()]
	var w := part(&"balloon_weight", r, Vector3(0, g.y, 0))
	tint(w, c)
	var n := Node3D.new()
	r.add_child(n)
	n.position.y = at.y
	var body := part(&"balloon", n, Vector3.ZERO, 1.25)
	tint(body, c)
	var line := part(&"balloon_string", n, Vector3(0, -0.6, 0))
	line.scale.y = maxf(0.3, at.y - 0.6 - g.y - 0.15)
	tint(line, c)
	ground_paint(g, Color(0.1, 0.16, 0.12, 0.4), 0.45).reparent(r)
	body.scale = Vector3.ONE * 0.05
	body.create_tween().tween_property(body, "scale", Vector3.ONE * 1.25, 0.35).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT).set_delay(0.07 * i)
	return {"root": r, "node": n, "body": body, "string": line, "at": at, "color": c, "up": true}


## The one to hit next shines; the rest wait.
func _light_next() -> void:
	for i in balloons.size():
		tint(balloons[i]["body"], balloons[i]["color"], 0.4 if i == next_i else 0.0)
	if _cue != null:
		_cue.visible = next_i == 0


func _pop(i: int) -> void:
	var b: Dictionary = balloons[i]
	b["up"] = false
	(b["body"] as Node3D).visible = false
	(b["string"] as Node3D).visible = false
	var at: Vector3 = b["at"]
	puff(at, 1.1, Color((b["color"] as Color).lightened(0.35), 0.9), 0.1, 0.35)
	for k in 6:
		var bit := model(&"confetti", at, 0.9)
		tint(bit, COLORS[k % COLORS.size()])
		var to := at + Vector3(cos(k * 1.05), 0.35 + 0.2 * (k % 3), sin(k * 1.05)) * 1.1
		var tw := bit.create_tween()
		tw.tween_property(bit, "global_position", to, 0.22).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(bit, "rotation", Vector3(k, k * 2.0, 3.0), 0.9)
		tw.tween_property(bit, "global_position", to - Vector3(0, 2.2, 0), 0.8).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(bit, "scale", Vector3.ONE * 0.05, 0.8)
		tw.tween_callback(bit.queue_free)
	sound(&"scoop_pop", at)


func _refill() -> void:
	next_i = 0
	for i in balloons.size():
		var b: Dictionary = balloons[i]
		if b["up"]:
			continue
		b["up"] = true
		var body: Node3D = b["body"]
		body.visible = true
		(b["string"] as Node3D).visible = true
		body.scale = Vector3.ONE * 0.05
		body.create_tween().tween_property(body, "scale", Vector3.ONE * 1.25, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_light_next()


# --- show -----------------------------------------------------------------------------

func demo_focus() -> Vector3:
	return _center + Vector3(0, 2.0, 0) if _set else Vector3.INF


func her_place() -> Vector3:
	return start if _set else Vector3.INF


func demo_reset() -> void:
	_demo = 0
	_demo_i = 0
	_refill()


func demo(_d: float, st: float) -> void:
	if _demo == 0:
		_demo = 1
		pony.global_position = start + Vector3(0, 0.1, 0)
		pony_face(balloons[0]["at"])
		say("Balloons! Stand back!")
		pony_act(&"rear")
	elif _demo == 1 and st >= 0.9:
		_demo = 2
		pony_to(on_ground(balloons[-1]["at"] + dir * 2.0), 4.6)
	elif _demo == 2:
		var at: Vector3 = balloons[_demo_i]["at"]
		var along := (pony.global_position - at).dot(dir)
		if _demo_i == 0 and along > -1.5 and not bool(get_meta(&"up", false)):
			set_meta(&"up", true)
			pony_act(&"jump")
			_his_height(at.y, 0.3)
		if along > -0.25:
			_pop(_demo_i)
			_demo_i += 1
			if _demo_i >= balloons.size():
				_demo = 3
				remove_meta(&"up")
				_his_height(-INF, 0.55)
			else:
				_his_height((balloons[_demo_i]["at"] as Vector3).y, 0.5)
	elif _demo == 3 and not pony.call("is_dashing"):
		_demo = 4
		pony_face(player.global_position)
		pony_act(&"hop")
		say("Your turn! Jump at them!")


## His body up to a balloon at height `y` (his feet stay the controller's); -INF is down again.
func _his_height(y: float, secs: float) -> void:
	var body: Node3D = pony.get(&"visuals") if pony != null else null
	if body == null:
		return
	var up := maxf(0.0, y - NOSE - 0.25 - pony.global_position.y) if y > -1000.0 else 0.0
	body.create_tween().tween_property(body, "position:y", up, secs).set_trans(Tween.TRANS_SINE) \
		.set_ease(Tween.EASE_OUT if up > 0.0 else Tween.EASE_IN)


# --- play -----------------------------------------------------------------------------

func start_play() -> void:
	var body: Node3D = pony.get(&"visuals") if pony != null else null
	if body != null:
		body.position.y = 0.0
	_refill()
	_watch()
	LookHere.at(self, balloons[0]["at"])


## He waits beside the string, out of your lane, and watches.
func _watch() -> void:
	pony_to(open_spot(_center + side * 4.2, 1.0, 3.0), 4.5)


func can_ask() -> bool:
	return part_now == &"strings" and super()


func can_act() -> bool:
	return false


func _airborne() -> bool:
	return player.global_position.y > ground(player.global_position.x, player.global_position.z) + 0.25


func step(delta: float, _dist: float) -> void:
	st_t += delta
	if part_now == &"big":
		_big_one(delta)
		return
	if part_now == &"hen" and st != &"climb":
		_hen_part(delta)
		return
	if part_now == &"hen":
		_drift(delta)
	if _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			round_i += 1
			dir = -dir
			_string(rounds[round_i])
			_watch()
		return
	if pony != null and not pony.call("is_dashing"):
		pony_face(player.global_position)
	var b: Dictionary = balloons[next_i]
	var nose := player.global_position + Vector3(0, NOSE, 0)
	if _airborne():
		_lean_in(b["at"], nose, delta)
	if _airborne() and nose.distance_to(b["at"]) < reach:
		_land_t = 0.0
		_pop(next_i)
		next_i += 1
		_light_next()
		if next_i >= balloons.size():
			_bounce(nose.y + 0.8, Vector3.INF)
			pony_act(&"hop")
			if part_now == &"hen":
				_cut_loose()
			elif round_i + 1 >= rounds.size():
				_next_part()
			else:
				say("Nice pop! Now back!")
				_rest = 1.1
			return
		var to: Vector3 = balloons[next_i]["at"]
		_bounce(to.y + 0.3, to)
	elif next_i > 0:
		# Down on the grass before the end: the string blows itself back up.
		_land_t = _land_t + delta if not _airborne() else 0.0
		if _land_t > 0.12:
			_land_t = 0.0
			fail()


## In the air she goes for the shining one if you do: from a jump at the first within three metres of it, and from
## each to the next. (How hard: `assist`, less of it later on.)
func _lean_in(at: Vector3, nose: Vector3, delta: float) -> void:
	var body := player as CharacterBody3D
	if body == null:
		return
	var way := (at - nose) * Vector3(1, 0, 1)
	if next_i == 0 and (way.length() > 3.0 or body.velocity.dot(way.normalized()) < 1.0):
		return
	# When her nose comes by its height again, going down (or her highest, if she does not get there).
	var g := maxf(absf(body.get_gravity().y), 1.0)
	var vy := body.velocity.y
	var under := vy * vy - 2.0 * g * (at.y - nose.y)
	var secs := (vy + sqrt(under)) / g if under > 0.0 else vy / g
	glide_to(at, maxf(secs, 0.15), delta, 6.0 * assist * (1.0 - 0.22 * mini(round_i, 2)) * (1.4 if eased else 1.0))


## Up to `top` (her nose), and a nudge toward the next one so a small miss is still a hit.
func _bounce(top: float, to: Vector3) -> void:
	var body := player as CharacterBody3D
	if body == null:
		return
	var g := absf(body.get_gravity().y) if body.get_gravity().length() > 0.1 else 9.8
	body.velocity.y = sqrt(2.0 * g * maxf(0.9, top - player.global_position.y - NOSE))
	if player.has_method("play_once"):
		player.call("play_once", &"jump")
	if to == Vector3.INF:
		return
	var way := to - player.global_position
	way.y = 0.0
	var air := body.velocity.y / g * 1.35
	var want := way / maxf(air, 0.3)
	body.velocity.x = lerpf(body.velocity.x, want.x, assist)
	body.velocity.z = lerpf(body.velocity.z, want.z, assist)


func reset_round() -> void:
	if part_now == &"big":
		return
	_refill()


func make_easier() -> void:
	reach = 1.2
	assist = 0.95


var st: StringName = &""
var st_t := 0.0
## From the middle to where you came from: the lens stands there.
var _view := Vector3.BACK


func _go(to: StringName) -> void:
	st = to
	st_t = 0.0


func _next_part() -> void:
	part_now = turn_kind
	_view = side if side.dot(player.global_position - _center) > 0.0 else -side
	for b in balloons:
		(b["root"] as Node3D).queue_free()
	balloons.clear()
	next_i = 0
	round_i = 2
	_cue.visible = false
	if part_now == &"big":
		pony_to(on_ground(_center - _view * 1.8), 6.0)
		_go(&"blow")
	else:
		pony_to(on_ground(_center + _view * 5.5), 5.0)
		_go(&"up")


# --- the big one ------------------------------------------------------------------------------------------

const BIG := 4.2
const ROOM := 7.0
const HANG := 1.7
var big: Node3D
var big_body: Node3D
var _blown := 0
var _heading := Vector3.BACK
var _at := Vector3.ZERO
var _air := 1.0
var _took := 0
var _wanted := 6
var _noise := 0.0
var _from := Vector3.ZERO
var _size := 0.3


func _big_one(delta: float) -> void:
	match st:
		&"blow":
			if big == null:
				if pony.call("is_dashing") and st_t < 3.0:
					return
				_wanted = by_tier(6, 7, 8)
				big = Node3D.new()
				add_child(big)
				big_body = part(&"balloon", big, Vector3.ZERO, 0.3)
				tint(big_body, COLORS[0])
				pony_face(_center)
				_blown = 0
				st_t = 0.0
				return
			# In five breaths.
			if _blown < 5 and st_t > (0.32 if misses == 0 else 0.16) * _blown:
				_blown += 1
				scene_cue(&"cc_puff", -4.0, 0.7 + 0.1 * _blown)
				big_body.create_tween().tween_property(self, "_size", BIG * _blown / 5.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				pony_act(&"nod")
			_hold_up(on_ground(_center))
			# The little ones, one a tick.
			if balloons.size() < _wanted + 2:
				var i := balloons.size()
				var a := TAU * i / (_wanted + 2) + 0.3
				var g := on_ground(_center + Vector3(cos(a), 0, sin(a)) * (3.4 + 2.2 * (i % 2)))
				balloons.append(_balloon(i, g, g + Vector3(0, HANG + NOSE, 0)))
				return
			if st_t > (1.9 if misses == 0 else 1.0):
				if misses == 0:
					say("Hold this a second?")
				_cue.global_position = on_ground(_center)
				_cue.visible = true
				_go(&"hold")
		&"hold":
			_hold_up(on_ground(_center))
			pony_face(_center)
			if st_t > 0.4 and flat(player.global_position, _center) < 1.1:
				_cue.visible = false
				_from = player.global_position
				sound(&"sparkle", _from)
				_go(&"itch")
		&"itch":
			# You have hold of it, your hooves off the grass; and there he stands with that horn.
			var k := clampf(st_t / 0.4, 0.0, 1.0)
			_hold_up(on_ground(_center) + Vector3(0, 0.35 * k, 0))
			ride(_from.lerp(on_ground(_center) + Vector3(0, 0.35 * k, 0), k), true)
			pony_face(_center)
			if misses == 0 and st_t > 0.7 and st_t - delta <= 0.7:
				show_mood(&"coy", 1.0)
			if st_t > (1.3 if misses == 0 else 0.6):
				pony_act(&"nod")
				show_mood(&"oh", 2.0)
				say(["Oops.", "Oops. Again."][mini(misses, 1)])
				sound(&"scoop_pop", _center + Vector3(0, 2, 0))
				scene_cue(&"g3_raspberry", 0.0)
				_noise = 2.8
				_at = on_ground(_center) + Vector3(0, 0.35, 0)
				_heading = -_view.rotated(Vector3.UP, 0.7)
				_air = 1.0
				_go(&"fly")
		&"fly":
			_fly(delta)
		&"empty":
			if st_t > 1.2:
				if _took >= _wanted:
					_limp()
				else:
					_from = player.global_position
					_blown = 0
					_size = 0.3
					pony_to(on_ground(_center - _view * 1.8), 6.0)
					for b in balloons:
						if not b["up"] and _took > _wanted / 2:
							_took -= 1
							b["up"] = true
							(b["body"] as Node3D).visible = true
							(b["string"] as Node3D).visible = true
					_go(&"blow")
		&"limp":
			_flop()


## It stands over `at`, its neck where you would take hold of it.
func _hold_up(at: Vector3) -> void:
	big.global_position = at + Vector3(0, 1.7 + _size * 0.54, 0)
	big.rotation = Vector3(0.05 * sin(t * 1.4), 0, 0.05 * sin(t * 1.9))
	big_body.scale = Vector3.ONE * _size


func _fly(delta: float) -> void:
	_air = maxf(0.0, _air - delta / (by_tier(11.0, 10.0, 9.0) * (1.4 if eased else 1.0)))
	_noise -= delta
	if _noise <= 0.0:
		_noise = 2.8
		scene_cue(&"g3_raspberry", 0.0, 0.9 + 0.5 * (1.0 - _air))
	# It goes where it likes, and where you lean, about half and half.
	var wish := ride_wish()
	if wish.length() > 0.2:
		_heading = _heading.slerp(wish.normalized(), 1.0 - exp(-5.0 * delta)) if _heading.dot(wish.normalized()) > -0.98 else _heading.rotated(Vector3.UP, 4.0 * delta)
	_heading = _heading.rotated(Vector3.UP, sin(t * 5.0) * by_tier(0.9, 1.3, 1.7) * delta).normalized()
	var off := (_at - _center) * Vector3(1, 0, 1)
	if off.length() > ROOM - 1.0 and _heading.dot(off) > 0.0:
		_heading = _heading.slerp(-off.normalized(), 1.0 - exp(-7.0 * delta)).normalized()
	_at += _heading * lerpf(4.6, 7.0, _air) * delta
	off = (_at - _center) * Vector3(1, 0, 1)
	if off.length() > ROOM:
		_at = _center + off.normalized() * ROOM
	var up := HANG * clampf(st_t / 0.6, 0.0, 1.0) + 0.16 * sin(t * 9.0)
	_at.y = ground(_at.x, _at.z) + up
	ride(_at)
	ride_facing(atan2(-_heading.x, -_heading.z), 0.3 * sin(t * 7.0), &"struggle")
	_size = lerpf(1.0, BIG, _air)
	big_body.scale = Vector3(1.0 + 0.12 * sin(t * 37.0), 1.0 + 0.12 * cos(t * 31.0), 1.0) * _size
	var to := _at + Vector3(0, 1.75, 0)
	big.global_position = to + (_heading * 0.75 + Vector3(0, 0.65, 0)).normalized() * _size * 0.54
	big.basis = Basis(Quaternion(Vector3.UP, (_heading * 0.75 + Vector3(0, 0.65, 0)).normalized())) * Basis(Vector3.UP, t * 6.0)
	if int(t * 14.0) != int((t - delta) * 14.0):
		puff(to - _heading * 0.4, 0.6, Color(1, 1, 1, 0.6), 0.3, 0.35)
	var nose := _at + Vector3(0, NOSE, 0)
	for i in balloons.size():
		var b: Dictionary = balloons[i]
		if b["up"] and flat(b["at"], nose) < 1.05:
			_pop(i)
			_took += 1
			sound(StringName("dig_gem_%d" % clampi(_took, 1, 9)), nose)
	if _took >= _wanted or _air <= 0.0:
		ride_end()
		if _took >= _wanted:
			say("WOOOO!")
		_go(&"empty")
		scene_cue(&"g3_raspberry", -8.0, 1.9)
		if _took < _wanted:
			say("Aw. All out.")
			fail()


## What is left of it comes down on the one horn it could.
func _limp() -> void:
	pony_to(on_ground(player.global_position - _view * 2.0), 6.0)
	_from = big.global_position
	_go(&"limp")


func _flop() -> void:
	var k := clampf((st_t - 0.5) / 0.9, 0.0, 1.0)
	var v: Node3D = pony.get(&"visuals")
	var on := pony.global_position + Vector3(0, 1.95, 0) + (v.global_basis.z.normalized() * -0.45 if v != null else Vector3.ZERO)
	big.global_position = _from.lerp(on, k) + Vector3(sin(k * 9.0) * 0.5 * (1.0 - k), sin(k * PI) * 1.4, 0)
	big.rotation = Vector3(0, 0, 0.5 * sin(k * 12.0) * (1.0 - k) + 1.3 * k)
	big_body.scale = Vector3(0.75, 1.0 - 0.72 * k, 0.75)
	if not pony.call("is_dashing"):
		pony_face(player.global_position)
	if k >= 1.0 and st_t > 1.7:
		say("Worth it.")
		show_mood(&"grin", 4.0)
		win()


# --- the hen ----------------------------------------------------------------------------------------------

const Critters := preload("res://encounters/critters.gd")
const AROUND := 3.1
var hen: Node3D
var pail: Node3D
var hers: Array[Node3D] = []
var _steps := 9
var _top := Vector3.ZERO
var _cluck := 0.0


func _hen_part(delta: float) -> void:
	match st:
		&"up":
			if hen == null:
				_steps = by_tier(7, 9, 11)
				pail = model(&"back_basket", on_ground(_center) + Vector3(0, 0.7, 0), 1.2)
				hen = Critters.chicken(Color(0.97, 0.95, 0.9))
				pail.add_child(hen)
				hen.position = Vector3(0, -0.1, 0)
				hen.scale = Vector3.ONE * 1.05
				for i in 3:
					var b := part(&"balloon", pail, Vector3(0.55 * cos(i * TAU / 3.0), 1.75 + 0.15 * i, 0.55 * sin(i * TAU / 3.0)), 0.95)
					tint(b, COLORS[i + 1])
					var line := part(&"balloon_string", b, Vector3(0, -0.5, 0))
					line.scale.y = 1.0
					hers.append(b)
				_top = on_ground(_center) + Vector3(0, FIRST_Y + RISE * (_steps - 1) + 1.0, 0)
				scene_cue(&"cluck", -2.0)
				say("Uh. That's somepony's hen.")
				return
			# Up she goes, not at all pleased.
			var k := smoothstep(0.0, 1.0, clampf(st_t / 2.4, 0.0, 1.0))
			pail.global_position = (on_ground(_center) + Vector3(0, 0.7, 0)).lerp(_top, k)
			_flap(delta)
			if balloons.size() < _steps and st_t > 0.15 * balloons.size() + 0.4:
				_stair(balloons.size())
				return
			if k >= 1.0 and balloons.size() >= _steps:
				say("Up you go! Quick!")
				start = on_ground(balloons[0]["at"] - dir * RUN_UP)
				_cue.global_position = start
				_light_next()
				_bot_back = true
				_go(&"climb")
		&"loose":
			_come_down(delta)


## A stair that winds round the middle, a step of it.
func _stair(i: int) -> void:
	if i == 0:
		# (You come at the first along the edge of the ring, the way the stair goes.)
		dir = _view.cross(Vector3.UP).normalized()
		side = dir.cross(Vector3.UP).normalized()
	var a := (SPACING * 0.93 / AROUND) * i
	var out := _view.rotated(Vector3.UP, a if _view.rotated(Vector3.UP, 0.1).dot(dir) > 0.0 else -a)
	var g := on_ground(_center + out * AROUND)
	var at := Vector3(g.x, ground(_center.x, _center.z) + FIRST_Y + RISE * i, g.z)
	balloons.append(_balloon(i, g, at))


func _drift(delta: float) -> void:
	pail.global_position = _top + Vector3(0.25 * sin(t * 0.8), 0.15 * sin(t * 1.3), 0.2 * cos(t * 0.7))
	_flap(delta)


func _flap(delta: float) -> void:
	pail.rotation.z = 0.1 * sin(t * 2.4)
	hen.rotation.y += delta * 0.8
	hen.position.y = -0.1 + 0.05 * absf(sin(t * 8.0))
	_cluck -= delta
	if _cluck <= 0.0:
		_cluck = 2.2
		scene_cue(&"cluck", -9.0, randf_range(0.95, 1.15))


## You are up: two of hers go with your last, and down she comes under the third.
func _cut_loose() -> void:
	for i in 2:
		var at := hers[i].global_position
		hers[i].visible = false
		puff(at, 1.1, COLORS[i + 1].lightened(0.35), 0.1, 0.35)
		burst(at, COLORS[i + 1], 6, 0.0)
	sound(&"scoop_pop", pail.global_position)
	say("You got her!")
	_from = pail.global_position
	_top = on_ground(_center + _view * 0.6) + Vector3(0, 0.75, 0)
	pony_to(on_ground(_center + _view * 0.6 + dir * 1.9), 4.0)
	_go(&"loose")


func _come_down(delta: float) -> void:
	var k := clampf(st_t / 2.0, 0.0, 1.0)
	pail.global_position = _from.lerp(_top, k * k * (3.0 - 2.0 * k)) + _view.cross(Vector3.UP) * sin(k * 9.0) * 0.6 * (1.0 - k)
	_flap(delta)
	if k < 1.0:
		return
	if not pony.call("is_dashing"):
		pony_face(pail.global_position)
	if st_t > 2.5 and st_t - delta <= 2.5:
		show_mood(&"coy", 1.2)
	if st_t > 3.2 and hers[2].visible:
		# (He held out as long as he could.)
		pony_act(&"nod")
		var at := hers[2].global_position
		hers[2].visible = false
		puff(at, 1.2, COLORS[3].lightened(0.35), 0.1, 0.35)
		burst(at, COLORS[3], 10, 0.0)
		sound(&"scoop_pop", at)
		scene_cue(&"cluck", 0.0, 1.3)
		pail.create_tween().tween_property(pail, "global_position", _top - Vector3(0, 0.1, 0), 0.15)
		say("Couldn't help it.")
		show_mood(&"grin", 4.0)
	if st_t > 3.9:
		win()


func ride_lost() -> void:
	super()
	if part_now == &"big" and st in [&"itch", &"fly"]:
		_size = 0.3
		_blown = 0
		_go(&"blow")


func play_shot() -> Array:
	var c := on_ground(_center)
	if part_now == &"big" and st in [&"itch", &"fly"]:
		return [c + _view * 11.0 + Vector3(0, 7.0, 0), c + Vector3(0, 1.6, 0)]
	if part_now == &"hen" and st == &"climb" and next_i > 0:
		var y := clampf(player.global_position.y - c.y, 0.0, 12.0)
		return [c + _view * 11.5 + Vector3(0, 2.5 + 0.85 * y, 0), c + Vector3(0, 1.8 + 0.85 * y, 0)]
	if part_now == &"strings" and round_i == 0 and next_i == 0:
		return LookHere.opening(self, (balloons[0]["at"] as Vector3) - Vector3(0, 1.0, 0))
	return []


func _bot_big(want_win: bool) -> Dictionary:
	if st == &"hold":
		return {"to": _center}
	if st != &"fly" or not want_win:
		return {"to": Vector3.INF}
	var best := INF
	var to := Vector3.INF
	for b in balloons:
		var way := ((b["at"] as Vector3) - _at) * Vector3(1, 0, 1)
		var d := way.length() * (1.6 - 0.6 * way.normalized().dot(_heading))
		if b["up"] and d < best:
			best = d
			to = player.global_position + way.normalized() * 2.0
	return {"to": to}


func count() -> String:
	return "%d/%d" % [next_i, balloons.size()] if part_now != &"big" and not balloons.is_empty() and phase == &"play" else ""


func task() -> String:
	if part_now == &"big":
		return "Hold the big balloon" if st in [&"blow", &"hold", &"itch"] else "Steer into the small balloons"
	if part_now == &"hen":
		return "Bounce up balloon by balloon"
	return "Steer to the next balloon" if phase == &"play" and next_i > 0 else "Jump and pop the first balloon"


func bot(want_win: bool) -> Dictionary:
	if _set and phase == &"play" and part_now == &"big":
		return _bot_big(want_win)
	if not _set or phase != &"play" or _rest > 0.0 or next_i >= balloons.size():
		return {"to": Vector3.INF}
	var p := player.global_position
	var b: Vector3 = balloons[next_i]["at"]
	if next_i > 0:
		# Playing it wrong: she lets herself drop.
		return {"to": b, "speed": 5.0} if want_win else {"to": Vector3.INF}
	var a := (p - b).dot(dir)
	var off := absf((p - b).dot(side))
	if off > 1.0 or a > -0.6 and not _airborne():
		_bot_back = true
	if _bot_back:
		if flat(p, start) < 0.9:
			_bot_back = false
		return {"to": start}
	return {"to": b + dir, "jump": a > -1.6 and not _airborne()}


var _bot_back := true
