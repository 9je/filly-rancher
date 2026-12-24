extends "res://char_games/char_game.gd"
## MANE ALLGOOD: Scootaloo's mom, who is always off somewhere studying something strange. It is
## here. The bushbeast lives in bushes and cannot be seen when it runs: only its footprints, landing
## one by one, and then a bush that shivers. Follow the prints to the right bush and up it comes;
## a wrong one gives you a faceful of leaves (soft fail). The third time it comes up under you:
## hang on. It leans, you lean the other way. Thrown off, it runs and you track it again. Stay on
## and it sits down and flowers.
## SHOW: she follows its prints, finds it, and it is gone. No button: tracking, then leaning.

const FINDS := 2
## The right bush answers sooner than a wrong one: brushing past is not a guess.
const NEAR := 2.1
const NEAR_WRONG := 1.25
const SPEED := 5.0
const STEP := 0.62
const BACK_Y := 1.5

var c := Vector3.ZERO
var dir := Vector3(0, 0, 1)
var spots: Array[Vector3] = []
var bushes: Array[Node3D] = []
var beast: Node3D
var body: Node3D
var legs: Array[Node3D] = []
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
var _yaw := 0.0
var _ruled := {}
## How long you have been at each wrong bush.
var _by := {}
var _built := false
var _show := 0
var _wag := 0.0
var _bot_wrong := -1
static var _print_tex: ImageTexture


func begin() -> void:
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


func _build() -> void:
	c = arena(arena_size())
	var to := player.global_position - c
	to.y = 0.0
	dir = to.normalized() if to.length() > 0.5 else Vector3(0, 0, 1)
	for i in 6:
		var a := deg_to_rad([200.0, 95.0, 150.0, 325.0, 265.0, 30.0][i])
		var r: float = [6.0, 5.6, 7.2, 6.2, 6.8, 7.0][i]
		var at := c + dir.rotated(Vector3.UP, a) * r
		var ok := false
		for k in 8:
			var q := at.lerp(c, k * 0.06)
			if is_open(q, 0.9) and _apart(q) and open_line(c, q):
				at = q
				ok = true
				break
		if not ok and spots.size() >= 4:
			continue
		if not ok:
			at = open_spot(at, 0.9, 5.0, spots, 2.6)
		spots.append(on_ground(at))
		var b := model(&"wild_bush", on_ground(at), 0.95 + 0.06 * (i % 3), Vector3.FORWARD.rotated(Vector3.UP, i * 1.7))
		bushes.append(b)
	beast = Node3D.new()
	add_child(beast)
	body = Node3D.new()
	beast.add_child(body)
	part(&"wild_bush", body, Vector3(0, 0.42, 0), 0.92)
	part(&"beast_face", body, Vector3(0, 0.98, 0.78), 1.0)
	for q: Vector3 in [Vector3(-0.42, 0.6, 0.45), Vector3(0.42, 0.6, 0.45), Vector3(-0.42, 0.6, -0.45), Vector3(0.42, 0.6, -0.45)]:
		legs.append(part(&"beast_leg", beast, q))
	beast.visible = false
	if pony != null:
		pony.set(&"scene_hold", true)
		pony.global_position = on_ground(c)
		pony_face(player.global_position)


func _apart(q: Vector3) -> bool:
	for s in spots:
		if flat(s, q) < 2.8:
			return false
	return true


func demo_focus() -> Vector3:
	return spots[0].lerp(c, 0.4) + Vector3(0, 0.7, 0) if not spots.is_empty() else super()


# --- the beast ----------------------------------------------------------------------------

## A three-toed print, dark and pressed in.
static func _print() -> ImageTexture:
	if _print_tex == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var p := Vector2(x, y)
				var d := (p - Vector2(32, 40)).length() / 15.0
				for toe: Vector2 in [Vector2(15, 20), Vector2(32, 13), Vector2(49, 20)]:
					d = minf(d, (p - toe).length() / 8.5)
				img.set_pixel(x, y, Color(1, 1, 1, 1.0 - smoothstep(0.8, 1.05, d)))
		_print_tex = ImageTexture.create_from_image(img)
	return _print_tex


func _stamp(at: Vector3, way: Vector3) -> void:
	_foot += 1
	var side := Vector3(-way.z, 0, way.x) * (0.24 if _foot % 2 == 0 else -0.24)
	var d := ground_paint(at + side, Color(0.2, 0.12, 0.05, 0.95), 0.34)
	d.texture_albedo = _print()
	d.rotation.y = atan2(-way.x, -way.z)
	d.add_to_group(&"beast_prints")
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
	beast.visible = true
	bushes[in_i].visible = false
	beast.global_position = spots[in_i]
	var d := (at - spots[in_i]) * Vector3(1, 0, 1)
	_yaw = atan2(d.x, d.z)
	beast.rotation = Vector3(0, _yaw, 0)
	body.position.y = -0.42
	var tw := body.create_tween()
	tw.tween_property(body, "position:y", 0.12, 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "position:y", 0.0, 0.1)
	_leaves(spots[in_i])
	sound(&"scoop_pop", spots[in_i])


## Gone, but for its feet: a long way round to another bush.
func _bolt() -> void:
	var from := beast.global_position
	beast.visible = false
	bushes[in_i].visible = true
	_leaves(from, 9)
	puff(from + Vector3(0, 0.8, 0), 1.8, Color(0.7, 0.9, 0.5, 0.8))
	var pick := -1
	var far := 0.0
	for i in spots.size():
		if i == in_i:
			continue
		var q := flat(spots[i], player.global_position) + randf() * 4.0
		if q > far:
			far = q
			pick = i
	_plan(from, pick)
	in_i = pick
	_ruled.clear()
	st = &"run"
	st_t = 0.0
	_gone = 0.0


func _plan(from: Vector3, to_i: int) -> void:
	var to := spots[to_i]
	var way := ((to - from) * Vector3(1, 0, 1)).normalized()
	var side := Vector3(-way.z, 0, way.x) * (2.6 if randf() < 0.5 else -2.6)
	var a := from.lerp(to, 0.33) + side
	var b := from.lerp(to, 0.68) - side
	_path = PackedVector3Array()
	var n := 40
	for i in n + 1:
		var q := from.bezier_interpolate(a, b, to, float(i) / n)
		_path.append(q)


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
		say("Oh, you beauty!")
	elif _show == 3 and s > 4.2:
		_show = 4
		_bolt()
	elif _show == 4:
		if _run(delta):
			_show = 5


# --- play ---------------------------------------------------------------------------------

func start_play() -> void:
	finds = 0
	if _show < 4:
		_bolt()
	elif st != &"run":
		st = &"hid"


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
			# Every few seconds it cannot help itself: the bush shivers.
			if fmod(st_t, 2.6 if eased else 5.0) < delta and st_t > 1.0:
				_shiver(in_i, 0.5)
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
					fail()
					return
		&"up":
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
	say("Hold on, dear!")
	sound(&"boom_launch", spots[in_i])


## It gallops round the clearing and tips you one way, then the other. Lean against it.
func _rodeo(delta: float) -> void:
	bushes[in_i].visible = true
	var k := clampf(st_t / 0.35, 0.0, 1.0)
	var bucks := absf(sin(st_t * 7.0))
	# Round the middle, at a wandering distance.
	var here := beast.global_position
	var out := (here - c) * Vector3(1, 0, 1)
	var want := out.normalized().rotated(Vector3.UP, PI * 0.5)
	want = (want - out.normalized() * (out.length() - 3.4) * 0.6).normalized()
	# Something solid ahead: whichever side of it is open, and sooner.
	var ahead := Vector3(sin(_yaw), 0, cos(_yaw)) * 2.2
	var quick := 3.0
	if not is_open(here + ahead, 0.7):
		quick = 7.0
		for a: float in [0.6, -0.6, 1.2, -1.2, 1.9, -1.9]:
			if is_open(here + ahead.rotated(Vector3.UP, a), 0.7):
				want = ahead.rotated(Vector3.UP, a).normalized()
				break
	_yaw = lerp_angle(_yaw, atan2(want.x, want.z), 1.0 - exp(-quick * delta))
	var way := Vector3(sin(_yaw), 0, cos(_yaw))
	var next := here + way * 3.4 * k * delta
	beast.global_position = Vector3(next.x, ground(next.x, next.z) + bucks * 0.35 * k, next.z)
	_gait(st_t * 14.0)
	# The tip: it falls the way it is going, a shove changes that, and you push it back.
	var side := Vector3(way.z, 0, -way.x)
	if k >= 1.0:
		var shove := sin(st_t * 1.7) + 0.6 * sin(st_t * 2.9 + 1.0)
		_lean_v += (shove * 1.5 + lean * 2.2) * tip * delta - ride_wish().dot(side) * 4.2 * delta
		_lean_v *= exp(-1.6 * delta)
		lean += _lean_v * delta
	beast.rotation = Vector3(0.16 * sin(st_t * 7.0) * k, _yaw, -lean * 0.7)
	var seat := beast.global_position + Vector3(0, BACK_Y, 0) + side * lean * 0.55
	ride(_from.lerp(seat, k) + Vector3(0, sin(k * PI) * 0.8, 0), true)
	_look_down(delta)
	if absf(lean) > 1.0:
		_throw(side * signf(lean))
	elif st_t > hold_for:
		st = &"calm"
		st_t = 0.0
		say("He likes you!")


## The lens a little higher, looking down past you at what you are sitting on. Your own turn of it
## still counts.
func _look_down(delta: float) -> void:
	var r := _find_rig()
	if r != null and r.has_method("get_look_pitch_degrees") and r.has_method("add_look_delta"):
		var off := -33.0 - float(r.call("get_look_pitch_degrees"))
		var by := -deg_to_rad(off) * (1.0 - exp(-4.0 * delta))
		r.call("add_look_delta", 0.0, -by if bool(r.get(&"invert_look")) else by)


func _throw(way: Vector3) -> void:
	ride_end()
	var pb := player as CharacterBody3D
	if pb != null:
		pb.velocity = way * 4.5 + Vector3(0, 4.0, 0)
	if player.has_method("play_once"):
		player.call("play_once", &"jump")
	sound(&"delivery_thud", beast.global_position)
	fail()


func _gait(p: float) -> void:
	for i in legs.size():
		legs[i].rotation.x = 0.7 * sin(p + (0.0 if i in [0, 3] else PI))


## It sits, and it flowers.
func _calm(delta: float) -> void:
	var was := st_t - delta
	var k := clampf(st_t / 0.6, 0.0, 1.0)
	beast.rotation = Vector3(0, _yaw, 0)
	var g := ground(beast.global_position.x, beast.global_position.z)
	beast.global_position.y = lerpf(beast.global_position.y, g - 0.42, k)
	_gait(0.0)
	if st_t < 1.3:
		ride(beast.global_position + Vector3(0, BACK_Y, 0), true)
		_look_down(delta)
	elif was < 1.3:
		# Down you get, backward, so that you see it.
		ride_end()
		var r := _find_rig() as Node3D
		var back := r.global_basis.z if r != null else Vector3(sin(_yaw), 0, cos(_yaw))
		var pb := player as CharacterBody3D
		if pb != null:
			pb.velocity = (back * Vector3(1, 0, 1)).normalized() * 4.5 + Vector3(0, 4.0, 0)
		if player.has_method("play_once"):
			player.call("play_once", &"jump")
	else:
		var d := player.global_position - beast.global_position
		_yaw = lerp_angle(_yaw, atan2(d.x, d.z), 1.0 - exp(-6.0 * delta))
	for i in 9:
		var at := 0.5 + i * 0.09
		if was < at and st_t >= at:
			var a := TAU * i / 9.0
			var f := part(&"daisy" if i % 2 else &"flower", body, Vector3(cos(a) * 0.62, 1.15 + 0.22 * (i % 3), sin(a) * 0.55), 0.05)
			f.create_tween().tween_property(f, "scale", Vector3.ONE * 1.1, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			sound(&"sparkle", beast.global_position)
	if st_t > 2.9:
		win()


## A wrong bush, or thrown: it is off again, and you track it from there.
func reset_round() -> void:
	if st == &"ride":
		_bolt()


func make_easier() -> void:
	life *= 1.8
	tip *= 0.6
	hold_for *= 0.75


func hint_point() -> Vector3:
	return spots[in_i] if st == &"hid" else Vector3.INF


# --- bot ----------------------------------------------------------------------------------

func bot(want_win: bool) -> Dictionary:
	if not _built or phase != &"play":
		return {}
	if st == &"ride":
		var side := Vector3(cos(_yaw), 0, -sin(_yaw))
		var push := signf(lean + _lean_v * 0.5) * (1.0 if want_win else -1.0)
		return {"to": player.global_position + side * push * 4.0}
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
