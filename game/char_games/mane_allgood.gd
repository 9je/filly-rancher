extends "res://char_games/char_game.gd"
## MANE ALLGOOD: Scootaloo's mom, who is always off somewhere studying something dangerous. It is here: a
## TIMBERWOLF (the show's; owner 2026-12-24: "i dont like bringing in things that arent clearly from the show"),
## a small young one, and a wolf of sticks and leaves in a bush is a bush. You do not see it run: only its
## prints, landing one by one, and then a bush that shivers and has eyes. Follow the prints to the right bush and
## up it comes; a wrong one gives you a faceful of leaves (soft fail). The third time it does what timberwolves
## do: every stick about flies into it, and it gets up BIG, under you. Hang on: it leans, you lean the other way.
## Thrown off, it runs and you track it again. Stay on and it lies down, wags, and flowers.
## SHOW: she follows its prints, finds it, and it is gone. No button: tracking, then leaning.
## THE RIDE STAYS ON GROUND THAT WAS LOOKED AT (owner: "tough to beat with environment"): straight in from its
## bush, then round the middle, on a ring as wide as there is room for; with no room it bucks on the spot.

const LookHere := preload("res://world/look_here.gd")
const PicturesScript := preload("res://systems/pictures.gd")
const Wolf := preload("res://world/timber_wolf.gd")

const FINDS := 2
## The right bush answers sooner than a wrong one: brushing past is not a guess.
const NEAR := 2.1
const NEAR_WRONG := 1.25
const SPEED := 5.0
const STEP := 0.62
## How big it is, and where its back is on a wolf of size 1.
const SMALL := 0.5
const BIG := 0.85
const BACK_AT := 1.8
const LIES := 0.8
## The ring it runs, at the widest; what must be free round every step of it; less than LEAST and it stays put.
const RING := 3.4
const WIDE := 1.2
const LEAST := 2.0
const GALLOP := 3.0
const RISES := 0.7

var c := Vector3.ZERO
var dir := Vector3(0, 0, 1)
var spots: Array[Vector3] = []
var bushes: Array[Node3D] = []
## Is there a free way as wide as it is from this bush to the middle?
var lanes: Array[bool] = []
var beast: Node3D
var ring := 0.0
## hid, up (seen, about to bolt), run, ride, calm
var st: StringName = &"hid"
var st_t := 0.0
var in_i := 0
var finds := 0
var life := 8.0
var hold_for := 5.5
var tip := 0.6
var lean := 0.0
var _lean_v := 0.0
var _path: PackedVector3Array = []
var _gone := 0.0
var _foot := 0
var _from := Vector3.ZERO
var _at := Vector3.ZERO
var _yaw := 0.0
var _way_round := 1.0
var _look_next := 0.0
var _ruled := {}
## How long you have been at each wrong bush.
var _by := {}
var _built := false
var _show := 0
var _show_up := 0.0
var _wag := 0.0
var _bot_wrong := -1
## Where to lean: a pool of light on the grass on that side, brighter the further over it is.
var _this_way: Decal
## A first bush looked in is nobody's mistake.
var _looked := false
static var _print_tex: ImageTexture


func begin() -> void:
	PicturesScript.ahead({"wolf print": _draw_print})
	timeout = 45.0
	show_seconds = 5.6
	replayable = true
	life = by_tier(9.0, 7.0, 5.5)
	hold_for = by_tier(4.5, 5.5, 6.5)
	tip = by_tier(0.55, 0.75, 0.95)


func arena_size() -> float:
	return 7.0


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, dist)


func her_place() -> Vector3:
	return on_ground(c) if _built else Vector3.INF


func _build() -> void:
	c = arena(arena_size())
	var to := player.global_position - c
	to.y = 0.0
	dir = to.normalized() if to.length() > 0.5 else Vector3(0, 0, 1)
	_find_ring()
	_find_spots()
	for i in spots.size():
		bushes.append(model(&"wild_bush", spots[i], 0.95 + 0.06 * (i % 3), Vector3.FORWARD.rotated(Vector3.UP, i * 1.7)))
	beast = Wolf.new()
	add_child(beast)
	beast.call("setup", player, ground, c, 5)
	# It does not listen for you and come: here it is told.
	beast.set_physics_process(false)
	beast.scale = Vector3.ONE * SMALL
	beast.visible = false
	if pony != null:
		pony.set(&"scene_hold", true)
		pony_face(player.global_position)


## How far out from the middle it is free all the way round.
func _find_ring() -> void:
	ring = RING
	for i in 16:
		var out := Vector3(cos(TAU * i / 16.0), 0, sin(TAU * i / 16.0))
		while ring >= LEAST and not (is_open(c + out * ring, WIDE) and is_open(c + out * ring * 0.5, 0.9)):
			ring -= 0.4
	if ring < LEAST:
		ring = 0.0


## Six bushes round the middle where there is room for one and a straight way to it; those with room for a wolf first.
func _find_spots() -> void:
	const TURNS: Array[float] = [200.0, 95.0, 150.0, 325.0, 265.0, 30.0]
	const FAR: Array[float] = [6.0, 5.6, 7.2, 6.2, 6.8, 7.0]
	for wide: float in [WIDE, 0.7]:
		for i in 6:
			if spots.size() >= 6:
				return
			for turn: float in [0.0, 18.0, -18.0]:
				var out := dir.rotated(Vector3.UP, deg_to_rad(TURNS[i] + turn))
				var got := false
				for k in 5:
					var q := c + out * (FAR[i] - k * 0.6)
					if _apart(q) and is_open(q, 1.0) and _lane(q, wide):
						spots.append(on_ground(q))
						lanes.append(wide == WIDE)
						got = true
						break
				if got:
					break
		if spots.size() >= 4:
			return
	# (A corner of the town: as near as there is.)
	while spots.size() < 3:
		spots.append(open_spot(c + dir.rotated(Vector3.UP, 2.1 * spots.size()) * 4.5, 0.9, 6.0, spots, 2.6))
		lanes.append(false)


func _lane(q: Vector3, wide: float) -> bool:
	if not open_line(c, q):
		return false
	var n := ceili(flat(c, q) / 1.2)
	for i in range(1, n):
		if not is_open(c.lerp(q, float(i) / n), wide):
			return false
	return true


func _apart(q: Vector3) -> bool:
	for s in spots:
		if flat(s, q) < 2.8:
			return false
	return true


func demo_focus() -> Vector3:
	return spots[0].lerp(c, 0.4) + Vector3(0, 0.7, 0) if not spots.is_empty() else super()


func show_from() -> Vector3:
	return LookHere.over(self, demo_focus(), 7.0, 3.6) if not spots.is_empty() else Vector3.INF


# --- the wolf -----------------------------------------------------------------------------

## A wolf's print, dark and pressed in: a pad and four toes.
static func _print() -> ImageTexture:
	if _print_tex == null:
		_print_tex = ImageTexture.create_from_image(PicturesScript.take("wolf print", _draw_print)[0])
	return _print_tex


static func _draw_print() -> Array:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var p := Vector2(x, y)
			var d := ((p - Vector2(32, 43)) * Vector2(0.9, 1.1)).length() / 14.0
			for toe: Vector2 in [Vector2(12, 28), Vector2(24, 13), Vector2(40, 13), Vector2(52, 28)]:
				d = minf(d, ((p - toe) * Vector2(1.25, 1.0)).length() / 8.5)
			img.set_pixel(x, y, Color(1, 1, 1, 1.0 - smoothstep(0.8, 1.05, d)))
	return [img]


func _stamp(at: Vector3, way: Vector3) -> void:
	_foot += 1
	var side := Vector3(-way.z, 0, way.x) * (0.24 if _foot % 2 == 0 else -0.24)
	var d := ground_paint(at + side, Color(0.16, 0.08, 0.02, 1.0), 0.62)
	d.texture_albedo = _print()
	d.rotation.y = atan2(-way.x, -way.z)
	d.add_to_group(&"wolf_prints")
	var tw := d.create_tween()
	tw.tween_interval(life * 0.6)
	tw.tween_property(d, "modulate:a", 0.0, life * 0.4)
	tw.tween_callback(d.queue_free)
	puff(at + side + Vector3(0, 0.08, 0), 0.45, Color(0.75, 0.85, 0.5, 0.55), 0.3, 0.5)
	sound(&"hoof_grass", at)


func _shiver(i: int, hard := 1.0) -> void:
	var b := bushes[i]
	var tw := b.create_tween()
	for k in 5:
		tw.tween_property(b, "rotation:z", (0.16 if k % 2 == 0 else -0.16) * hard * (1.0 - k * 0.18), 0.06)
	tw.tween_property(b, "rotation:z", 0.0, 0.06)
	sound(&"forage_pick", spots[i])


func _leaves(at: Vector3, n := 7) -> void:
	for i in n:
		var l := model(&"leaf", at + Vector3(randf_range(-0.5, 0.5), randf_range(0.6, 1.2), randf_range(-0.5, 0.5)), randf_range(0.9, 1.5))
		tint(l, [Color(0.37, 0.68, 0.24), Color(0.55, 0.81, 0.31)][i % 2])
		var a := TAU * i / n
		var tw := l.create_tween().set_parallel()
		tw.tween_property(l, "position", l.position + Vector3(cos(a) * 1.3, 0.7, sin(a) * 1.3), 0.35).set_ease(Tween.EASE_OUT)
		tw.tween_property(l, "rotation", Vector3(randf() * 5.0, randf() * 5.0, 0), 1.2)
		tw.chain().tween_property(l, "position:y", ground(at.x, at.z), 0.8)
		tw.chain().tween_callback(l.queue_free)


## Up out of the bush on its four legs, looking at `at`.
func _rise(at: Vector3) -> void:
	bushes[in_i].visible = false
	var d := (at - spots[in_i]) * Vector3(1, 0, 1)
	_yaw = atan2(d.x, d.z)
	_at = spots[in_i]
	beast.scale = Vector3.ONE * SMALL
	beast.visible = true
	_stand_up(0.0)
	_leaves(spots[in_i])
	sound(&"scoop_pop", spots[in_i])
	beast.call("_sound", "scenes/everfree/rise", 1.7, -6.0)


## Out it pops, and stands there and pants.
func _stand_up(s: float) -> void:
	var pop := sin(PI * clampf(s / 0.26, 0.0, 1.0)) * 0.35
	beast.call("posed", _at + Vector3(0, pop, 0), Vector3(0, _yaw, 0), 0.0, 1.0, 1.0 / 60.0)


## In the bush that has it: `open` of two eyes, looking your way.
func _peep(open: float) -> void:
	beast.visible = open > 0.05
	if not beast.visible:
		return
	beast.scale = Vector3.ONE * SMALL
	var d := (player.global_position - spots[in_i]) * Vector3(1, 0, 1)
	d = d.normalized() if d.length() > 0.1 else Vector3.BACK
	beast.call("peep", spots[in_i] + d * 0.82, atan2(d.x, d.z), open)


## Gone, but for its feet: a long way round to another bush.
## `near`: only as far as the next one (you have been thrown, and want to be back on: it went to the far end of the yard
## every time, and most of the game was the walk back to it).
func _bolt(near := false) -> void:
	var from := beast.global_position if beast.visible else on_ground(c)
	beast.visible = false
	bushes[in_i].visible = true
	_leaves(from, 9)
	puff(from + Vector3(0, 0.8, 0), 1.8, Color(0.7, 0.9, 0.5, 0.8))
	var pick := -1
	var far := -1.0
	for i in spots.size():
		if i == in_i:
			continue
		var q := flat(spots[i], player.global_position) + randf() * 4.0
		if near:
			q = 100.0 - absf(q - 5.0)
		if q > far:
			far = q
			pick = i
	_plan(from, pick)
	_ruled.clear()
	# (You stand by the bush it has just left: that is no guess. It counted as one, twice in every game.)
	_ruled[in_i] = true
	in_i = pick
	st = &"run"
	st_t = 0.0
	_gone = 0.0


## Its way to the next bush: in a curve if the ground is free under all of it, else by the middle.
func _plan(from: Vector3, to_i: int) -> void:
	var to := spots[to_i]
	var way := ((to - from) * Vector3(1, 0, 1)).normalized()
	var first := 1.0 if randf() < 0.5 else -1.0
	for bend: float in [2.6, -2.6, 1.2, -1.2, 0.0]:
		var side := Vector3(-way.z, 0, way.x) * bend * first
		var a := from.lerp(to, 0.33) + side
		var b := from.lerp(to, 0.68) - side
		_path = PackedVector3Array()
		var n := 40
		for i in n + 1:
			_path.append(from.bezier_interpolate(a, b, to, float(i) / n))
		if _free_path():
			return
	_path = PackedVector3Array([from, c, to])


func _free_path() -> bool:
	for i in range(1, _path.size() - 1):
		if OpenGround.room(_path[i].x, _path[i].z) < 0.5 or RnlLayout.active and Wade.wet_at(_path[i].x, _path[i].z):
			return false
	for i in range(0, _path.size() - 1, 8):
		if not clear_view(_path[i], _path[mini(i + 8, _path.size() - 1)]):
			return false
	return true


func _along(d: float) -> Array:
	var left := d
	for i in range(1, _path.size()):
		var l := flat(_path[i - 1], _path[i])
		if left <= l:
			return [_path[i - 1].lerp(_path[i], left / maxf(l, 0.01)), ((_path[i] - _path[i - 1]) * Vector3(1, 0, 1)).normalized()]
		left -= l
	return []


func _run(delta: float) -> bool:
	var was := int(_gone / STEP)
	_gone += SPEED * delta
	if int(_gone / STEP) > was:
		var q := _along(_gone)
		if q.is_empty():
			_shiver(in_i)
			return true
		_stamp(q[0], q[1])
		if is_instance_valid(_print_cue):
			_print_cue.visible = finds == 0
			_print_cue.global_position = on_ground(q[0])
	return false


# --- show ---------------------------------------------------------------------------------

func demo_reset() -> void:
	_show = 0
	_hide_all()


func _hide_all() -> void:
	beast.visible = false
	for b in bushes:
		b.visible = true
	in_i = 0
	pony_to(on_ground(c), 3.4)


func demo(delta: float, s: float) -> void:
	if _show == 0:
		_show = 1
		in_i = 0
		_plan(on_ground(c), 0)
		_gone = 0.0
		pony_face(spots[0])
	elif _show == 1:
		if _run(delta):
			_show = 2
		elif s > 0.5 and not pony.call("is_dashing"):
			var stop := spots[0].lerp(c, 0.36)
			if flat(pony.global_position, stop) > 0.6:
				pony_to(on_ground(stop), 2.8)
	elif _show == 2 and s > 2.7:
		_show = 3
		pony_face(spots[0])
		_rise(pony.global_position)
		pony_act(&"rear")
		say("Oh! A timberwolf pup!")
		_show_up = s
	elif _show == 3:
		# (It is off as your turn begins, not before: its prints lay there old, and which way they went was over.)
		_stand_up(s - _show_up)


# --- play ---------------------------------------------------------------------------------

## The newest print, lit: that way (the first time only; after that you know).
var _print_cue: Node3D


func start_play() -> void:
	finds = 0
	if _show < 4:
		_bolt()
	elif st != &"run":
		st = &"hid"
	var q := _along(_gone) if st == &"run" else []
	_print_cue = marker(q[0] if not q.is_empty() else c)
	_print_cue.visible = not q.is_empty()
	LookHere.at(self, _print_cue.global_position)


func step(delta: float, _dist: float) -> void:
	st_t += delta
	_wag += delta
	var at := player.global_position
	if st == &"hid" or st == &"run":
		make_way()
	match st:
		&"run":
			if _run(delta):
				st = &"hid"
				st_t = 0.0
		&"hid":
			# Every few seconds it cannot help itself: the bush shivers, and looks at you.
			var every := 2.6 if eased else 4.0
			if fmod(st_t, every) < delta and st_t > 1.0:
				_shiver(in_i, 0.5)
			var s := fmod(st_t, every)
			_peep(clampf(minf(s, 1.1 - s) / 0.12, 0.0, 1.0) * (0.1 if absf(s - 0.55) < 0.06 else 1.0) if st_t > every else 0.0)
			for i in spots.size():
				var near := flat(at, spots[i]) < (NEAR if i == in_i else NEAR_WRONG)
				if near and i == in_i:
					_found()
					return
				if i == in_i:
					continue
				# (Galloping by one is not a guess: stopping at it is, or shoving right into it.)
				_by[i] = float(_by.get(i, 0.0)) + delta if near else 0.0
				if near and not _ruled.has(i) and (float(_by[i]) > 0.4 or player_speed() < 1.5 and float(_by[i]) > 0.15):
					_ruled[i] = true
					_shiver(i)
					_leaves(spots[i], 5)
					if finds == 0 and not _looked:
						_looked = true
						continue
					fail()
					return
		&"up":
			_stand_up(st_t)
			if st_t > 0.9:
				_bolt()
		&"ride":
			_rodeo(delta)
		&"calm":
			_calm(delta)
	if pony != null and not pony.call("is_dashing") and fmod(_wag, 0.5) < delta:
		pony_face(at)


func _found() -> void:
	_rise(player.global_position)
	st_t = 0.0
	if finds < FINDS:
		finds += 1
		st = &"up"
		say(["There he is!", "After him!"][finds % 2])
		return
	st = &"ride"
	_from = player.global_position
	lean = 0.0
	_lean_v = 0.0
	_look_next = 0.0
	_way_round = 1.0 if randf() < 0.5 else -1.0
	say("Not so little! Hold on!")
	sound(&"boom_launch", spots[in_i])
	beast.call("_sound", "scenes/everfree/howl", 1.0, -3.0)
	_leaves(spots[in_i], 12)
	pony_to(on_ground(c), 4.0)


## Every stick comes together under you, bigger, and it gallops in to the middle and round it, and tips you one way,
## then the other. Lean against it.
func _rodeo(delta: float) -> void:
	bushes[in_i].visible = flat(_at, spots[in_i]) > 2.4
	var k := smoothstep(0.0, 1.0, st_t / RISES)
	var bucks := absf(sin(st_t * 7.0)) * k
	var out := (_at - c) * Vector3(1, 0, 1)
	var want := Vector3(sin(_yaw), 0, cos(_yaw))
	var speed := GALLOP * k
	_look_next -= delta
	if ring <= 0.0 or not lanes[in_i]:
		# No room: round and round where it is.
		want = want.rotated(Vector3.UP, _way_round)
		speed = 0.0
	elif out.length() > ring + 0.05:
		want = -out.normalized()
		_at -= out.normalized() * minf(speed * delta, out.length() - ring)
	else:
		# (Something has come to stand there since: about turn.)
		if _look_next <= 0.0:
			_look_next = 0.12
			if not is_open(c + out.normalized().rotated(Vector3.UP, _way_round * 1.9 / ring) * ring, 0.8):
				_way_round = -_way_round
				_look_next = 0.8
		var by := out.normalized().rotated(Vector3.UP, _way_round * speed * delta / ring)
		want = by.rotated(Vector3.UP, _way_round * PI * 0.5)
		_at = c + by * ring
	_at.y = ground(_at.x, _at.z)
	_yaw = lerp_angle(_yaw, atan2(want.x, want.z), 1.0 - exp(-(5.0 if speed > 0.0 else 2.0) * delta))
	var way := Vector3(sin(_yaw), 0, cos(_yaw))
	# The tip: it falls the way it is going, a shove changes that, and you push it back.
	var side := Vector3(way.z, 0, -way.x)
	if st_t >= RISES:
		var s := st_t - RISES + 0.35
		var shove := sin(s * 1.7) + 0.6 * sin(s * 2.9 + 1.0)
		# (YOU LEAN THE OTHER WAY, as it says up there: till 2026-12-25 the sign was wrong, and leaning away from the
		# fall threw you off quicker. Only somebody who leaned into it stayed on.)
		# (Gently first: nobody has shown you this bit. 2026-12-25: whoever had never sat on one was off it in a second.)
		var hard := tip * lerpf(0.45, 1.0, smoothstep(0.0, 2.4, st_t - RISES))
		_lean_v += (shove * 1.5 + lean * 2.2) * hard * delta + ride_wish().dot(side) * 4.2 * delta
		_lean_v *= exp(-2.0 * delta)
		lean += _lean_v * delta
	beast.scale = Vector3.ONE * lerpf(SMALL, BIG, k)
	beast.call("posed", _at + Vector3(0, bucks * 0.22, 0), Vector3(0.12 * sin(st_t * 7.0) * k, _yaw, -lean * 0.7), maxf(speed, 2.0 * k),
		lerpf(0.35, 1.0, k), delta)
	var seat := _at + Vector3(0, BACK_AT * beast.scale.y + bucks * 0.3, 0) + side * lean * 0.55 - way * 0.2
	ride(_from.lerp(seat, k) + Vector3(0, sin(k * PI) * 0.8, 0), true)
	ride_facing(_yaw + PI, lean * 0.7, &"sit" if k > 0.6 else &"")
	_look_down(delta)
	_show_way(side)
	if absf(lean) > 1.0:
		_throw(side * signf(lean))
	elif st_t > hold_for + RISES:
		st = &"calm"
		st_t = 0.0
		say("He likes you!")


func _show_way(side: Vector3) -> void:
	if _this_way == null:
		_this_way = ground_cue(_at, Color(1.0, 0.85, 0.3), 1.0, 2.2)
	var over := lean + _lean_v * 0.35
	var k := smoothstep(0.12, 0.6, absf(over))
	_this_way.visible = k > 0.05
	_this_way.global_position = on_ground(_at - side * signf(over) * 2.3)
	_this_way.scale = Vector3(lerpf(0.5, 1.25, k), 1.0, lerpf(0.5, 1.25, k))


## The lens behind you and a little higher, looking where it goes: left is left all the way round (you leaned by
## a view that stood still while the wolf turned under it). Your own turn of it still counts.
func _look_down(delta: float) -> void:
	var r := _find_rig()
	if r != null and r.has_method("get_look_pitch_degrees") and r.has_method("add_look_delta"):
		var way := angle_difference((r as Node3D).global_rotation.y, _yaw + PI) * (1.0 - exp(-2.4 * delta))
		var off := -28.0 - float(r.call("get_look_pitch_degrees"))
		var by := -deg_to_rad(off) * (1.0 - exp(-4.0 * delta))
		r.call("add_look_delta", -way, -by if bool(r.get(&"invert_look")) else by)


func _throw(way: Vector3) -> void:
	# (It is that much more tired next time.)
	hold_for = maxf(hold_for - (st_t - RISES) * 0.4, 2.5)
	_off(way)
	if player.has_method("play_once"):
		player.call("play_once", &"jump")
	sound(&"delivery_thud", beast.global_position)
	fail()


## Down off its back, `way` if you would land on free ground there, else toward the middle, else where you are.
func _off(way: Vector3) -> void:
	ride_end()
	if _this_way != null:
		_this_way.visible = false
	var pb := player as CharacterBody3D
	if pb == null:
		return
	var speed := 0.0
	for w: Vector3 in [way, ((c - _at) * Vector3(1, 0, 1)).normalized(), -way]:
		if w.length() > 0.5 and is_open(_at + w * 3.6, 0.6) and open_line(_at, _at + w * 3.6):
			way = w
			speed = 4.5
			break
	pb.velocity = way * speed + Vector3(0, 4.0 if speed > 0.0 else 0.0, 0)


## Taken off it by something else (a scene, a menu, your bed): it is back in its bush, and nothing is lost.
func ride_lost() -> void:
	super()
	if _this_way != null:
		_this_way.visible = false
	if not _built or done:
		return
	st = &"hid"
	st_t = 0.0
	beast.visible = false
	bushes[in_i].visible = true


## Not while it is lying down for you either: that would be to begin again.
func can_ask() -> bool:
	return st != &"calm" and super()


## It lies down, and it flowers.
func _calm(delta: float) -> void:
	var was := st_t - delta
	var k := smoothstep(0.0, 1.0, st_t / 0.6)
	_at.y = ground(_at.x, _at.z)
	beast.global_position = _at
	beast.rotation = Vector3(0, _yaw, 0)
	beast.call("lies_down", k, delta)
	if st_t < 1.3:
		ride(_at + Vector3(0, (BACK_AT - LIES * k) * BIG, 0) - Vector3(sin(_yaw), 0, cos(_yaw)) * 0.2, true)
		ride_facing(_yaw + PI, 0.0, &"sit")
		_look_down(delta)
	elif was < 1.3:
		# Down you get, backward, so that you see it.
		var r := _find_rig() as Node3D
		var back := r.global_basis.z if r != null else Vector3(sin(_yaw), 0, cos(_yaw))
		_off((back * Vector3(1, 0, 1)).normalized())
		if player.has_method("play_once"):
			player.call("play_once", &"jump")
	else:
		var d := player.global_position - _at
		_yaw = lerp_angle(_yaw, atan2(d.x, d.z), 1.0 - exp(-6.0 * delta))
	for i in 9:
		var at := 0.5 + i * 0.09
		if was < at and st_t >= at:
			var f := part(&"daisy" if i % 2 else &"flower", beast, Vector3(0.2 * sin(i * 2.4), 1.0, -0.95 + 0.23 * i), 0.05)
			f.create_tween().tween_property(f, "scale", Vector3.ONE * 1.3, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			sound(&"sparkle", beast.global_position)
	if st_t > 2.4:
		win()


## A wrong bush, or thrown: it is off again, and you track it from there.
func reset_round() -> void:
	if st == &"ride":
		_bolt(true)


func make_easier() -> void:
	life *= 1.8
	tip *= 0.6
	hold_for *= 0.75


func hint_point() -> Vector3:
	return spots[in_i] if st == &"hid" else Vector3.INF


# --- bot ----------------------------------------------------------------------------------

func count() -> String:
	return "%d/%d" % [finds, FINDS + 1] if not st in [&"up", &"ride", &"calm"] else ""


func task() -> String:
	if st in [&"up", &"ride", &"calm"]:
		return "Lean away from the tilt"
	return "Follow prints, find pup 3 times"


func bot(want_win: bool) -> Dictionary:
	if not _built or phase != &"play":
		return {}
	if st == &"ride":
		var side := Vector3(cos(_yaw), 0, -sin(_yaw))
		var push := -signf(lean + _lean_v * 0.5) * (1.0 if want_win else -1.0)
		return {"to": player.global_position + side * push * 4.0, "look": player.global_position + Vector3(sin(_yaw), 0.0, cos(_yaw)) * 6.0}
	if st == &"run" and want_win:
		# (After its prints, as they land.)
		var q := _along(_gone)
		return {"to": q[0], "watch": true} if not q.is_empty() else {"to": spots[in_i]}
	if st != &"hid":
		return {}
	if want_win:
		return {"to": spots[in_i]}
	if _bot_wrong < 0 or _bot_wrong == in_i or _ruled.has(_bot_wrong):
		for i in spots.size():
			if i != in_i and not _ruled.has(i):
				_bot_wrong = i
				break
	return {"to": spots[_bot_wrong]}


## The prints as they land, past your own shoulder (they were smudges under your own saddlebag: 2026-12-31).
func play_shot() -> Array:
	return LookHere.opening(self, _print_cue.global_position, 3.0) if is_instance_valid(_print_cue) and finds == 0 and st in [&"run", &"hid"] else []
