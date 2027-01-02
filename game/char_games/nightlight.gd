extends "res://char_games/char_game.gd"
## NIGHT LIGHT: Princess Bingo, on the moon swing. He is Twilight's and Shining Armor's dad, the moon is his mark, and he has
## hung it on two threads from a star for you, and he pushes. A bingo card hangs in the sky before it. Climb on, lean to go
## higher, let go at the front of it: every square you sail through is stamped. THREE IN A ROW.
## 1. The first card, its middle one free. A leap that stamps nothing is a soft fail.
## 2. Far off his daughter has her entrance exam, and a pink light comes over the hill. He is a cactus now. In a pot. The new
##    card hangs higher; but swing back into HIM, and see how high you go. (On the other visit it turns everything light: he
##    floats off upside down, the squares drift, and you come down like a feather.)
## 3. DOUBLE BINGO: two lines on that one; and he is himself again, but for the flower.
## (Made over 2026-12-27: it was one star, then two, then three, on the same swing with the same push.)
##
## THE WIKI ("Once Upon a Zeppelin", "The Cutie Mark Chronicles" and their galleries; looked at 2026-12-27): blue coat, two
## dark blues in the mane, gold eyes, a crescent moon; Princess Bingo with its brass cage of balls, sheets and stampers ("This
## Princess Bingo is great!"), and he winks. At filly Twilight's exam her magic runs away with her in a blaze of pink, and
## he is a tall green saguaro with a yellow flower on it in an orange pot, Twilight Velvet a smaller plant; put right again,
## the two of them sit there dazed. Ours: Velvet is not here (there is no model of her), and he tells you not to tell her.

const LookHere := preload("res://world/look_here.gd")
const L := 5.04
const SEAT := 0.78
## The swing's own pull (rad/s2 for each radian): three seconds there and back.
const W2 := 4.6
const MAX_A := 1.12
## High enough to reach a square: from here on the line is about the jump.
const HIGH := 0.7
const MOON := Color(1.0, 0.93, 0.55)
const GOLD := Color(1.0, 0.84, 0.35)

var c := Vector3.ZERO
var dir := Vector3(0, 0, 1)
var side := Vector3(1, 0, 0)
var hook := Vector3.ZERO
var moon: Node3D
var big: Node3D
var lamp: OmniLight3D
var cue: Decal
var th := 0.0
var om := 0.0
## The card: nine of {"node", "card", "mark", "at", "home", "on", "col", "row"}
var cells: Array[Dictionary] = []
## 0 the first card, 1 the second; and what comes over the hill between them.
var card := 0
var cage: Node3D
var cactus: Node3D
var plant: Node3D
## &"cactus" or &"float": never the same twice running.
static var _last_turn := -1
var turn_kind: StringName = &"cactus"
## Seconds into the pink light (-1: not now).
var surge := -1.0
var _wave: Node3D
var _pricked := false
var _calls := 0
var _hidden_him := false
var pump := 0.85
var reach := 1.35
var kick := 0.16
var spot := Vector3.ZERO
var flying := false
var _air := 0.0
var _caught := 0
var _run := Vector3.ZERO
var _spin := false
var _on := 0.0
var _cool := 0.0
var _from := Vector3.ZERO
var _was_om := 0.0
var _built := false
var _demo := 0
var _dv := Vector2.ZERO
var _dp := Vector2.ZERO
var _end := -1.0
var _bright := 0.0
var _wait := 0.0
var _leaps := 0
## Leaps when this card was dealt: from the second on, one line will do.
var _dealt := 0


func begin() -> void:
	timeout = 34.0
	show_seconds = 5.8
	shot_fades = false
	_last_turn = 1 - _last_turn if _last_turn >= 0 else 0
	turn_kind = [&"cactus", &"float"][_last_turn]
	show_lens = true
	pump = by_tier(0.95, 0.85, 0.78)
	reach = by_tier(1.0, 0.92, 0.85)


func arena_size() -> float:
	return 8.0


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	_sway(delta)
	var d := show_dist(dist)
	# Round a corner from it you would miss his turn: he waits till you can see the swing.
	if not _sided:
		_pick_side()
		if _sided:
			_deal(0)
		d = INF
	elif phase == &"show" and not _show_live and _wait < 15.0 and not open_line(player.global_position, c):
		_wait += delta
		d = INF
	super(delta, d)
	_hang()


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	var away := pony.global_position - player.global_position
	away.y = 0.0
	away = away.normalized() if away.length_squared() > 0.01 else Vector3.BACK
	var lane := clear_lane(away, 5.5, 9.5)
	dir = lane[1]
	c = lane[0]
	_arena_c = c
	side = dir.cross(Vector3.UP).normalized()
	# Over the highest ground it swings across.
	var y := c.y
	for k in 7:
		var p := c + dir * (k - 3) * 0.6
		y = maxf(y, ground(p.x, p.z))
	c.y = y
	hook = c + Vector3(0, L + SEAT, 0)
	moon = model(&"moon_swing", hook)
	tint(moon, MOON, 0.2)
	big = model(&"star", hook + Vector3(0, 0.45, 0), 3.0, -dir)
	tint(big, GOLD, 0.35)
	for s: float in [-1.0, 1.0]:
		var cl := model(&"cloud", hook + side * s * 1.0 + dir * s * 0.35 + Vector3(0, 0.1, 0), 1.7, -dir)
		tint(cl, Color(0.8, 0.84, 1.0), 0.18)
	lamp = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.92, 0.7)
	lamp.light_energy = 0.6
	lamp.omni_range = 8.0
	lamp.shadow_enabled = false
	add_child(lamp)
	cue = ground_cue(c, MOON, 1.4, 2.0)
	spot = open_spot(c - dir * 5.4 + side * 1.3, 0.8, 2.5)
	cage = model(&"nl_cage", on_ground(open_spot(spot + side * 1.5, 0.5, 2.0)), 1.0, side)
	pony_to(open_spot(c + side * 1.6, 0.7, 2.0), 4.0)


func _seat_at(a: float) -> Vector3:
	return hook + dir * L * sin(a) - Vector3(0, L * cos(a), 0)


## Out along the way it swings.
func _way(a: float) -> Vector3:
	return dir * cos(a) + Vector3(0, sin(a), 0)


## Its horns stand before you and behind you, so from beside it you ride in a great bright smile.
func _swing_basis(a: float) -> Basis:
	return Basis(dir, Vector3.UP, side) * Basis(Vector3.BACK, a)


## How high it is swinging: the angle it will get to.
func _amp() -> float:
	return acos(clampf(cos(th) - om * om / (2.0 * W2), -1.0, 1.0))


func _sway(delta: float) -> void:
	om -= W2 * sin(th) * delta
	om *= exp(-(0.05 if riding or phase == &"show" else 1.1) * delta)
	th += om * delta
	_bright = lerpf(_bright, clampf(_amp() / 0.9, 0.0, 1.0) if riding else 0.0, 1.0 - exp(-3.0 * delta))


func _hang() -> void:
	if moon == null:
		return
	moon.global_transform = Transform3D(_swing_basis(th), hook)
	tint(moon, MOON, 0.18 + 0.4 * _bright)
	lamp.global_position = _seat_at(th) + Vector3(0, 1.6, 0) - dir * 1.0
	big.rotation.z = sin(t * 0.9) * 0.1
	for o in cells:
		if card == 1 and turn_kind == &"float":
			# (Row by row, to and fro.)
			o.at = (o.home as Vector3) + dir * 0.6 * sin(t * 0.9 + float(o.row) * 2.1) + Vector3(0, 0.12 * sin(t * 1.7 + float(o.col)), 0)
		(o.node as Node3D).global_position = (o.at as Vector3) + Vector3(0, sin(t * 1.4 + float(o.col)) * 0.05, 0)


# --- the card ----------------------------------------------------------------------------

const STEP := 1.42


## The nine of them, in the plane you fly in: from beside the swing it is a bingo card.
func _deal(i: int) -> void:
	card = i
	_dealt = _leaps
	for o in cells:
		var old: Node3D = o.node
		var out := old.create_tween()
		out.tween_property(old, "scale", Vector3.ONE * 0.02, 0.25)
		out.tween_callback(old.queue_free)
	cells.clear()
	var low := 2.75 if i == 0 else 4.35
	var near := 4.1 if i == 0 else 4.6
	for row in 3:
		for col in 3:
			var at := c + dir * (near + STEP * col) + Vector3(0, low + STEP * row, 0)
			var n := model(&"nl_cell", at, 0.02, side)
			var o := {"node": n, "card": n.find_child("Card*", true, false), "mark": n.find_child("Mark*", true, false),
				"at": at, "home": at, "on": false, "col": col, "row": row}
			(o.mark as Node3D).visible = false
			tint(o.card, CARD, 0.1)
			cells.append(o)
			n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.05 * (row * 3 + col))
	sound(&"card_flip", c + dir * 5.0)
	if i == 0 or turn_kind == &"float":
		# The middle one is free. It always is. (But not in a pot.)
		_stamp(cells[4], false)


const CARD := Color(1.0, 0.96, 0.84)
const STAMPED := Color(1.0, 0.62, 0.82)


func _stamp(o: Dictionary, loud := true) -> void:
	o.on = true
	(o.mark as Node3D).visible = true
	tint(o.card, STAMPED, 0.22)
	if not loud:
		return
	_caught += 1
	_calls += 1
	var n: Node3D = o.node
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3(1.35, 1.35, 1.0), 0.08)
	tw.tween_property(n, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sound(&"mail_stamp", o.at)
	sound(StringName("dig_gem_%d" % clampi(2 + _calls, 1, 9)), o.at)
	for k in 7:
		var a := TAU * k / 7.0
		var g := glow_sprite(&"star", o.at, 0.42, GOLD.lightened(0.3))
		var fly := g.create_tween()
		fly.tween_property(g, "global_position", (o.at as Vector3) + dir * cos(a) * 1.2 + Vector3(0, sin(a) * 1.2, 0), 0.4).set_ease(Tween.EASE_OUT)
		fly.parallel().tween_property(g, "scale", Vector3.ONE * 0.05, 0.5)
		fly.tween_callback(g.queue_free)
	jolt(0.06)


const LINES: Array = [[0, 1, 2], [3, 4, 5], [6, 7, 8], [0, 3, 6], [1, 4, 7], [2, 5, 8], [0, 4, 8], [2, 4, 6]]


## Three in a row: which, or [].
func _line() -> Array:
	for l: Array in LINES:
		if l.all(func(i: int) -> bool: return cells[i].on):
			return l
	return []


var _one := false


func _lines() -> int:
	return LINES.filter(func(l: Array) -> bool: return l.all(func(i: int) -> bool: return cells[i].on)).size()


## WHERE YOU WOULD GO: the square you sail into if you let go at the front of the swing as it is now (strangers: "every square is
## blank: which one would I hit?", 2026-12-31). The same leap as _jump_off() makes. -1: none, or you are not on it.
const AIM := Color(0.55, 0.95, 1.0)
var _aim := -1
var _aim_for := -1.0


func _aim_at() -> void:
	if not riding:
		_aim = -1 if not flying else _aim
		_aim_for = -1.0
		return
	var amp := _amp()
	if absf(amp - _aim_for) < 0.04:
		return
	_aim_for = amp
	_aim = -1
	var p := clampf(amp / MAX_A, 0.0, 1.0)
	var at := _seat_at(minf(amp, 0.75)) + Vector3(0, 1.0, 0)
	var v := Vector2(lerpf(1.4, 4.3, p), lerpf(2.4, 7.9, p))
	var pull := absf((player as CharacterBody3D).get_gravity().y) if player is CharacterBody3D else 9.8
	var near := reach
	for k in 36:
		at += (dir * v.x + Vector3(0, v.y, 0)) / 30.0
		v.y = maxf(v.y - pull / 30.0, -5.5)
		for i in cells.size():
			var far := (cells[i].at as Vector3).distance_to(at)
			if not cells[i].on and far < near:
				near = far
				_aim = i
		if _aim >= 0 and near < reach * 0.5:
			return


## The squares that want one more for a line.
func _wanted() -> Array[int]:
	var out: Array[int] = []
	for l: Array in LINES:
		var off := l.filter(func(i: int) -> bool: return not cells[i].on)
		if off.size() == 1 and not out.has(off[0]):
			out.append(off[0])
	return out


func _mind_the_card() -> void:
	if cells.is_empty():
		return
	var want := _wanted()
	if card == 0:
		_aim_at()
	for i in cells.size():
		var o := cells[i]
		if o.on:
			continue
		var hot := want.has(i)
		var look := 2 if i == _aim else (1 if hot else 0)
		if look != int(o.get("look", 0)):
			o["look"] = look
			tint(o.card, [CARD, GOLD, AIM][look], [0.1, 0.4, 0.7][look])


func _bingo(l: Array) -> void:
	for i in l.size():
		var o := cells[l[i]]
		tint(o.card, GOLD, 0.8)
		var n: Node3D = o.node
		var tw := n.create_tween()
		tw.tween_interval(0.12 * i)
		tw.tween_property(n, "scale", Vector3.ONE * 1.4, 0.12)
		tw.tween_property(n, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		burst(o.at, GOLD, 8, 0.05)
	scene_cue(&"fanfare", -5.0)
	pony_act(&"hop")
	show_mood(&"grin", 2.0)


# --- what comes over the hill --------------------------------------------------------------

const PINK := Color(1.0, 0.45, 0.85)


func _surge(delta: float) -> void:
	var was := surge
	surge += delta
	var him := pony.global_position
	if was < 0.6 and surge >= 0.6:
		say("Oh! That'll be my little g--")
		pony_face(c + dir * 9.0)
		pony_act(&"look")
		_wave = Node3D.new()
		add_child(_wave)
		for k in 3:
			var g := glow_sprite(&"ring" if k == 0 else &"puff", Vector3.ZERO, [7.0, 5.0, 3.0][k], [PINK, Color(PINK, 0.8), Color(1.0, 0.85, 0.97, 0.95)][k])
			g.reparent(_wave, false)
			g.position = Vector3.ZERO
		scene_cue(&"whoosh_by", 0.0, 0.7)
	if is_instance_valid(_wave):
		var k := clampf((surge - 0.6) / 0.9, 0.0, 1.0)
		_wave.global_position = (him + dir * 26.0 + Vector3(0, 9.0, 0)).lerp(him + Vector3(0, 1.2, 0), k * k)
		_wave.scale = Vector3.ONE * lerpf(0.4, 1.3, k)
		if k >= 1.0:
			_wave.queue_free()
			_wave = null
			_struck()
	if was < 2.9 and surge >= 2.9:
		surge = -1.0
		_deal(1)


func _struck() -> void:
	jolt(0.35)
	scene_cue(&"party_pop", -2.0)
	sound(&"boom_big", pony.global_position)
	burst(pony.global_position + Vector3(0, 1.2, 0), PINK, 18, 0.2)
	puff(pony.global_position + Vector3(0, 1.0, 0), 3.4, Color(1.0, 0.7, 0.93, 0.95), 0.6, 0.8)
	if turn_kind == &"cactus":
		# Where the swing comes back to.
		_him(false)
		var at := on_ground(c - dir * 4.75)
		cactus = model(&"nl_cactus", pony.global_position, 0.1, dir)
		plant = cactus.find_child("Cactus*", true, false) as Node3D
		var tw := cactus.create_tween()
		tw.tween_property(cactus, "scale", Vector3(1.0, 1.25, 1.0), 0.2)
		tw.tween_property(cactus, "scale", Vector3.ONE * 1.05, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.3)
		# Hop, hop, in his pot, to where he can push.
		var from := on_ground(pony.global_position)
		for k in 2:
			tw.tween_method(func(x: float) -> void: cactus.global_position = from.lerp(at, (k + x) * 0.5) + Vector3(0, 0.6 * sin(x * PI), 0), 0.0, 1.0, 0.28)
			tw.tween_callback(sound.bind(&"hoof_wood", at))
		load("res://ui/bark.gd").game_line(cactus, "...")
	else:
		load("res://ui/bark.gd").game_line(pony, "Whoooa! UP we go!")
		show_mood(&"gasp", 2.5)


func _him(shown: bool) -> void:
	_hidden_him = not shown
	var v := pony.get(&"visuals") as Node3D
	if v != null:
		v.visible = shown


## Upside down, and not worried: he floats by the swing and pushes from there.
func _float_him(on: bool, delta: float) -> void:
	var v := pony.get(&"visuals") as Node3D
	if v == null or phase != &"play":
		return
	var up := 1.0 if on else 0.0
	_afloat = move_toward(_afloat, up, delta * 0.9)
	for m: StringName in [&"no_floor", &"meant_upside"]:
		if _afloat > 0.0:
			pony.set_meta(m, true)
		elif pony.has_meta(m):
			pony.remove_meta(m)
	if _afloat <= 0.0:
		return
	var k := smoothstep(0.0, 1.0, _afloat)
	v.position.y = 2.6 * k + 0.25 * sin(t * 1.3) * k
	v.rotation.x = PI * 0.9 * k + 0.12 * sin(t * 0.9) * k
	if not on and _afloat <= 0.01:
		v.position.y = 0.0
		v.rotation.x = 0.0


var _afloat := 0.0


## You have swung back into him. OW.
func _prickle() -> void:
	_pricked = true
	om = maxf(om, 0.0) + 0.9
	_boost = 1.0
	jolt(0.22)
	scene_cue(&"bonk", -4.0, 1.5)
	scene_cue(&"pinkie_squeak", -6.0)
	load("res://ui/bark.gd").game_line(player, ["OW!", "OW! Again!", "OWWW!"][_calls % 3])
	burst(_seat_at(th) + Vector3(0, 0.4, 0) - dir * 0.6, Color(1.0, 0.95, 0.7), 10, 0.0)
	var tw := plant.create_tween()
	tw.tween_property(plant, "rotation:x", 0.0, 0.0)
	tw.tween_property(plant, "rotation:x", -0.3, 0.08)
	tw.tween_property(plant, "rotation:x", 0.12, 0.16)
	tw.tween_property(plant, "rotation:x", 0.0, 0.25)


var _boost := 0.0


# --- from beside it ------------------------------------------------------------------------

var _view := Vector3.ZERO


## Which side of the swing there is a clear sight of it all from.
## A little of it a frame: all of it in one was 200 ms.
func _pick_side() -> void:
	var from := Time.get_ticks_usec()
	var points: Array[Vector3] = [c + dir * 7.6 + Vector3(0, 6.5, 0), c + dir * 5.0 + Vector3(0, 3.5, 0), c + dir * 9.6 + Vector3(0, 1.0, 0),
		c + dir * 8.6 + Vector3(0, 1.0, 0), c + dir * 9.6 + Vector3(0, 4.5, 0), c - dir * 4.6 + Vector3(0, 1.4, 0), c + Vector3(0, 1.5, 0), hook]
	var turns: Array[float] = [0.0, 0.15, -0.15, 0.3, -0.3, 0.5, -0.5]
	while not _sided and Time.get_ticks_usec() - from < 1500:
		@warning_ignore("integer_division")
		var turn: float = turns[_try / 4]
		@warning_ignore("integer_division")
		var far := 11.0 if (_try / 2) % 2 == 0 else 9.8
		if _try_p == 0:
			var out := side * (1.0 if _try % 2 == 0 else -1.0)
			_try_at = c + dir * 2.2 + Vector3(0, 3.8, 0) + out.rotated(Vector3.UP, turn) * far
			_try_at.y = maxf(_try_at.y, ground(_try_at.x, _try_at.z) + 1.2)
			_try_v = far * 0.02 - absf(turn) * 0.5 + points.size()
		# (All of it, and where you come down; and no wall at the lens's own elbow.)
		var p := points[_try_p]
		if not clear_view(_try_at, p) or drawn_between(_try_at, p):
			_try_v -= 1.0
		_try_p += 1
		if _try_v <= _best_v or _try_p >= points.size():
			if _try_v > _best_v:
				_best_v = _try_v
				_view = _try_at
			_try_p = 0
			_try += 1
			_sided = _try >= TRIES


var _sided := false
var _try := 0
var _try_p := 0
var _try_at := Vector3.ZERO
var _try_v := 0.0
var _best_v := -INF
const TRIES := 28


func play_shot() -> Array:
	if not _sided:
		return []
	if riding or flying or surge >= 0.0 or _end >= 0.0 and _end < 3.4:
		return [_view, c + dir * (2.0 if card == 0 or surge >= 0.0 else 2.3) + Vector3(0, 3.0 if card == 0 else 3.7, 0)]
	return LookHere.opening(self, c + dir * 0.5) if _leaps == 0 else []


## How the leap goes: (along, up) speed for a jump off now. A big swing, let go on the way up,
## goes far; let go on the way back it only drops you.
func _leap() -> Vector2:
	var p := clampf(_amp() / MAX_A, 0.0, 1.0) + 0.14 * _boost
	var when := 1.0 if om > 0.0 and th > 0.12 else (0.6 if om > 0.0 or th > 0.5 else 0.25)
	return Vector2(lerpf(1.4, 4.3, p), lerpf(2.4, 7.9, p)) * Vector2(when, lerpf(0.5, 1.0, when))


# --- show -----------------------------------------------------------------------------

func her_place() -> Vector3:
	return on_ground(c) if _built else Vector3.INF


func demo_focus() -> Vector3:
	return c + dir * 2.0 + Vector3(0, 2.7, 0) if _built else Vector3.INF


## From beside it, as you will see it yourself.
func show_from() -> Vector3:
	return _view if _sided else Vector3.INF


func demo(delta: float, st: float) -> void:
	var hers: Node3D = pony.get(&"visuals")
	if hers == null:
		return
	_mind_the_card()
	if _demo == 0:
		_demo = 1
		say("Princess Bingo! Three in a row!")
	elif _demo == 1 and st > 0.9:
		_demo = 2
		# (On the swing, and off it through the air: systems/watch/.)
		pony.set_meta(&"no_floor", true)
		pony.global_position = on_ground(c) + Vector3(0, 0.05, 0)
		pony_face(c + dir * 9.0)
		pony_act(&"jump")
		om = -1.95
		sound(&"scoop_pop", c)
	elif _demo == 2:
		pony_face(pony.global_position + dir * 9.0)
		var to := _seat_at(th) - pony.global_position
		hers.position = hers.position.lerp(to, clampf((st - 0.9) / 0.25, 0.0, 1.0))
		if st > 1.8 and om > 0.0 and th > 0.42:
			_demo = 3
			_dp = Vector2(L * sin(th), hers.position.y)
			_dv = Vector2(4.0, 5.9)
			pony_act(&"jump")
			sound(&"boom_launch", _seat_at(th))
	elif _demo == 3:
		_dv.y = maxf(_dv.y - 9.8 * delta, -5.5)
		_dp += _dv * delta
		hers.position = dir * _dp.x + Vector3(0, _dp.y, 0)
		for o in cells:
			if not o.on and (pony.global_position + hers.position + Vector3(0, 1, 0)).distance_to(o.at) < 0.95:
				_stamp(o)
		if _dp.y <= 0.05 or st > 5.2:
			_demo = 4
			pony.remove_meta(&"no_floor")
			hers.position = Vector3.ZERO
			pony.global_position = on_ground(c + dir * _dp.x) + Vector3(0, 0.05, 0)
			pony_to(spot, 6.0)
			say("Your turn! I'll push!")


func start_play() -> void:
	var hers: Node3D = pony.get(&"visuals")
	if hers != null:
		hers.position = Vector3.ZERO
	if pony.has_meta(&"no_floor"):
		pony.remove_meta(&"no_floor")
	if _demo < 4:
		pony.global_position = on_ground(pony.global_position) + Vector3(0, 0.05, 0)
	pony_to(spot, 6.0)
	# A new card for you.
	_caught = 0
	_calls = 0
	_deal(0)
	th *= 0.3
	om = 0.0
	LookHere.at(self, c + dir * 2.0)


# --- play -----------------------------------------------------------------------------

func step(delta: float, _dist: float) -> void:
	if _end >= 0.0:
		_finale(delta)
		return
	_mind_the_card()
	(cage.find_child("Cage*", true, false) as Node3D).rotation.z -= delta * (9.0 if flying else 1.2)
	if turn_kind == &"float":
		_float_him(card == 1 or surge > 1.5, delta)
	if surge >= 0.0:
		_surge(delta)
	if pony != null and not pony.call("is_dashing") and not _hidden_him and surge < 0.0:
		pony_face(_seat_at(th))
	_cool = maxf(0.0, _cool - delta)
	cue.visible = not riding and not flying
	if flying:
		_fly(delta)
	elif riding:
		_ride(delta)
	elif _cool <= 0.0 and up_by() < 1.2 and flat(player.global_position, _seat_at(th)) < 1.35:
		_from = player.global_position
		_on = 0.0
		_was_om = 0.0
		ride(_from, true)
		if player.has_method("play_once"):
			player.call("play_once", &"jump")
		sound(&"scoop_pop", _from)


func _ride(delta: float) -> void:
	if _on > 0.35 and hopped_off():
		_jump_off()
		return
	var fresh := _on < 0.35
	_on += delta
	if fresh and _on >= 0.35:
		# Up you go: his first push.
		om = 0.85
		_push()
	var lean := _lean()
	if not fresh and _amp() < MAX_A:
		# With the swing it goes higher. Against it nothing is lost.
		if lean * om > 0.0:
			om += lean * pump * delta
	# He pushes at the back of every swing.
	if cactus != null and th < -0.62 and om < 0.0 and not _pricked:
		om = 0.0
		_prickle()
	elif om > 0.0 and th > 0.0:
		_pricked = false
	if _was_om < 0.0 and om >= 0.0 and th < -0.1 and _amp() < MAX_A and cactus == null:
		om += kick
		_push()
	_was_om = om
	var k := clampf(_on / 0.3, 0.0, 1.0)
	ride(_from.lerp(_seat_at(th), k) + Vector3(0, sin(k * PI) * 0.6, 0), true)
	set_flip(-th * 0.75 * way_of(player).dot(dir))


## Which way you lean: the way it goes in the picture you see it in; and forward is forward, from beside it too.
func _lean() -> float:
	return clampf(ride_wish().dot(dir) + Input.get_axis("move_back", "move_forward"), -1.0, 1.0)


func _push() -> void:
	if _hidden_him:
		return
	magic(0.9, [moon])
	pony_act(&"nod")
	sound(&"cloud_soft", _seat_at(th))
	for k in 4:
		var s := glow_sprite(&"star", HornGlow.tip_of(pony), 0.34, HornGlow.color_of(pony).lightened(0.3))
		var tw := s.create_tween()
		tw.tween_property(s, "global_position", _seat_at(th) + Vector3(randf_range(-0.5, 0.5), 0.3 + 0.2 * k, 0), 0.25 + 0.05 * k)
		tw.tween_property(s, "scale", Vector3.ONE * 0.05, 0.2)
		tw.tween_callback(s.queue_free)


func _jump_off() -> void:
	var v := _leap()
	ride_end()
	flying = true
	_leaps += 1
	_air = 0.0
	_caught = 0
	_run = dir * v.x * (0.8 if card == 1 and turn_kind == &"float" else 1.0)
	_boost = 0.0
	_pricked = false
	_spin = v.y > 5.0
	(player as CharacterBody3D).velocity = _run + Vector3(0, v.y, 0)
	if player.has_method("play_once"):
		player.call("play_once", &"jump")
	sound(&"boom_launch" if _spin else &"scoop_pop", player.global_position)
	puff(player.global_position, 1.6, Color(1.0, 0.95, 0.7, 0.8), -0.4, 0.5)


func _fly(delta: float) -> void:
	_air += delta
	var body := player as CharacterBody3D
	var mid := player.global_position + Vector3(0, 1.0, 0)
	var v := body.velocity
	# Your own lean still tells a little; the sky is soft on the way down.
	if (player.global_position - c).dot(dir) > 8.0:
		# (Past the card you come down, not to the far end of the street.)
		_run *= exp(-3.5 * delta)
	v.x = _run.x
	v.z = _run.z
	if card == 1 and turn_kind == &"float":
		# Light as a feather.
		v.y += 5.2 * delta
	v.y = maxf(v.y, -3.6 if card == 1 and turn_kind == &"float" and up_by() > 2.0 else -5.5)
	for o in cells:
		if o.on:
			continue
		var to: Vector3 = (o.at as Vector3) - mid
		if to.length() < reach:
			_stamp(o)
	body.velocity = v
	if fmod(_air, 0.07) < delta:
		var g := glow_sprite(&"star", mid - Vector3(0, 0.5, 0), 0.3, GOLD)
		var tw := g.create_tween()
		tw.tween_property(g, "scale", Vector3.ONE * 0.05, 0.7)
		tw.tween_callback(g.queue_free)
	if _spin:
		set_flip(-TAU * smoothstep(0.1, 1.15, _air))
	if _air > 0.25 and landed() or _air > 5.0:
		_down()


func _down() -> void:
	flying = false
	_cool = 0.2
	set_flip(0.0)
	var l := _line()
	if not l.is_empty() and card == 1 and _lines() < 2 and _leaps - _dealt < 2 and not eased:
		# A line, and a new one to find.
		if not _one:
			_one = true
			_bingo(l)
			if not _hidden_him:
				say("BINGO! One more! DOUBLE!")
			else:
				load("res://ui/bark.gd").game_line(cactus, "(One more.)")
		elif _caught == 0:
			fail()
	elif not l.is_empty():
		if surge >= 0.0:
			# (Back on it and off it again before the light has come: it is on its way already. A second one left a second
			# cactus by the swing.)
			return
		_bingo(range(9).filter(func(i: int) -> bool: return cells[i].on) if card == 1 else l)
		if card == 0:
			say("BINGO! Again! Again!")
			surge = 0.0
		else:
			_end = 0.0
	elif _caught == 0:
		if not _hidden_him:
			say(["Bend your knees, champ!", "Almost! Hop back on!"].pick_random())
		fail()
	elif not _hidden_him and _afloat <= 0.0:
		say(["B-4! Ooh, close!", "N-31! One more!", "O-7! Keep going!"][_calls % 3])


func reset_round() -> void:
	pony_act(&"nod")


func make_easier() -> void:
	pump *= 1.35
	reach = 1.35


## BINGO; the light goes the other way, and there he sits.
func _finale(delta: float) -> void:
	var was := _end
	_end += delta
	if turn_kind == &"float":
		_float_him(_end < 0.8, delta * 2.0)
	if was < 0.7 and _end >= 0.7:
		var at := cactus.global_position if cactus != null else pony.global_position
		burst(at + Vector3(0, 1.4, 0), PINK, 18, 0.2)
		puff(at + Vector3(0, 1.0, 0), 3.4, Color(1.0, 0.7, 0.93, 0.95), 0.6, 0.8)
		scene_cue(&"party_pop", -3.0, 0.8)
		if cactus != null:
			cactus.queue_free()
			cactus = null
			pony.global_position = at + Vector3(0, 0.05, 0)
			_him(true)
			_flower()
		pony_act(&"sit")
		show_mood(&"dazed", 1.6)
	if was < 1.8 and _end >= 1.8:
		say("This Princess Bingo is GREAT!")
		show_mood(&"grin", 4.0)
		scene_cue(&"party_horn", -5.0)
		pony_act(&"hop")
	for k in 14:
		var at_t := 1.8 + 0.07 * k
		if was < at_t and _end >= at_t:
			# The balls, out of the cage, all of them.
			var from := cage.global_position + Vector3(0, 1.0, 0)
			var to := on_ground(cage.global_position + Vector3(sin(k * 2.4), 0, cos(k * 2.4)) * (1.0 + 0.14 * k))
			var b := model(&"confetti", from, 1.6)
			tint(b, Color.from_hsv(k / 14.0, 0.6, 1.0), 0.4)
			var tw := b.create_tween()
			tw.tween_property(b, "global_position", from.lerp(to, 0.5) + Vector3(0, 1.8, 0), 0.3).set_ease(Tween.EASE_OUT)
			tw.tween_property(b, "global_position", to, 0.4).set_ease(Tween.EASE_IN)
	if was < 3.4 and _end >= 3.4:
		say("Don't tell Velvet.")
		pony_face(player.global_position)
	if _end > 3.9:
		win()


var _bloom: Node


## It is still on his head. Nopony has told him.
func _flower() -> void:
	var vis := pony.get(&"visuals") as Node3D
	var body := vis.get_child(0) as Node3D if vis != null and vis.get_child_count() > 0 else null
	if body == null:
		return
	const Acc := preload("res://systems/accessories.gd")
	var h: Node3D = Acc.put_on(body, {"id": &"nl_bloom", "model": "res://assets/models/games/nl_bloom.glb", "bone": "Head",
		"at": Vector3(0.0, 1.7, -0.5), "rot": Vector3(0, 0, -8), "scale": 1.1, "mane_reach": 0.2, "on_mane": -0.06}, &"Bloom")
	if h != null:
		GameProps.dress(h)
		_bloom = h.get_parent()


func _exit_tree() -> void:
	super()
	if is_instance_valid(_bloom):
		_bloom.queue_free()
	if is_instance_valid(pony):
		var v := pony.get(&"visuals") as Node3D
		if v != null:
			v.visible = true
			if _afloat > 0.0:
				v.position.y = 0.0
				v.rotation.x = 0.0
		for m: StringName in [&"no_floor", &"meant_upside"]:
			if pony.has_meta(m):
				pony.remove_meta(m)


func count() -> String:
	if phase != &"play" or surge >= 0.0 or _end >= 0.0 or cells.size() < 9:
		return ""
	# (Of the best row on the card.)
	var most := 0
	for l: Array in LINES:
		most = maxi(most, l.filter(func(i: int) -> bool: return cells[i].on).size())
	return "%d/3" % most


func task() -> String:
	if surge >= 0.0 or _end >= 0.0:
		return "Hold on tight"
	if phase == &"play" and riding and _amp() < HIGH:
		return "Hold W: swing higher"
	if phase == &"play" and (riding or flying):
		return "SPACE in front: stamp 3 squares"
	return "Climb on the moon swing"




func bot(want_win: bool) -> Dictionary:
	if not _built or phase != &"play" or _end >= 0.0:
		return {"to": c if _built and not _show_live else Vector3.INF}
	var p := player.global_position
	if flying:
		return {"to": p + dir * 3.0, "speed": _run.length()}
	if not riding:
		return {"to": c if landed() else Vector3.INF}
	if not want_win:
		return {"to": Vector3.INF, "jump": _on > 0.6}
	if surge >= 0.0:
		return {"to": Vector3.INF, "eyes": pony.global_position, "watch": true}
	# (A little higher each time, till it is a line.)
	var need: float = [0.72, 0.92, 1.04, 0.82][_leaps % 4] if card == 0 else [1.06, 0.96, 1.1][_leaps % 3]
	# She only ever leans forward, as somepony who holds W would.
	return {"to": p + dir * 4.0, "jump": om > 0.0 and th > 0.5 and _amp() >= need}
