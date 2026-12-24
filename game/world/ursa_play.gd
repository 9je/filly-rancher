extends Node3D
## WHAT YOU DO ABOUT AN URSA (docs/SHOW_MOMENTS.md 1; the night round it is ursa_night.gd). Three parts of one film,
## each a shot with no end of its own (cinematic.gd `until`), your body moved from here:
##   RUN   she is after you down the main street, the camera ahead of you and looking back. You gallop by yourself:
##         left and right are the picture's, jump hops. Her paw comes down where the light on the ground is.
##         Caught, you are batted into a hay pile, and on it goes.
##   LURE  the meadow by the water tower: four barrels of milk to roll to the lift, and a valve to buck, while
##         she is over you.
##   ROCK  she sits with the tank in her arms. Push her as the ring closes; each good push is a phrase of the
##         lullaby, and her lids come down by an eighth.
## Nothing in it can be lost, and nothing left behind: all of it stands under _set, which goes with the film.

signal batted
signal rocked(good: bool)

const OpenGround := preload("res://world/open_ground.gd")
const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const Bear := preload("res://world/ursa_bear.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")

enum { NONE, RUN, UNDER, LURE, ROCK }

## The street from its east end to the meadow.
const WAY: Array[Vector2] = [Vector2(33, -26.2), Vector2(28.4, -28.3), Vector2(22.8, -31.4), Vector2(17, -33.8), Vector2(11.5, -33.4), Vector2(5.5, -32.2),
	Vector2(-0.5, -31.4), Vector2(-6.6, -30.8), Vector2(-12.5, -28.9), Vector2(-18, -26), Vector2(-24, -23.7), Vector2(-29.5, -21.7), Vector2(-35, -20.3),
	Vector2(-40.5, -20), Vector2(-45.5, -18.3), Vector2(-51, -17.9), Vector2(-56, -19.8), Vector2(-59.5, -23.5)]
## Metres along it: where you set off, where you turn round, where you are out of town.
const START := 50.0
const TURN := 13.0
const OUT := 71.0
const SPEED := 5.0
const STEER := 4.8
const GAP := 8.6
## How long her paw is over you; how near its middle is too near.
const WARN := 1.2
const PAW := 1.6
const HOP := 4.9
const FALL := 13.0
## What is in your way, by metres run: her paw, twice, a table to hop.
const LEGS: Array = [
	[[5.0, &"paw"], [13.5, &"rail"], [19.0, &"paw"], [27.0, &"paw"]],
	[[6.0, &"paw"], [14.0, &"rail"], [19.5, &"two"], [30.0, &"rail"], [35.5, &"paw"], [43.5, &"rail"], [49.0, &"two"]]]
## Carts along it (metres along, what): kicked over the roofs as she comes by.
const JUNK: Array = [[41.0, &"apple_cart"], [30.5, &"barrel"], [23.0, &"crate"], [20.0, &"apple_cart"], [34.0, &"crate"], [43.5, &"barrel"],
	[50.0, &"apple_cart"], [56.0, &"barrel"], [61.0, &"crate"], [66.0, &"apple_cart"]]

const TOWER := Vector2(-72.5, -26.0)
const LIFT := Vector2(-72.5, -22.8)
const VALVE := Vector2(-71.7, -22.9)
const BARRELS: Array[Vector2] = [Vector2(-66.6, -21.3), Vector2(-66.0, -17.6), Vector2(-69.4, -16.4), Vector2(-77.0, -18.6)]
const FIELD := Rect2(-79.0, -23.6, 20.0, 9.6)
const TREES: Array[Vector2] = [Vector2(-62.7, -18.0), Vector2(-79.7, -16.5)]
const EYE := Vector3(-74.5, 7.0, -9.5)
const LOOK := Vector3(-68.5, 6.3, -22.0)

## Where she sits with it, and you.
const SEAT := Vector2(-64.5, -23.0)
const SIDE := Vector2(-68.9, -20.9)
## One phrase of it (tools/synth/ursa_sfx.py): six beats of .52.
const PHRASE := 3.12
const NEEDED := 8
const TRIES := 14
const WINDOW := 0.42

var ranch: Node3D
var player: CharacterBody3D
var ground := Callable()
var bear: Bear
var tower: Node3D
var mode := NONE
var over := false
## For the probe and the tests.
var hits := 0
var trips := 0
var dodged := 0
var loaded := 0
var good := 0
var tried := 0

var rig: Node3D
var aim: Node3D

var _set: Node3D
var _curve: Curve3D
var _wide: Array[Vector2] = []
var _t := 0.0
var _leg := 0
var _dir := -1.0
var _s := 0.0
var _cs := 0.0
var _off := 0.0
var _v := 0.0
var _y := 0.0
var _vy := 0.0
var _slow := 0.0
var _mercy := 0.0
var _down := -1.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _next := 0
var _gap := GAP
var _bs := 0.0
var _paws: Array[Dictionary] = []
var _rails: Array[Dictionary] = []
var _junk: Array[Dictionary] = []
var _hay: Node3D
var _was := Transform3D.IDENTITY
var _held := false
var _music: AudioStreamPlayer
var _p := Vector2.ZERO
var _face := Vector2(-1, 0)
var _milk: Array[Dictionary] = []
var _full := 0.0
var _star: Node3D
var _spot: Decal
var _again := 0.0
var _wait := 0.0
var _ring: Decal
var _beat := 0.0
var _pushed := false
var _shove := 0.0
var _early := 0.0


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "UrsaPlay"
	ranch = ranch_
	player = player_
	ground = ground_
	set_process(false)


func g(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, (float(ground.call(x, z)) if ground.is_valid() else 0.0) + up, z)


# --- the street ------------------------------------------------------------------------------------------

func way() -> Curve3D:
	if _curve == null:
		_curve = Curve3D.new()
		_curve.bake_interval = 0.4
		for i in WAY.size():
			var a := WAY[maxi(i - 1, 0)]
			var b := WAY[mini(i + 1, WAY.size() - 1)]
			var t := Vector3(b.x - a.x, 0, b.y - a.y) / 6.0
			_curve.add_point(Vector3(WAY[i].x, 0, WAY[i].y), -t, t)
	return _curve


## [place on the ground, the way west] so far along; `off` to the north of it.
func along(s: float, off := 0.0) -> Array:
	var c := way()
	var most := c.get_baked_length()
	s = clampf(s, 0.0, most - 0.7)
	var a := c.sample_baked(s, true)
	var f := (c.sample_baked(s + 0.6, true) - a).normalized()
	var p := a + Vector3(-f.z, 0, f.x) * off
	return [g(p.x, p.z), f]


## How far you may go to the south (x, less than 0) and the north (y) of the middle, metre by metre: room for you, by
## the map of what is drawn.
func widths() -> Array[Vector2]:
	if _wide.is_empty():
		for i in int(way().get_baked_length()):
			var w := Vector2(-2.8, 2.8)
			for side: float in [-1.0, 1.0]:
				var k := 0.0
				while k < 2.8:
					var p: Vector3 = along(i, side * (k + 0.25))[0]
					if OpenGround.room(p.x, p.z) < 0.6:
						break
					k += 0.25
				if side < 0.0:
					w.x = -maxf(k, 0.4)
				else:
					w.y = maxf(k, 0.4)
			_wide.append(w)
	return _wide


func wide_at(s: float) -> Vector2:
	var w := widths()
	var out := Vector2(-2.8, 2.8)
	for d: float in [-1.0, 0.0, 1.0, 2.0]:
		var v := w[clampi(int(s + d * _dir), 0, w.size() - 1)]
		out = Vector2(maxf(out.x, v.x), minf(out.y, v.y))
	return out


## Everything it needs, made ahead: call till it is true, a thing a frame.
func ready_up() -> bool:
	if _set == null:
		_set = Node3D.new()
		_set.name = "UrsaSet"
		add_child(_set)
		rig = Node3D.new()
		aim = Node3D.new()
		_set.add_child(rig)
		_set.add_child(aim)
		_rails.clear()
		_junk.clear()
		_milk.clear()
		widths()
		return false
	if bear == null or not is_instance_valid(bear):
		bear = Bear.make()
		bear.ground = ground
		_set.add_child(bear)
		bear.light_up()
		bear.visible = false
		bear.landed.connect(_landed)
		return false
	if _hay == null or not is_instance_valid(_hay):
		_hay = _put(&"ursa_hay", Vector3.ZERO)
		_hay.visible = false
		return false
	if _junk.size() < JUNK.size():
		var j: Array = JUNK[_junk.size()]
		var w := widths()[int(j[0])]
		var side := w.y - 0.2 if w.y > -w.x else w.x + 0.2
		var at := along(j[0], side)
		var n := _put(j[1], at[0], 0.4 + 1.7 * _junk.size())
		n.visible = absf(side) > 2.1
		_junk.append({"n": n, "s": float(j[0]), "side": signf(side), "gone": not n.visible, "xf": n.transform})
		return false
	var rails: Array = []
	for l in LEGS.size():
		for a: Array in LEGS[l]:
			if a[1] == &"rail":
				rails.append([l, START - float(a[0]) if l == 0 else TURN + float(a[0])])
	if _rails.size() < rails.size():
		var r: Array = rails[_rails.size()]
		var at := along(r[1])
		var f: Vector3 = at[1]
		var n := _put(&"ursa_rail", at[0], atan2(f.x, f.z))
		_rails.append({"n": n, "leg": r[0], "s": float(r[1]), "done": false})
		return false
	if _milk.size() < BARRELS.size():
		var at := BARRELS[_milk.size()]
		var n := _put(&"ursa_barrel", g(at.x, at.y, 0.64), PI * 0.5)
		_milk.append({"n": n, "p": at, "v": Vector2.ZERO, "in": false})
		return false
	return true


func _put(id: StringName, at: Vector3, yaw := 0.0) -> Node3D:
	var n := GameProps.make(id)
	_set.add_child(n)
	n.global_position = at
	n.rotation.y = yaw
	return n


## All of it away, and your own body as it was.
func strike() -> void:
	quit_part()
	if _set != null:
		_set.queue_free()
	_set = null
	bear = null
	_hay = null
	rig = null
	aim = null


## Your legs are your own again.
func quit_part() -> void:
	mode = NONE
	set_process(false)
	_hold(false)
	for d in _paws:
		if is_instance_valid(d.mark):
			(d.mark as Node).queue_free()
	_paws.clear()
	if _music != null and is_instance_valid(_music):
		_music.queue_free()
	_music = null


func _vis() -> Node3D:
	return player.get_node_or_null(^"Visuals") as Node3D


func _hold(on: bool) -> void:
	if _held == on:
		return
	_held = on
	for m in player.find_children("HoofPlanter", "SkeletonModifier3D", true, false):
		(m as SkeletonModifier3D).active = not on
	var v := _vis()
	if v == null:
		return
	if on:
		_was = v.transform
	else:
		v.transform = _was


func clip(id: StringName, blend := 0.12) -> void:
	var an: AnimationPlayer = player.call("get_animation_player") if player.has_method("get_animation_player") else null
	if an != null and an.has_animation(id) and an.current_animation != id:
		an.play(id, blend)


## You, there, facing that way (`turn` on top of it: thrown).
func you(at: Vector3, way_: Vector3, up := 0.0, turn := Vector3.ZERO) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	var v := _vis()
	if v != null:
		v.position = Vector3(0, up, 0)
		v.rotation = Vector3(turn.x, atan2(-way_.x, -way_.z) + turn.y, turn.z)


static func _axis(a: StringName, b: StringName) -> float:
	return Input.get_axis(a, b) if InputMap.has_action(a) and InputMap.has_action(b) else 0.0


static func _hit_key(a: StringName) -> bool:
	return InputMap.has_action(a) and Input.is_action_just_pressed(a)


static func key(a: StringName) -> String:
	return "" if DisplayServer.get_name() == "headless" else InputDeviceScript.hint(a)


func _kick(k: float) -> void:
	Cinematic.shared(get_tree()).kick(k)


func _process(delta: float) -> void:
	if not Cinematic.is_playing() or player == null or bear == null:
		return
	delta = minf(delta, 0.05)
	_t += delta
	# The keys, long enough to be read.
	if _t > 6.0 and _t - delta <= 6.0 and mode != UNDER:
		Cinematic.shared(get_tree()).line("")
	match mode:
		RUN:
			_run(delta)
		UNDER:
			bear.look_to(player.global_position + Vector3(0, 0.8, 0))
			bear.act(delta)
		LURE:
			_lure(delta)
		ROCK:
			_rock(delta)


## One of her paws is on the ground: her weight, wherever she is.
func _landed(_paw: int, at: Vector3, force: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var far := cam.global_position.distance_to(at) if cam != null else 10.0
	var near := clampf(1.4 - far / 32.0, 0.12, 1.0)
	var big := force > 1.5
	_kick((0.2 if big else 0.055) * near)
	snd("slam" if big else "step", at, 2.0 if big else -5.0, 16.0, randf_range(0.92, 1.06))
	if big:
		snd("cups", at, -10.0, 12.0, randf_range(0.9, 1.1))
	dust(at, 6 if big else 2, 2.1 if big else 1.2)


# --- RUN --------------------------------------------------------------------------------------------------

func start_run(leg: int) -> void:
	over = false
	mode = RUN
	_leg = leg
	_dir = -1.0 if leg == 0 else 1.0
	_s = START if leg == 0 else TURN + 3.0
	_cs = _s
	_off = 0.0
	_v = 0.0
	_y = 0.0
	_vy = 0.0
	_slow = 0.0
	_down = -1.0
	_mercy = 0.8
	_next = 0
	_gap = GAP
	_t = 0.0
	_hay.visible = false
	for r in _rails:
		(r.n as Node3D).visible = int(r.leg) == leg and not bool(r.done)
	_hold(true)
	clip(&"gallop", 0.0)
	_bs = _s - _dir * _gap
	var at := along(_bs)
	var f: Vector3 = at[1] * _dir
	bear.visible = true
	bear.picky = true
	bear.haste = 3.0
	bear.jaw = 0.25
	bear.lids = 0.0
	bear.stand_at(at[0], atan2(f.x, f.z))
	if _music == null or not is_instance_valid(_music):
		_music = hall("chase", -9.0, true)
	set_process(true)
	_run(0.0)


func _run(delta: float) -> void:
	var f: Vector3 = along(_s)[1] * _dir
	var ran := absf(_s - (START if _leg == 0 else TURN))
	_mercy = maxf(0.0, _mercy - delta)
	_slow = maxf(0.0, _slow - delta)
	if _down >= 0.0:
		_thrown(delta, f)
	else:
		var speed := SPEED * (0.4 if _slow > 0.0 else 1.0) * smoothstep(-0.2, 0.7, _t)
		_s += _dir * speed * delta
		# The picture looks back at you: its right is north when you run east, south when you run west.
		var steer := _axis(&"move_left", &"move_right") * -_dir
		_v = lerpf(_v, steer * STEER, 1.0 - exp(-delta * 9.0))
		var w := wide_at(_s)
		var was := _off
		_off = clampf(_off + _v * delta, minf(w.x, _off + 3.0 * delta), maxf(w.y, _off - 3.0 * delta))
		if absf(_off - was) < absf(_v * delta) * 0.5:
			_v *= 0.6
		if _hit_key(&"jump") and _y <= 0.0:
			_vy = HOP
			clip(&"jump", 0.05)
			snd("huff", player.global_position, -16.0, 5.0, 2.2)
		if _vy != 0.0 or _y > 0.0:
			_vy -= FALL * delta
			_y += _vy * delta
			if _y <= 0.0:
				_y = 0.0
				_vy = 0.0
				clip(&"gallop", 0.08)
		var here := along(_s, _off)
		var north := Vector3(-(f * _dir).z, 0, (f * _dir).x)
		you(here[0], (f * SPEED + north * _v * 0.8).normalized(), _y, Vector3(0.22 * clampf(_vy / HOP, -1, 1), 0, 0))
		_hazards(ran)
	_paw_falls(delta)
	_chase(delta)
	# The camera is ahead of you, and never jumps: thrown on, you catch up with it.
	_cs = lerpf(_cs, _s, 1.0 - exp(-delta * 4.0)) if delta > 0.0 else _s
	rig.global_position = (along(_cs + _dir * 11.0, _off * 0.3)[0] as Vector3) + Vector3(0, 2.7, 0)
	aim.global_position = (along(_cs - _dir * 2.0)[0] as Vector3) + Vector3(0, 3.9, 0)
	if _down < 0.0 and (_s <= TURN if _leg == 0 else _s >= OUT):
		over = true


func _hazards(ran: float) -> void:
	var list: Array = LEGS[_leg]
	if _next < list.size() and ran >= float(list[_next][0]) - (SPEED * WARN if list[_next][1] != &"rail" else 0.0):
		var kind: StringName = list[_next][1]
		_next += 1
		if kind != &"rail" and _mercy <= 0.0:
			_slam_at(0.0)
			if kind == &"two":
				_slam_at(0.75)
	for r in _rails:
		if int(r.leg) != _leg or bool(r.done) or (_s - float(r.s)) * _dir < -0.35:
			continue
		r.done = true
		if _y > 0.34:
			dodged += 1
			_twinkle(player.global_position + Vector3(0, 1.0, 0), 5, Color(1.0, 0.9, 0.45))
		elif _mercy <= 0.0:
			trips += 1
			_slow = 0.9
			_mercy = 0.9
			snd("crash", player.global_position, -5.0, 10.0, 1.25)
			_kick(0.05)
			clip(&"startle", 0.05)
			_toss(r.n, 1.0, 0.7)


## Her paw, over where you will be; it follows you a little, and then it does not.
func _slam_at(later: float) -> void:
	var mark := GroundCue.make(Color(1.0, 0.28, 0.42), 0.6, 2.6)
	_set.add_child(mark)
	mark.global_position = along(_s + _dir * SPEED * WARN, _off)[0]
	mark.visible = later <= 0.0
	_paws.append({"mark": mark, "t": -later, "begun": false, "paw": 0})


func _paw_falls(delta: float) -> void:
	for d: Dictionary in _paws.duplicate():
		d.t = float(d.t) + delta
		var t := float(d.t)
		if t < 0.0:
			continue
		var mark := d.mark as Decal
		mark.visible = true
		if t < 0.4:
			mark.global_position = _where_to(WARN - t)
		GroundCue.set_radius(mark, lerpf(0.7, PAW + 0.35, smoothstep(0.0, 0.7, t / WARN)))
		if not bool(d.begun):
			d.begun = true
			var l := bear.global_transform.affine_inverse() * mark.global_position
			d.paw = 0 if l.x > 0.0 else 1
			if bear.lifted(int(d.paw)) and not bear.lifted(1 - int(d.paw)):
				d.paw = 1 - int(d.paw)
			bear.slam(int(d.paw), mark.global_position, WARN - t)
		elif t < 0.45:
			bear.slam_to(int(d.paw), mark.global_position)
		if t >= WARN:
			_paws.erase(d)
			mark.queue_free()
			var far := Vector2(player.global_position.x - mark.global_position.x, player.global_position.z - mark.global_position.z).length()
			if _down < 0.0 and _mercy <= 0.0 and far < PAW:
				_bat(mark.global_position)
			elif _down < 0.0:
				dodged += 1


func _where_to(secs: float) -> Vector3:
	if mode == RUN:
		return along(_s + _dir * SPEED * secs, _off)[0]
	return player.global_position + Vector3(_face.x, 0, _face.y) * 1.2 * secs


## Off her paw and into the hay.
func _bat(_at: Vector3) -> void:
	hits += 1
	_down = 0.0
	_from = player.global_position
	if mode == RUN:
		var to_s := _s + _dir * 9.0
		if _leg == 0:
			to_s = maxf(to_s, TURN + 1.0)
		var w := wide_at(to_s)
		_off = clampf(_off, w.x * 0.5, w.y * 0.5)
		_to = along(to_s, _off)[0]
		_s = to_s
	else:
		var away := _p - Vector2(bear.global_position.x, bear.global_position.z)
		var side := Vector2(away.x, away.y * 0.4).normalized().rotated(0.7 if _p.y < -19.0 else -0.7)
		_p = _inside(_p + side * 5.0)
		_to = g(_p.x, _p.y)
	_hay.global_position = _to
	_hay.visible = true
	_hay.scale = Vector3.ONE
	snd("bat", _from, 0.0, 14.0)
	snd("giggle", bear.mouth(), -4.0, 14.0)
	_twinkle(_from + Vector3(0, 0.8, 0), 7, Color(1.0, 0.85, 0.35))
	clip(&"startle", 0.05)
	batted.emit()


## Through the air, into it, a head out of the top with a shake, and off again.
func _thrown(delta: float, f: Vector3) -> void:
	var was := _down
	_down += delta
	var up := 0.0
	var turn := Vector3.ZERO
	var at := _to
	if _down < 0.95:
		var u := _down / 0.95
		at = _from.lerp(_to, u)
		up = 4.2 * 4.0 * u * (1.0 - u) + 0.6 * u
		turn = Vector3(-TAU * 1.5 * u, 0, 0)
	elif _down < 1.45:
		up = -1.3
		if was < 0.95:
			snd("hay", _to, 2.0, 12.0)
			_straws(_to + Vector3(0, 0.9, 0), 12)
			_hay.scale = Vector3(1.25, 0.6, 1.25)
			_hay.create_tween().tween_property(_hay, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	elif _down < 2.15:
		up = lerpf(-1.0, 0.05, 1.0 - pow(1.0 - minf(1.0, (_down - 1.45) / 0.18), 3.0))
		if was < 1.45:
			clip(&"shake", 0.0)
			_straws(_to + Vector3(0, 1.4, 0), 5)
	elif _down < 2.5:
		var u := (_down - 2.15) / 0.35
		up = 0.05 * (1.0 - u) + 1.5 * 4.0 * u * (1.0 - u) * 0.6
		if was < 2.15:
			clip(&"jump", 0.05)
	else:
		_down = -1.0
		_mercy = 2.4
		_y = 0.0
		_vy = 0.0
		_v = 0.0
		clip(&"gallop" if mode == RUN else &"idle", 0.1)
		return
	you(at, f, up, turn)


func _chase(delta: float) -> void:
	var want := GAP
	var pose := &"stand"
	if _down >= 0.95:
		want = 8.0
		pose = &"sniff"
	elif _slow > 0.0:
		want = 7.4
	for d in _paws:
		if float(d.t) > 0.0:
			want = lerpf(GAP, 6.4, smoothstep(0.3, 1.0, float(d.t) / WARN))
	_gap = lerpf(_gap, want, 1.0 - exp(-delta * 5.0))
	var to := _s - _dir * _gap
	# She has a baby's legs: she is never quicker than this, however far you have been sent.
	_bs = move_toward(_bs, to, delta * (SPEED * 1.75))
	var at := along(_bs, clampf(_off * 0.4, -0.9, 0.9))
	var f: Vector3 = at[1] * _dir
	bear.global_position = (at[0] as Vector3)
	bear.rotation.y = lerp_angle(bear.rotation.y, atan2(f.x, f.z), 1.0 - exp(-delta * 4.0))
	bear.pose = pose
	bear.jaw = 0.3 + 0.25 * maxf(0.0, sin(_t * 2.1))
	bear.look_to(player.global_position + Vector3(0, 0.8 + (_vis().position.y if _vis() != null else 0.0), 0))
	bear.act(delta)
	for j in _junk:
		if not bool(j.gone) and (_bs + _dir * 3.4 - float(j.s)) * _dir > 0.0 and absf(_bs - float(j.s)) < 8.0:
			j.gone = true
			snd("crash", (j.n as Node3D).global_position, 0.0, 14.0, randf_range(0.85, 1.15))
			_toss(j.n, float(j.side), 1.0)


## Kicked: up, over and out of the picture, turning.
func _toss(n: Node3D, side: float, much: float) -> void:
	var a := n.global_position
	var f: Vector3 = along(_s)[1] * _dir
	var out := Vector3(-f.z, 0, f.x) * side * _dir
	var b := a + f * 9.0 * much + out * 7.0 * much
	var r := n.rotation
	dust(a, 4, 1.4)
	var tw := n.create_tween()
	tw.tween_method(func(u: float) -> void:
		n.global_position = a.lerp(b, u) + Vector3(0, 9.0 * much * 4.0 * u * (1.0 - u) * 0.8, 0)
		n.rotation = r + Vector3(5.0, 3.0, 4.0) * u, 0.0, 1.0, 1.3)
	tw.tween_callback(n.hide)


## The end of the street, and you go back between her legs: she looks after you, upside down.
func start_under() -> void:
	mode = UNDER
	over = false
	var a := along(22.0)
	var f: Vector3 = -(a[1] as Vector3)
	for d in _paws:
		(d.mark as Node).queue_free()
	_paws.clear()
	_down = -1.0
	_hay.visible = false
	for r in _rails:
		(r.n as Node3D).visible = false
	bear.picky = false
	bear.haste = 4.5
	bear.stand_at(a[0], atan2(f.x, f.z))
	bear.picky = true
	bear.jaw = 0.2
	clip(&"gallop", 0.0)
	var tw := _set.create_tween()
	tw.tween_method(func(s: float) -> void:
		var p := along(s)
		you(p[0], p[1]), TURN, 31.0, 2.7)
	tw.parallel().tween_callback(func() -> void:
		bear.pose = &"under"
		snd("giggle", bear.mouth(), 0.0, 14.0, 0.9)).set_delay(0.95)


func shots_run() -> Array:
	var steer := "%s  %s  dodge      %s  hop" % [key(&"move_left"), key(&"move_right"), key(&"jump")]
	var back := along(32.5)
	var b: Vector3 = back[0]
	return [
		{"follow": rig, "from": Vector3.ZERO, "to": Vector3.ZERO, "look_node": aim, "look_height": 0.0, "time": 600.0, "fov": 68.0, "dof_amount": 0.0,
			"until": func() -> bool: return over, "caption": steer, "call": func() -> void: start_run(0)},
		{"from": b + Vector3(0, 0.75, 0), "to": b + Vector3(0, 0.95, 0) + (back[1] as Vector3) * 0.8, "look": (along(22.0)[0] as Vector3) + Vector3(0, 2.7, 0),
			"time": 2.5, "fov": 62.0, "with_you": true, "sets": false, "as_framed": true, "dof_amount": 0.0, "call": start_under},
		{"follow": rig, "from": Vector3.ZERO, "to": Vector3.ZERO, "look_node": aim, "look_height": 0.0, "time": 600.0, "fov": 68.0, "dof_amount": 0.0,
			"until": func() -> bool: return over, "call": func() -> void: start_run(1)}]


# --- LURE -------------------------------------------------------------------------------------------------

func start_lure() -> void:
	over = false
	mode = LURE
	_t = 0.0
	_down = -1.0
	_mercy = 1.2
	_again = 2.2
	_wait = 0.0
	_full = 0.0
	loaded = 0
	for d in _paws:
		(d.mark as Node).queue_free()
	_paws.clear()
	_hay.visible = false
	_hold(true)
	_p = Vector2(-63.5, -19.8)
	_face = Vector2(-1, 0)
	var at := g(-55.5, -21.2)
	bear.visible = true
	bear.stand_at(at, -PI * 0.5)
	gauge(0.0)
	_star = _put(&"star", Vector3.ZERO)
	GameProps.tint(_star, Color(1.0, 0.86, 0.35), 0.6)
	_star.scale = Vector3.ONE * 3.0
	_spot = GroundCue.make(Color(1.0, 0.92, 0.7), 1.7, 2.0)
	_set.add_child(_spot)
	if _music == null or not is_instance_valid(_music):
		_music = hall("chase", -11.0, true)
	set_process(true)
	_lure(0.0)


## How much is in the tank, 0 to 1, on the glass up its side.
func gauge(k: float) -> void:
	_full = k
	var m := tower.get_node_or_null(^"Milk") as Node3D if tower != null else null
	if m != null:
		m.scale.y = maxf(0.03, 2.0 * k)


func _inside(p: Vector2) -> Vector2:
	p = p.clamp(FIELD.position, FIELD.end)
	for t in TREES:
		if p.distance_to(t) < 1.1:
			p = t + (p - t).normalized() * 1.1
	return p


## A barrel never comes so near the edge that you could not get behind it.
func _pen(p: Vector2) -> Vector2:
	if p.distance_to(LIFT) < 2.6:
		return p
	return _inside(p.clamp(FIELD.position + Vector2(2.0, 0.6), FIELD.end - Vector2(2.0, 2.0)))


func _lure(delta: float) -> void:
	_mercy = maxf(0.0, _mercy - delta)
	var look := Vector2(LOOK.x - EYE.x, LOOK.z - EYE.z).normalized()
	if _down >= 0.0:
		_thrown(delta, Vector3(_face.x, 0, _face.y))
	else:
		var go := Vector2(-look.y, look.x) * _axis(&"move_left", &"move_right") + look * _axis(&"move_back", &"move_forward")
		go = go.limit_length(1.0)
		var push := _pushing(go)
		var speed := 3.6 if not push.is_empty() else 5.6
		_wait = lerpf(_wait, go.length(), 1.0 - exp(-delta * 10.0))
		if go.length() > 0.1:
			_face = Vector2.from_angle(lerp_angle(_face.angle(), go.angle(), 1.0 - exp(-delta * (6.0 if not push.is_empty() else 12.0))))
			_p = _inside(_p + _face * speed * _wait * delta)
			clip(&"trot" if not push.is_empty() else &"gallop", 0.15)
		else:
			clip(&"idle", 0.15)
		if not push.is_empty():
			# Pushed anything like the right way, it finds the rest of it by itself, and you come round behind it.
			var to := LIFT - (push.p as Vector2)
			var way_ := _face.lerp(to.normalized(), 0.65).normalized() if _face.dot(to.normalized()) > 0.0 else to.normalized()
			_roll(push, _pen((push.p as Vector2) + way_ * speed * _wait * delta), delta)
			_p = _p.lerp(_inside((push.p as Vector2) - way_ * 1.35), 1.0 - exp(-delta * 7.0))
		else:
			# Round it, not through it.
			for m in _milk:
				var off := _p - (m.p as Vector2)
				if not bool(m.in) and off.length() < 1.25:
					_p = _inside((m.p as Vector2) + off.normalized() * 1.25)
		if _hit_key(&"jump") and _y <= 0.0:
			_vy = HOP
		if _vy != 0.0 or _y > 0.0:
			_vy -= FALL * delta
			_y = maxf(0.0, _y + _vy * delta)
			if _y <= 0.0:
				_vy = 0.0
		you(g(_p.x, _p.y), Vector3(_face.x, 0, _face.y), _y)
	for m in _milk:
		if not bool(m.in) and (m.v as Vector2).length() > 0.05:
			m.v = (m.v as Vector2) * exp(-delta * 1.6)
			_roll(m, _pen((m.p as Vector2) + (m.v as Vector2) * delta), delta)
		if not bool(m.in) and (m.p as Vector2).distance_to(LIFT) < 1.35:
			_hoist(m)
	_paw_falls(delta)
	_loom(delta)
	_point(delta)
	rig.global_position = EYE
	aim.global_position = LOOK
	if loaded >= BARRELS.size() and _full > 0.98 and _down < 0.0 and _p.distance_to(VALVE) < 2.4 and _hit_key(&"interact"):
		over = true


## The barrel your nose is on, or {}. It rolls to the tower and not away from it: come at it from there, and you
## slide round it.
func _pushing(go: Vector2) -> Dictionary:
	if go.length() < 0.1:
		return {}
	for m in _milk:
		var to := (m.p as Vector2) - _p
		if not bool(m.in) and to.length() < 1.75 and to.normalized().dot(go.normalized()) > 0.45 \
				and (LIFT - (m.p as Vector2)).normalized().dot(go.normalized()) > 0.15:
			return m
	return {}


func _roll(m: Dictionary, to: Vector2, delta: float) -> void:
	var was: Vector2 = m.p
	m.p = to if delta > 0.0 else was
	var d := (m.p as Vector2) - was
	var n := m.n as Node3D
	var p := m.p as Vector2
	n.global_position = g(p.x, p.y, 0.64)
	if d.length() > 0.0005:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(d.x, d.y), minf(1.0, delta * 8.0))
		n.rotation.x += d.length() / 0.64
		m.snd = float(m.get("snd", 0.0)) - d.length()
		if float(m.snd) <= 0.0:
			m.snd = 2.6
			snd("roll", n.global_position, -7.0, 8.0, randf_range(0.94, 1.06))


## Up on the lift and into the tank.
func _hoist(m: Dictionary) -> void:
	m.in = true
	var n := m.n as Node3D
	var lift := tower.get_node_or_null(^"Lift") as Node3D if tower != null else null
	var low := lift.position if lift != null else Vector3.ZERO
	var a := g(LIFT.x, LIFT.y - 0.35, 0.8)
	snd("hoist", a, 0.0, 12.0)
	_twinkle(a + Vector3(0, 1, 0), 8, Color(1.0, 0.9, 0.5))
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", a, 0.2)
	tw.tween_method(func(k: float) -> void:
		n.global_position = a + Vector3(0, 7.0 * k, 0)
		if is_instance_valid(lift):
			lift.position = low + Vector3(0, 7.0 * k, 0), 0.0, 1.0, 1.3).set_trans(Tween.TRANS_SINE)
	tw.tween_property(n, "global_position", a + Vector3(0, 7.9, -1.6), 0.25)
	tw.tween_callback(func() -> void:
		n.hide()
		loaded += 1
		snd("glug", a + Vector3(0, 6, 0), 3.0, 16.0, 1.0 - 0.06 * loaded)
		var from := _full
		var to := loaded / float(BARRELS.size())
		create_tween().tween_method(gauge, from, to, 0.9)
		if loaded == BARRELS.size():
			Cinematic.shared(get_tree()).line("%s  buck the valve" % key(&"interact")))
	tw.tween_method(func(k: float) -> void:
		if is_instance_valid(lift):
			lift.position = low + Vector3(0, 7.0 * k, 0), 1.0, 0.0, 0.7)


func _loom(delta: float) -> void:
	# Always a head's length from you, out of the way of the tower.
	var to := Vector2(clampf(_p.x + 8.2, -65.5, -57.0), clampf(_p.y - 0.8, -23.0, -18.0))
	var at := Vector2(bear.global_position.x, bear.global_position.z)
	at = at.move_toward(to, delta * 2.3)
	bear.global_position = g(at.x, at.y)
	var d := _p - at
	var yaw := clampf(atan2(d.x, d.y), -PI * 0.5 - 0.6, -PI * 0.5 + 0.7) if d.x < 0.0 else -PI * 0.5
	bear.rotation.y = lerp_angle(bear.rotation.y, yaw, 1.0 - exp(-delta * 1.6))
	bear.pose = &"sniff" if _down >= 0.95 else &"stand"
	bear.jaw = 0.3 + 0.25 * maxf(0.0, sin(_t * 2.1))
	bear.look_to(player.global_position + Vector3(0, 1.0, 0))
	bear.act(delta)
	if _down >= 0.0:
		return
	_again -= delta
	if _again <= 0.0 and _mercy <= 0.0 and _paws.is_empty():
		_again = 3.4 + 0.5 * minf(hits, 4)
		var l := bear.global_transform.affine_inverse() * player.global_position
		if Vector2(l.x, l.z).length() < 11.0:
			var mark := GroundCue.make(Color(1.0, 0.28, 0.42), 0.6, 2.6)
			_set.add_child(mark)
			mark.global_position = _where_to(WARN)
			_paws.append({"mark": mark, "t": 0.0, "begun": false, "paw": 0})
		else:
			snd("wail", bear.mouth(), -6.0, 18.0)


## The star stands over what comes next: a barrel, where it goes, the valve.
func _point(delta: float) -> void:
	var at := VALVE
	var up := 3.0
	if loaded < BARRELS.size():
		var best := INF
		var got := false
		for m in _milk:
			if bool(m.in):
				continue
			var far := (m.p as Vector2).distance_to(_p)
			if far < best:
				best = far
				at = m.p
				got = far < 1.8
		if got:
			at = LIFT
		elif best == INF:
			at = LIFT
			up = -9.0
	_star.global_position = g(at.x, at.y, up + 0.2 * sin(_t * 3.0))
	_star.rotation.y += delta * 2.4
	_spot.global_position = g(at.x, at.y)


func shots_lure() -> Array:
	var keys := "%s%s%s%s  roll the milk to the tower" % [key(&"move_forward"), key(&"move_left"), key(&"move_back"), key(&"move_right")]
	return [{"follow": rig, "from": Vector3.ZERO, "to": Vector3.ZERO, "look_node": aim, "look_height": 0.0, "time": 600.0, "fov": 62.0, "dof_amount": 0.0,
		"until": func() -> bool: return over, "caption": keys, "call": start_lure}]


# --- ROCK -------------------------------------------------------------------------------------------------

func start_rock() -> void:
	over = false
	mode = ROCK
	_t = 0.0
	good = 0
	tried = 0
	_beat = 2.6
	_pushed = false
	_shove = 0.0
	_early = 0.0
	_hold(true)
	bear.look = Vector2(0.15, 0.1)
	bear.lids = 0.15
	bear.drinking = true
	bear.breath = 1.0
	var rim := GroundCue.make(Color(0.75, 0.7, 1.0), 1.25, 1.6)
	_set.add_child(rim)
	rim.global_position = g(SIDE.x, SIDE.y)
	_ring = GroundCue.make(Color(1.0, 0.9, 0.55), 4.2, 2.6)
	_set.add_child(_ring)
	_ring.global_position = g(SIDE.x, SIDE.y)
	clip(&"idle", 0.2)
	set_process(true)
	_rock(0.0)


func _rock(delta: float) -> void:
	# Each time she comes over to your side it is time: _beat is how long till then.
	_beat -= delta
	_early = maxf(0.0, _early - delta)
	_shove = maxf(0.0, _shove - delta)
	var amp := 0.05 + 0.012 * good
	bear.roll = amp * cos(TAU * _beat / PHRASE)
	var win := WINDOW + 0.06 * maxi(0, tried - good)
	var near := absf(_beat) < win
	if not over and _hit_key(&"interact") or not over and _hit_key(&"jump"):
		if near and not _pushed:
			_push(true)
		elif not near and _early <= 0.0 and _beat < PHRASE - 0.6 and _beat > 0.0:
			_early = 0.7
			_push(false)
	if _beat < -win:
		if not _pushed:
			tried += 1
			rocked.emit(false)
		_pushed = false
		_beat += PHRASE
		if tried >= TRIES and good < NEEDED:
			good = NEEDED
			over = true
	GroundCue.set_radius(_ring, 1.25 + 3.0 * clampf(_beat / PHRASE, 0.0, 1.0))
	GroundCue.set_color(_ring, Color(0.55, 1.0, 0.6) if near else Color(1.0, 0.9, 0.55))
	_ring.visible = not _pushed and not over
	if bear.glow != null:
		bear.glow.light_energy = 1.4 + 1.2 * exp(-pow(_beat / 0.3, 2.0))
	bear.lids = clampf(0.15 + 0.85 * good / NEEDED, 0.0, 1.0)
	bear.drinking = good < 5
	bear.act(delta)
	var to := Vector3(SEAT.x - SIDE.x, 0, 0.6).normalized()
	var lean := sin(PI * clampf(_shove / 0.5, 0.0, 1.0))
	you(g(SIDE.x, SIDE.y) + to * (0.75 * lean), to, 0.0, Vector3(-0.16 * lean, 0, 0))


func _push(well: bool) -> void:
	_shove = 0.5
	if not well:
		snd("whimper", bear.mouth(), -7.0, 14.0)
		return
	_pushed = true
	good += 1
	tried += 1
	hall("lull_%d" % mini(good, NEEDED), -3.0)
	snd("step", bear.global_position, -16.0, 10.0, 1.3)
	_notes(bear.brow() + Vector3(-1.5, 0.5, 1.0))
	if good == 6:
		snd("yawn", bear.mouth(), -3.0, 16.0)
		bear.jaw = 1.0
		create_tween().tween_property(bear, "jaw", 0.0, 0.6).set_delay(1.5)
	rocked.emit(true)
	if good >= NEEDED:
		_set.create_tween().tween_callback(func() -> void: over = true).set_delay(PHRASE - 0.6)


func shots_rock() -> Array:
	return [{"from": Vector3(-73.5, 5.6, -8.5), "to": Vector3(-72.4, 6.4, -9.2), "look": Vector3(-66.0, 9.6, -22.0), "time": 600.0, "fov": 74.0,
		"dof_amount": 0.0, "until": func() -> bool: return over, "caption": "%s  rock her, as the ring closes" % key(&"interact"), "call": start_rock}]


# --- small things -----------------------------------------------------------------------------------------

static func stream(id: String) -> AudioStream:
	for ext: String in [".wav", ".ogg"]:
		var path := "res://assets/audio/scenes/ursa/" + id + ext
		if ResourceLoader.exists(path):
			return load(path) as AudioStream
	return null


func snd(id: String, at: Vector3, db := 0.0, reach := 10.0, pitch := 1.0) -> void:
	var s := stream(id)
	if s == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = reach
	p.max_distance = 220.0
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()


## The same wherever the camera is. `loops`: round and round, under _set.
func hall(id: String, db := 0.0, loops := false) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream(id)
	p.volume_db = db
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.finished.connect(p.play if loops else p.queue_free)
	p.play()
	return p


func _sprite(at: Vector3, size: float, c: Color, kind: StringName, to: Vector3, secs: float) -> void:
	var s := Sprite3D.new()
	s.texture = GroundCue.picture(kind)
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.transparent = true
	s.modulate = c
	s.pixel_size = size / float(GroundCue.SIZE)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	s.global_position = at
	var tw := s.create_tween()
	tw.tween_property(s, "global_position", to, secs).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(s, "modulate:a", 0.0, secs * 0.5).set_delay(secs * 0.5)
	tw.tween_callback(s.queue_free)


func dust(at: Vector3, n: int, size: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(at) > 60.0:
		return
	for i in n:
		var a := TAU * i / n + randf()
		var out := Vector3(cos(a), 0.25, sin(a))
		_sprite(at + out * 0.8, size, Color(0.72, 0.66, 0.72, 0.7), &"puff", at + out * (1.6 + size), 0.9)


func _straws(at: Vector3, n: int) -> void:
	for i in n:
		var a := TAU * i / n
		_sprite(at, 0.55, Color(0.95, 0.78, 0.4, 0.9), &"puff", at + Vector3(cos(a) * 1.7, 0.6 + 0.5 * sin(a * 3.0), sin(a) * 1.7), 0.7)


func _twinkle(at: Vector3, n: int, c: Color) -> void:
	for i in n:
		var a := TAU * i / n
		_sprite(at, 0.5, c, &"star", at + Vector3(cos(a), 0.4 + 0.8 * sin(a), 0.3 * sin(a * 2.0)) * 1.2, 0.6)


func _notes(at: Vector3) -> void:
	for i in 4:
		_sprite(at + Vector3(i * 0.7, 0, 0), 1.1, Color(1.0, 0.95, 0.7), &"star", at + Vector3(i * 1.1 - 0.6, 2.6 + 0.5 * i, 0), 2.2)
