extends "res://world/valley_place.gd"
## THE ROUND ONE (docs/AREA_CAVES.md): behind the heart of the caves, on a later visit, there is a rock as big as a cart.
##
## "Maud Pie" (mlp.fandom.com, page and gallery, 2026-12-30): a game of hers goes wrong on a rock farm and a boulder comes down the
## slope; and Maud, who has not raised her voice in her life, goes up it at a run and through it with her hooves, and there is only
## gravel. Afterwards she says nothing about it. She carries a pebble in her pocket whose name is Boulder.
##
## E: GIVE IT A PUSH. Nothing. A good long nothing. Then it goes the wrong way, stops, thinks, and comes back; and all of the way
## out of the caves is the shape of a rock that size. Round the heart, through the neck, the long room, over both of the bridges and
## up through the old workings: run. It goes a little faster than you do in the rooms and has to slow for the corners.
## MAUD is in the first room, if she is still about. She puts up one hoof.
## If she is not, it stops there all the same, in front of a pebble.
## It has gone over you? You are flat for a moment, and it is there before you. You are paid for keeping ahead of it, not for losing.
## WHAT IS DIFFERENT, by how often you have been: ONE; TWO (a small one behind it that wants to go first, and hops); LOW (it hops: be
## under it when it is up, or not there at all when it is down).
## In the story: caves_roll_n, caves_roll_day, caves_roll_best (tenths), caves_roll_paid.

const DayPay := preload("res://systems/day_pay.gd")
const Pose := preload("res://encounters/smash_pose.gd")
const ReaderScript := preload("res://systems/reader.gd")
const SoundsScript := preload("res://world/wild_sounds.gd")
const HEARD := "gorge/cheer strays/knock strays/pat strays/pop strays/slam wild/split wild/roll wild/thud"
const TuningScript := preload("res://systems/tuning.gd")
const PiecePace := preload("res://world/piece_pace.gd")
const MODELS: Array[StringName] = [&"cv_geode", &"cv_geode_half"]
const MAUD := &"maudpie"

const START := Vector2(4.8, 178.6)
## Round the heart, past the cut gems, over the bridges (cave_light.gd WAY_A, WAY_B), to where she stands.
const PATH: Array[Vector2] = [Vector2(4.8, 178.6), Vector2(7.4, 171.5), Vector2(9.0, 164.0), Vector2(6.6, 155.0), Vector2(-1.5, 148.0), Vector2(-3.4, 144.0), Vector2(-0.4, 138.5),
	Vector2(0, 130.5), Vector2(0.5, 121.0), Vector2(0.5, 109.0), Vector2(0, 100.0), Vector2(0, 94.0), Vector2(2.9, 88.2), Vector2(2.6, 84.8), Vector2(9.0, 78.4), Vector2(9.0, 73.8),
	Vector2(2.8, 67.0), Vector2(3.0, 63.5), Vector2(0.6, 60.4), Vector2(2.4, 49.6), Vector2(-0.6, 46.4), Vector2(0.2, 41.0), Vector2(1.0, 37.0), Vector2(0.2, 32.0), Vector2(-0.4, 27.4)]
## (Short of the cart that stands at z 19 for the long way down, caves_run.gd.)
const STOPS := Vector2(-0.4, 27.4)
const HER := Vector2(-0.4, 23.8)
const R := 1.9
const SMALL_R := 0.85
const HEAD_START := 1.0
const PAY := 55
const LATE := 20
const AGAIN := 6
const AFTER := 2
## It hops so high and so far, on that kind of day.
const HOP := 2.5
## Crystals close by its way: how far along it, how far aside. (Aside of what you run on; it takes them with it.)
const GLASSY: Array[Vector2] = [Vector2(12, 2.5), Vector2(19, -2.6), Vector2(33, 2.7), Vector2(52, -2.5), Vector2(56, 2.6), Vector2(60, -2.7), Vector2(63.5, 2.5), Vector2(67, -2.6), Vector2(70.5, 2.7), Vector2(74, -2.5), Vector2(77.5, 2.6), Vector2(135, -2.7)]
## The lens is before you from z to z, down the long room, turns included in what comes after; and how long one turn takes.
const BEFORE := Vector2(128.0, 109.5)
const TURN := 0.9
const HOP_LONG := 9.0

enum { OFF, THINKS, ROLLS, DONE }
enum { ONE, TWO, LOW }

var tale: Node3D
var caves: Node3D
var state := OFF
var twist := ONE
var ball: Node3D
var _shadow: Decal
var little: Node3D
var _pebbles: Array[Dictionary] = []
var _glassy: Array[Dictionary] = []
var _dusty := 0.0
var _wide := 0.0
var _front: Camera3D
var _front_k := 0.0
var _front_side := 1.0
var maud: StageActor
var t := 0.0
var flat := 0.0
var passed := false
var speed := 0.0
var _top := 0.0
var _laid := false
var _asked := false
var _s := 0.0
var _long := 0.0
var _legs: Array[float] = []
var _side := 0.0
var _little_s := 0.0
var _air := 0.0
var _noise: AudioStreamPlayer3D
var _day_of := 0
var _last := Vector3.ZERO
var _shook := 0.0
var _warned := 0.0
var _said := {}


func setup(tale_: Node3D) -> void:
	name = "CavesRoll"
	tale = tale_
	caves = tale.get("caves")
	ranch = tale.get("ranch")
	player = tale.get("player")
	for i in PATH.size() - 1:
		_legs.append(_long)
		_long += PATH[i].distance_to(PATH[i + 1])
	_legs.append(_long)


func _val(id: String, or_else: Variant) -> Variant:
	var b: Object = tale.call("_story")
	return b.call("get_var", id, or_else) if b != null else or_else


func _keep(id: String, v: Variant) -> void:
	(tale.call("_story") as Object).call("set_var", id, v)


func _today() -> int:
	return int(tale.get("_day"))


## From the second day after Marble is found, and not on a day the caves have something of their own on.
func open() -> bool:
	return bool(tale.call("found")) and _today() - int(_val("caves_day", _today())) >= AFTER and String((tale.get("again") as Node3D).call("today")) == "" \
			and int((tale.get("again") as Node3D).get("state")) == 0


static func kind(n: int, last_day: int, day_: int) -> int:
	return posmod(n - 1 if last_day == day_ and n > 0 else n, 3)


func today_is() -> int:
	return kind(int(_val("caves_roll_n", 0)), int(_val("caves_roll_day", -1)), _today())


static func worth(first_: bool) -> int:
	return PAY if first_ else LATE


## Its floor: the caves' own, or the crystal over a gap.
func _floor(q: Vector2) -> float:
	var over := float(caves.call("gap", q.x, q.y))
	return float(caves.call("h", q.x, q.y)) if over < 0.02 else 0.05


func _w(q: Vector2, up := 0.0) -> Vector3:
	return caves.call("place", Vector3(q.x, _floor(q) + up, q.y))


func _l() -> Vector2:
	var l: Vector3 = caves.call("local", player.global_position)
	return Vector2(l.x, l.z)


## On the path, `s` from where it lay.
func along(s: float) -> Vector2:
	s = clampf(s, 0.0, _long)
	for i in PATH.size() - 1:
		if s <= _legs[i + 1]:
			return PATH[i].lerp(PATH[i + 1], (s - _legs[i]) / maxf(0.01, _legs[i + 1] - _legs[i]))
	return PATH[PATH.size() - 1]


## How far down the path she is.
func s_of(q: Vector2) -> float:
	var best := INF
	var out := 0.0
	for i in PATH.size() - 1:
		var ab := PATH[i + 1] - PATH[i]
		var k := clampf((q - PATH[i]).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := q.distance_to(PATH[i] + ab * k)
		if d < best:
			best = d
			out = _legs[i] + k * ab.length()
	return out


func _kick(amount: float) -> void:
	var r: Object = ranch.get("_rig")
	if r != null and r.has_method("add_trauma"):
		r.call("add_trauma", amount)


# --- laid out ------------------------------------------------------------------------------------------------------

func _lay() -> void:
	ball = small(GameProps.make(&"cv_geode"), 90.0)
	add_child(ball)
	# Its shadow runs on before it, over the floor and over you: with the thing behind you, that is how you see how near it is.
	_shadow = Decal.new()
	_shadow.texture_albedo = GroundCueScript.picture(&"puff")
	_shadow.modulate = Color(0.05, 0.03, 0.16, 1.0)
	_shadow.upper_fade = 0.05
	_shadow.lower_fade = 0.05
	_shadow.visible = false
	add_child(_shadow)
	ball.scale = Vector3.ONE * R
	little = small(GameProps.make(&"cv_geode"), 70.0)
	add_child(little)
	little.scale = Vector3.ONE * SMALL_R
	little.visible = false
	_rest()
	_laid = true


func _rest() -> void:
	_shadow.visible = false
	ball.global_position = _w(START, R * 0.94)
	ball.basis = Basis(Vector3(0.3, 1, 0.1).normalized(), 0.8 * _today()).scaled(Vector3.ONE * R)
	ball.visible = true


func offer(l: Vector3) -> String:
	if not _laid or not ball.visible or state != OFF or not open():
		return ""
	return "give it a push" if Vector2(l.x, l.z).distance_to(START) < R + 1.7 else ""


## The film of it: E, and it does not move.
func go() -> void:
	state = THINKS
	twist = today_is()
	_day_of = _today()
	if int(_val("caves_roll_day", -1)) != _day_of:
		_keep("caves_roll_n", int(_val("caves_roll_n", 0)) + 1)
		_keep("caves_roll_day", _day_of)
	t = 0.0
	flat = 0.0
	passed = false
	_s = 0.0
	_side = 0.0
	_air = 0.0
	_said.clear()
	_unstrew()
	_strew()
	_want_maud()
	if maud != null and is_instance_valid(maud):
		maud.visible = true
	var p := player.global_position
	var b := ball.global_position
	var to := b - p
	to.y = 0.0
	to = to.normalized() if to.length() > 0.1 else Vector3(0, 0, 1)
	# Her tail to it, as far off as her legs are long.
	p = Vector3(b.x, p.y, b.z) - to * (R + 0.58)
	ranch.call("_place_player", p, atan2(to.x, to.z))
	var side := to.cross(Vector3.UP)
	var out := _w(along(9.0), 0.1)
	var way := out - p
	var shots: Array = [
		{"from": p - to * 2.6 + side * 3.4 + Vector3(0, 1.5, 0), "look": (p + b) * 0.5 + Vector3(0, 0.9, 0), "time": 3.6, "fov": 52.0, "with_you": true,
			"call": func() -> void:
				Pose.kick_at(player, b)
				var tw := Cinematic.cue(self)
				tw.tween_interval(Pose.HIT)
				tw.tween_callback(func() -> void: snd("strays/slam", b, 0.0, 0.8))
				tw.tween_interval(1.7 - Pose.HIT)
				tw.tween_callback(func() -> void: snd("caves/tick", b, 4.0, 0.7))
				tw.tween_interval(0.5)
				# The wrong way.
				tw.tween_property(ball, "global_position", b + to * 1.1, 0.9).set_trans(Tween.TRANS_SINE)
				tw.parallel().tween_method(func(k: float) -> void: _turn(to, 1.1 * k), 0.0, 0.02, 0.9)},
		{"from": p - to * 1.9 - side * 1.3 + Vector3(0, 1.0, 0), "look": p + Vector3(0, 1.35, 0), "look_to": b + Vector3(0, 1.2, 0), "time": 1.9, "fov": 46.0, "with_you": true,
			"call": func() -> void:
				player.call("face", atan2(-to.x, -to.z))
				snd("wild/thud", b, 3.0, 0.8)
				_kick(0.3)},
	]
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	if not bool(caves.get("inside")) or state != THINKS:
		_stop()
		return
	ball.global_position = b
	ranch.call("_place_player", _w(along(6.5), 0.1), atan2(-way.x, -way.z))
	state = ROLLS
	speed = 2.0
	_s = -HEAD_START
	_little_s = -7.0
	little.visible = twist == TWO
	_last = ball.global_position
	_hum(true)
	tale.set("tune", &"stealth")
	big("RUN!", 0.9)


func _hum(on: bool) -> void:
	if _noise == null and on:
		_noise = AudioStreamPlayer3D.new()
		var s := (load("res://assets/audio/scenes/wild/roll.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
		_noise.stream = s
		_noise.unit_size = 11.0
		_noise.max_distance = 90.0
		if AudioServer.get_bus_index(&"Effects") >= 0:
			_noise.bus = &"Effects"
		add_child(_noise)
	if _noise != null:
		if on:
			_noise.play()
		else:
			_noise.stop()


## Rolled over the ground by `by` meters, along `dir`.
func _turn(dir: Vector3, by: float, who: Node3D = null, r := R) -> void:
	var n := ball if who == null else who
	var ax := Vector3.UP.cross(dir)
	if ax.length() > 0.01:
		var s := n.scale.x
		n.basis = (Basis(ax.normalized(), by / r) * n.basis.orthonormalized()).scaled(Vector3.ONE * s)


var _sounds := SoundsScript.new()
func _process(delta: float) -> void:
	_sounds.hold()
	if player == null or caves == null:
		return
	var inside := bool(caves.get("inside"))
	if not _laid:
		if inside and bool(tale.get("_laid")) and open() and PiecePace.may() and not Cinematic.is_playing():
			if not _asked:
				_asked = true
				for id in MODELS:
					ReaderScript.ask("res://assets/models/games/%s.glb" % id)
				_sounds.ask(HEARD, [&"maudpie"])
			elif not MODELS.any(func(id: StringName) -> bool: return ReaderScript.status("res://assets/models/games/%s.glb" % id) == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
				_lay()
		return
	if not inside:
		if state != OFF:
			_stop()
		if maud != null and is_instance_valid(maud):
			maud.queue_free()
		maud = null
		if not ball.visible or ball.global_position.distance_to(_w(START)) > 6.0:
			_rest()
		return
	# (However it ends: she is not left like that.)
	if flat > 0.0 and not Cinematic.is_playing():
		_be_flat(minf(delta, 0.05))
	if state == OFF:
		ball.visible = open() and _halves.is_empty()
		# (Her body is put together while you walk up to it, not in the frame you push.)
		if maud == null and ball.visible and _l().distance_to(START) < 22.0 and PiecePace.may():
			var from := Time.get_ticks_usec()
			_want_maud()
			PiecePace.took(from, _want_maud)
		return
	if state == ROLLS and not Cinematic.is_playing() and not bool(tale.get("_busy")):
		var her := s_of(_l())
		_lens_before(minf(delta, 0.05), her, her - _s)
	if state == ROLLS and not Cinematic.is_playing() and not bool(tale.get("_busy")):
		_roll(minf(delta, 0.05))


func _roll(delta: float) -> void:
	t += delta
	var q := _l()
	var her := s_of(q)
	var lead := her - _s
	# As fast as you can, whatever that is today.
	_top = clampf(maxf(_top, Vector2(player.velocity.x, player.velocity.z).length()), TuningScript.f(&"player.run_speed"), 11.0)
	var run := _top
	var her_z := along(her).y
	# Faster than you, but for the corners; and it does not let you get out of sight of it.
	var here := along(_s)
	var bend := absf((along(_s + 5.0) - here).angle_to(here - along(_s - 3.0)))
	var want := run * (1.4 if lead > 13.0 else 1.1 if lead > 7.0 else 0.98)
	# Where you see it, it comes up to four meters and a half; and is back at six and a half when the lens is behind you again.
	if _front_k > 0.0:
		if her_z > BEFORE.y + 4.0:
			want = maxf(want, run * 1.35) if lead > 4.6 else want
		elif lead < 6.6:
			want = run * 0.6
	want *= 1.0 - 0.34 * clampf(bend / 0.9, 0.0, 1.0)
	if passed:
		want = run * 1.7
	speed = move_toward(speed, want, delta * 7.0)
	_s = minf(_s + speed * delta, _long)
	# In the rooms it leans after you, as far as there is floor.
	var at := along(_s)
	var dir := (along(_s + 0.8) - along(_s - 0.8)).normalized()
	var across := Vector2(-dir.y, dir.x)
	var wide := 0.0
	if float(caves.call("gap", at.x, at.y)) < 0.01 and (at.y > 103.0 and at.y < 127.0 or at.y > 150.0 and at.y < 172.0 and at.x > 0.0):
		wide = 3.4
	var off := clampf((q - at).dot(across), -wide, wide) if lead > 0.0 and lead < 12.0 and not passed else 0.0
	_side = move_toward(_side, off, delta * 2.2)
	var on := at + across * _side
	var up := 0.0
	if twist == LOW and not passed:
		var was := _air
		_air = fposmod(_s / HOP_LONG, 1.0)
		up = 4.0 * HOP * _air * (1.0 - _air)
		if _air < was:
			_lands(on)
	var w := _w(on, R * 0.94 + up)
	var moved := w - ball.global_position
	ball.global_position = w
	_turn(Vector3(moved.x, 0, moved.z).normalized(), Vector2(moved.x, moved.z).length())
	if _noise != null:
		_noise.global_position = w
		_noise.volume_db = 4.0 if up < 0.6 else -9.0
		_noise.pitch_scale = clampf(0.72 + speed * 0.05, 0.7, 1.3)
	_shook -= delta
	var far_ := player.global_position.distance_to(w)
	if _shook <= 0.0 and up < 0.5:
		_shook = 0.16
		_kick(clampf(0.16 - far_ * 0.009, 0.0, 0.14))
		# What it shakes out of the roof comes down in front of you.
		if far_ < 22.0 and randf() < 0.45:
			var v := player.velocity
			burst(&"puff", player.global_position + Vector3(v.x, 0, v.z) * randf_range(0.3, 0.9) + Vector3(randf_range(-2, 2), 3.4, randf_range(-2, 2)), Color(0.62, 0.6, 0.7), 2, 0.5, -3.0, 0.8, 0.4)
	_felt(delta, on, up, lead)
	# (With the lens in it there is a gray sieve over everything. Its shadow says enough.)
	var own := get_viewport().get_camera_3d()
	ball.visible = own == null or own.global_position.distance_to(w) > R + 0.5
	if twist == TWO:
		_little(delta, q, lead)
	top_line("%.1f" % t)
	if flat <= 0.0 and not passed and lead < R * 0.72 and lead > -R and up < 1.0 and player.global_position.distance_to(w) < R + 0.75:
		_over_you()
	elif flat <= 0.0 and not passed and lead < -3.0:
		# (You stood aside, or fell: it has gone on without you.)
		passed = true
		if not _said.has("by"):
			_said["by"] = true
			say(player, "After you.", 2.0, 1.4)
	if _s >= _long - 0.05:
		_arrives()


## What you have of it while it is behind you. Its shadow over you and on before you, longer and darker the nearer it is; the pebbles
## of the floor hop; crystals by the way shiver and go to bits as it comes by; its dust overtakes you; and with it at your tail the
## lens trembles and opens a little.
func _felt(delta: float, on: Vector2, up: float, lead: float) -> void:
	var near := 0.0 if passed or lead < -1.0 else 1.0 - smoothstep(3.0, 15.0, lead)
	var from := _w(on, 0.0)
	var to := _w(along(_s + maxf(lead, 0.0) + 2.5 + 4.0 * near), 0.0)
	var d := to - from
	_shadow.visible = near > 0.0 and d.length() > 1.0
	if _shadow.visible:
		var side := d.cross(Vector3.UP).normalized()
		_shadow.global_transform = Transform3D(Basis(side, side.cross(d.normalized()).normalized() * -1.0, d.normalized()).orthonormalized(), (from + to) * 0.5 + Vector3(0, 0.9, 0))
		_shadow.size = Vector3(R * (2.0 + 1.2 * near), 4.6, d.length() * 1.25)
		_shadow.albedo_mix = (0.45 + 0.35 * near) * (1.0 - 0.5 * clampf(up / HOP, 0.0, 1.0))
	# Pebbles: there before you come to them, and up and down more the nearer it is.
	var her := _s + lead
	for i in _pebbles.size():
		var g := _pebbles[i]
		if float(g.s) < her - 7.0 or float(g.s) > her + 24.0:
			g.s = her + randf_range(9.0, 17.0)
			var a := along(g.s)
			var dir := (along(float(g.s) + 0.8) - along(float(g.s) - 0.8)).normalized()
			g.at = _w(a + Vector2(-dir.y, dir.x) * randf_range(-2.4, 2.4), 0.04)
			g.k = 0.0
		g.k = minf(1.0, float(g.k) + delta * 3.0)
		var n := g.n as Node3D
		n.scale = Vector3.ONE * float(g.r) * float(g.k)
		n.global_position = (g.at as Vector3) + Vector3(0, absf(sin(t * 11.0 + i * 2.1)) * (0.05 + 0.42 * near), 0)
		n.rotation = Vector3(t * 5.0 * near + i, i, 0)
	for c in _glassy:
		if c.gone:
			continue
		var off := float(c.s) - _s
		var n := c.n as Node3D
		if off < 0.6:
			c.gone = true
			n.visible = false
			burst(&"star", n.global_position + Vector3(0, 0.8, 0), c.color, 7, 2.6, 2.2, 0.8, 0.45)
			burst(&"puff", n.global_position + Vector3(0, 0.3, 0), Color(0.72, 0.68, 0.85), 3, 1.6, 0.8, 0.7, 0.7)
			snd("wild/split", n.global_position, -7.0, randf_range(1.5, 1.9))
		elif off < 9.0:
			var k := 1.0 - off / 9.0
			n.rotation.x = sin(t * 47.0 + float(c.s)) * 0.13 * k
			n.rotation.z = sin(t * 39.0 + float(c.s) * 2.0) * 0.13 * k
	_dusty -= delta
	if near > 0.15 and _dusty <= 0.0:
		_dusty = lerpf(0.26, 0.10, near)
		_dust_by()
	var close := 0.0 if passed or lead < -1.0 else 1.0 - smoothstep(R + 1.2, R + 3.0, lead)
	if close > 0.0:
		_kick(delta * (1.5 + 1.0 * close))
	_widen(6.0 * close, delta)


## A puff from behind you, low, by one side or the other, and on ahead.
func _dust_by() -> void:
	var her := s_of(_l())
	var d := (along(her + 1.0) - along(her - 1.0)).normalized()
	var side := Vector2(-d.y, d.x) * (1.0 if randf() < 0.5 else -1.0) * randf_range(0.8, 1.7)
	var n := Sprite3D.new()
	n.texture = GroundCueScript.picture(&"puff")
	n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	n.shaded = false
	n.modulate = Color(0.74, 0.70, 0.82, 0.0)
	n.pixel_size = randf_range(0.5, 0.95) / float(GroundCueScript.SIZE)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	var from := _w(along(her - 2.6) + side, randf_range(0.2, 0.6))
	var to := _w(along(her + 11.0) + side * 1.3, randf_range(0.6, 1.3))
	n.global_position = from
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "global_position", to, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "modulate:a", 0.55, 0.2)
	tw.tween_property(n, "modulate:a", 0.0, 0.6).set_delay(0.4)
	tw.chain().tween_callback(n.queue_free)


## (The rig takes any other hand's fov for a new one of its own: it is told.)
func _widen(to: float, delta: float) -> void:
	var r_: Object = ranch.get("_rig")
	if r_ == null:
		return
	var cam := r_.call("get_camera") as Camera3D
	var was := _wide
	_wide = to if delta <= 0.0 else lerpf(_wide, to, 1.0 - exp(-3.5 * delta))
	if absf(_wide) < 0.01 and to == 0.0:
		_wide = 0.0
	if cam != null and _wide != was:
		cam.fov += _wide - was
		r_.set("_fov_written", cam.fov)


## Stones and crystals for one run of it, two to a frame while the film shows something else.
func _strew() -> void:
	for i in 12:
		var n := GameProps.make(&"cv_geode")
		add_child(small(n, 26.0))
		n.scale = Vector3.ONE * 0.001
		n.global_position = _w(START, -2.0)
		_pebbles.append({"n": n, "s": -99.0, "r": randf_range(0.05, 0.11), "at": n.global_position, "k": 0.0})
		if i % 2 == 1:
			await get_tree().process_frame
			if state == OFF:
				return
	for i in GLASSY.size():
		var g := GLASSY[i]
		var q := along(g.x)
		var d := (along(g.x + 0.8) - along(g.x - 0.8)).normalized()
		var n := GameProps.make([&"cv_shard_a", &"cv_shard_c"][i % 2])
		var on := Node3D.new()
		add_child(on)
		on.add_child(small(n, 60.0))
		on.global_position = _w(q + Vector2(-d.y, d.x) * g.y, -0.08)
		n.rotation.y = i * 1.9
		n.scale = Vector3.ONE * (0.75 + 0.15 * (i % 3))
		_glassy.append({"n": on, "s": g.x, "gone": false, "color": [Color(0.62, 0.95, 1.0), Color(1.0, 0.70, 0.95), Color(0.80, 0.72, 1.0)][i % 3]})
		await get_tree().process_frame
		if state == OFF:
			return


func _unstrew() -> void:
	for g: Dictionary in _pebbles + _glassy:
		if is_instance_valid(g.n):
			(g.n as Node3D).queue_free()
	_pebbles.clear()
	_glassy.clear()


# --- the lens before you -------------------------------------------------------------------------------------------

## Down the long room the lens goes before you and looks back: you, and it. `forward` stays along the way all through (the player asks
## the camera for it). Left and right would be turned over: they fade to a fifth and come back with the lens. Your own rig runs on behind you the
## whole time, and it is given back looking down the way.
func _lens_before(delta: float, her: float, lead: float) -> void:
	var z := along(her).y
	var on := state == ROLLS and not passed and flat <= 0.0 and lead > 0.0 and lead < 16.0 and z < BEFORE.x and z > BEFORE.y
	if not on and _front_k <= 0.0:
		return
	var r_ := ranch.get("_rig") as Node3D
	var own := r_.call("get_camera") as Camera3D if r_ != null else null
	if own == null:
		return
	if _front_k <= 0.0:
		if not own.current:
			return
		if _front == null:
			_front = Camera3D.new()
			add_child(_front)
		_front.environment = own.environment
		_front.attributes = own.attributes
		_front.cull_mask = own.cull_mask
		_front.near = own.near
		_front.far = own.far
		var w0: Vector3 = _w(along(her)) - _w(along(her - 1.0))
		w0.y = 0.0
		var cross := w0.normalized().cross(Vector3.UP)
		_front_side = 1.0 if _clear_to(cross * 4.0) >= _clear_to(cross * -4.0) else -1.0
		_front.global_transform = own.global_transform
		_front.fov = own.fov
		_front.make_current()
	_front_k = move_toward(_front_k, 1.0 if on else 0.0, delta / TURN)
	if _front_k <= 0.0:
		_give_back()
		return
	var way := _w(along(her + 5.0)) - _w(along(her - 1.0))
	way.y = 0.0
	way = way.normalized()
	# Forward is to where the way is, six meters on.
	var ahead := _w(along(her + 6.0)) - player.global_position
	ahead.y = 0.0
	_front.set_meta(&"forward", ahead.normalized() if ahead.length() > 1.0 else way)
	# (Left and right are the wrong way round in this picture: they hardly count, and forward finds the way.)
	_front.set_meta(&"sideways", lerpf(1.0, 0.2, clampf(_front_k * 2.0, 0.0, 1.0)))
	r_.rotation.y = lerp_angle(r_.rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-5.0 * delta))
	var pivot := player.global_position + Vector3(0, 1.25, 0)
	var k := smoothstep(0.0, 1.0, _front_k)
	var own_off := own.global_position - pivot
	var a0 := atan2(own_off.x, own_off.z)
	# (A little to one side: she is not before it.)
	var a1 := atan2(way.x, way.z) - 0.36 * _front_side
	var turn := wrapf(a1 - a0, -PI, PI)
	# The side with more room, whichever way round is shorter.
	if absf(turn) > PI * 0.6:
		var s0 := way.cross(Vector3.UP) * _front_side
		var by := Vector3(sin(a0 + turn * 0.5), 0, cos(a0 + turn * 0.5))
		if by.dot(s0) < 0.0:
			turn -= TAU * signf(turn)
	var a := a0 + turn * k
	var flat0 := Vector2(own_off.x, own_off.z).length()
	var off := Vector3(sin(a) * lerpf(flat0, 3.5, k), lerpf(own_off.y, -0.25, k), cos(a) * lerpf(flat0, 3.5, k))
	off *= _clear_to(off)
	var at := pivot + off
	# Between the two of you, a little over your head.
	var see := pivot - way * 1.6 * k + Vector3(0, 0.45 * k, 0)
	var looks := Basis.looking_at(see - at, Vector3.UP).get_rotation_quaternion()
	var own_looks := Basis.looking_at(pivot - own.global_position, Vector3.UP).get_rotation_quaternion()
	var rest := own_looks.inverse() * own.global_transform.basis.get_rotation_quaternion()
	_front.global_transform = Transform3D(Basis(looks * rest.slerp(Quaternion.IDENTITY, k)), at)
	_front.fov = lerpf(own.fov, 60.0 + _wide, k)
	_front.h_offset = own.h_offset
	_front.v_offset = own.v_offset


## How much of the way out from over her back there is nothing in, 0.25 to 1.
func _clear_to(off: Vector3) -> float:
	var from := player.global_position + Vector3(0, 1.25, 0)
	var ray := PhysicsRayQueryParameters3D.create(from, from + off + off.normalized() * 0.4, CollisionLayers.TERRAIN)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return 1.0
	return clampf((from.distance_to(hit.position) - 0.4) / maxf(0.1, off.length()), 0.25, 1.0)


func _give_back() -> void:
	_front_k = 0.0
	if _front == null or not _front.current:
		return
	var r_: Object = ranch.get("_rig")
	var own := r_.call("get_camera") as Camera3D if r_ != null else null
	if own != null:
		own.make_current()


## A hop comes to its end.
func _lands(on: Vector2) -> void:
	var w := _w(on)
	snd("wild/thud", w, 5.0, randf_range(0.9, 1.05))
	burst(&"puff", w, Color(0.6, 0.58, 0.66), 7, 2.6, 0.5, 0.6, 0.6)
	_kick(clampf(0.5 - 0.025 * player.global_position.distance_to(w), 0.05, 0.42))


## The small one is in a hurry. It hops from side to side behind the big one, and goes for your heels in the rooms.
func _little(delta: float, q: Vector2, lead: float) -> void:
	_little_s = minf(_little_s + speed * delta * (1.22 if _little_s < _s + minf(4.5, lead * 0.55) else 0.95), _long - 1.0)
	var at := along(_little_s)
	var dir := (along(_little_s + 0.6) - along(_little_s - 0.6)).normalized()
	var over := float(caves.call("gap", at.x, at.y)) < 0.01
	at += Vector2(-dir.y, dir.x) * (1.55 if over else 0.6) * sin(_little_s * 0.55)
	var up := 1.15 * absf(sin(_little_s * 0.8))
	var w := _w(at, SMALL_R * 0.94 + up)
	var moved := w - little.global_position
	little.global_position = w
	_turn(Vector3(moved.x, 0, moved.z).normalized(), Vector2(moved.x, moved.z).length(), little, SMALL_R)
	if up < 0.1 and _warned <= 0.0:
		_warned = 0.25
		snd("caves/stone", w, -2.0, 1.3)
	_warned -= delta
	if not passed and flat <= 0.0 and up < 0.9 and player.is_on_floor() and w.distance_to(player.global_position + Vector3(0, 0.6, 0)) < SMALL_R + 0.5 and not _said.has("trip%d" % int(t / 2.5)):
		_said["trip%d" % int(t / 2.5)] = true
		player.call("stumble", 0.7)
		snd("strays/knock", w, 2.0)


## It goes over you. You are a picture of a pony on the floor, and then you are not.
func _over_you() -> void:
	passed = true
	flat = 1.5
	snd("strays/pat", player.global_position, 6.0, 0.5)
	snd("wild/thud", player.global_position, 2.0)
	_kick(0.6)
	player.velocity = Vector3.ZERO


func _be_flat(delta: float) -> void:
	flat -= delta
	var v := player.get("visuals") as Node3D
	if v == null:
		return
	player.velocity = Vector3.ZERO
	player.call("carry_to", player.global_position)
	var k := 0.06 if flat > 0.42 else 0.06 + 0.94 * _spring(1.0 - flat / 0.42)
	v.scale = Vector3(1.0 + 0.45 * (1.0 - k), k, 1.0 + 0.45 * (1.0 - k))
	if flat <= 0.42 and not _said.has("up"):
		_said["up"] = true
		snd("strays/pop", player.global_position, 4.0)
	if flat <= 0.0:
		v.scale = Vector3.ONE
		player.call("let_go")
		say(player, "I think it's stopped.", 2.2, 1.4)


static func _spring(k: float) -> float:
	return clampf(1.0 - cos(k * PI * 2.5) * (1.0 - k), 0.0, 1.4)


# --- where it stops ------------------------------------------------------------------------------------------------

func _want_maud() -> void:
	if maud != null and is_instance_valid(maud) or sent(MAUD):
		return
	if not StageActor.may_stand(MAUD):
		# (Her body is being put together: _arrives() asks once more.)
		return
	maud = StageActor.spawn(self, MAUD, _w(HER, 0.05))
	maud.only_one(false)
	maud.face(_w(HER + Vector2(0, 6.0), 1.0))
	maud.visible = state != OFF


## She puts up a hoof. Or nopony does, and it stops there all the same.
func _arrives() -> void:
	_shadow.visible = false
	ball.visible = true
	_give_back()
	_widen(0.0, 0.0)
	state = DONE
	_hum(false)
	top_line("")
	tale.set("tune", &"")
	_want_maud()
	var here := maud != null and is_instance_valid(maud)
	var b := _w(STOPS, R * 0.94)
	ball.global_position = b
	_kick(0.45 if here else 0.0)
	if here:
		snd("wild/thud", b, 6.0)
	burst(&"puff", _w(STOPS), Color(0.62, 0.6, 0.68), 12 if here else 2, 2.6, 0.7, 0.9, 0.7)
	little.visible = false
	var near_you := player.global_position.distance_to(b) < 26.0 and flat <= 0.0
	if near_you and player.is_on_floor():
		await _the_end(b, here)
	else:
		_open_up(b, here, 1.2)
	_pay_up()


func _the_end(b: Vector3, here: bool) -> void:
	var m := _w(HER, 0.05)
	var inward := (b - m).normalized()
	var side := inward.cross(Vector3.UP)
	var up := Vector3.UP
	# You are behind her, or beside her: out of the picture's way.
	var yours := _w(HER + Vector2(2.6, -2.2), 0.05)
	ranch.call("_place_player", yours, atan2(-inward.x, -inward.z))
	var shots: Array = [
		# (From between two of the pit props, not from behind one.)
		# One hoof, or one pebble; and a rock twice as high as either.
		{"from": m + inward * 0.9 + side * 4.0 + up * 1.2, "to": m + inward * 0.95 + side * 3.7 + up * 1.2, "look": (m + b) * 0.5 + up * 0.8, "time": 2.7 if here else 4.2, "fov": 56.0, "with_you": true,
			"call": func() -> void:
				if here:
					var tw := Cinematic.cue(self)
					tw.tween_interval(1.7)
					tw.tween_callback(func() -> void: say(maud, "It's a geode.", 2.6))},
	]
	if here:
		shots.append({"from": m + side * 0.4 + up * 1.7 - inward * 0.6, "to": m + side * 0.3 + up * 1.6 - inward * 0.2, "look": b + up * 0.1, "time": 3.0, "fov": 50.0,
			"call": func() -> void: _open_up(b, true, 0.7)})
	else:
		_pebble()
		# It does not open. There was somepony who would have liked it.
		shots.append({"from": _w(HER + Vector2(0.9, -0.9), 0.35), "look": _w(HER, 0.16), "look_to": b, "time": 3.4, "fov": 40.0, "dof": "look"})
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})


var _boulder: Node3D
## The one she carried about with her. Its name is on nothing.
func _pebble() -> void:
	if _boulder == null or not is_instance_valid(_boulder):
		_boulder = GameProps.make(&"cv_geode")
		add_child(_boulder)
		_boulder.scale = Vector3.ONE * 0.085
		_boulder.global_position = _w(HER, 0.07)


var _halves: Array[Node3D] = []
func _open_up(b: Vector3, here: bool, wait: float) -> void:
	if not here:
		_pebble()
		return
	var tw := create_tween()
	tw.tween_interval(wait)
	tw.tween_callback(func() -> void:
		if not ball.visible:
			return
		ball.visible = false
		snd("wild/split", b, 6.0)
		_kick(0.2)
		for k in 2:
			var n := GameProps.make(&"cv_geode_half")
			add_child(n)
			_halves.append(n)
			n.global_position = b
			var s := -1.0 if k == 0 else 1.0
			# Cut side to cut side; and then each falls away from the other and leans back, open to whoever stands there.
			var across: Vector3 = (caves.get_script() as Script).call("dir_to_world", Vector3(s, 0, 0))
			var out: Vector3 = (caves.get_script() as Script).call("dir_to_world", Vector3(-0.28 * s, 0.62, -0.75))
			var shut := Quaternion(Vector3.UP, -across)
			var opened := Quaternion(Vector3.UP, out.normalized())
			n.quaternion = shut
			n.scale = Vector3.ONE * R
			var fall := n.create_tween()
			fall.tween_method(func(u: float) -> void:
				n.global_position = b + across * 2.05 * u + Vector3(0, R * 0.05 * u, 0)
				n.basis = Basis(shut.slerp(opened, clampf(u, 0.0, 1.0))).scaled(Vector3.ONE * R), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		for k in 5:
			burst(&"star", b + Vector3(0, 0.4, 0), [Color(0.8, 0.6, 1.0), Color(0.5, 0.95, 0.9), Color(1.0, 0.7, 0.9)][k % 3], 4, 2.4, 2.0, 1.2, 0.5))


func _pay_up() -> void:
	if state != DONE:
		return
	state = OFF
	var ahead := not passed
	var bits := DayPay.take(_val, _keep, "caves_roll", _day_of, worth(ahead), AGAIN)
	ranch.get("_economy").call("grant", bits)
	var best := int(_val("caves_roll_best", 0))
	var tenths := int(t * 10.0)
	var words := "%.1f s" % t if ahead else "It got here first"
	if ahead and (best == 0 or tenths < best):
		_keep("caves_roll_best", tenths)
		words += "  Best yet!" if best > 0 else ""
	ranch.call("_toast", "%s  +%d bits" % [words, bits])
	snd("gorge/cheer" if ahead and not sent(MAUD) else "strays/pop", player.global_position, 0.0)
	# It lies there till you are not looking; and there is another behind the heart. There is always another.
	var tw := create_tween()
	tw.tween_interval(45.0)
	tw.tween_callback(func() -> void:
		if state == OFF:
			_clear()
			_rest())


func _clear() -> void:
	_unstrew()
	_give_back()
	_widen(0.0, 0.0)
	for h in _halves:
		if is_instance_valid(h):
			h.queue_free()
	_halves.clear()
	if is_instance_valid(_boulder):
		_boulder.queue_free()
	_boulder = null
	if maud != null and is_instance_valid(maud):
		maud.queue_free()
	maud = null


## Let go of all of it: she has walked out, or been taken out.
func _stop() -> void:
	if state == OFF:
		return
	state = OFF
	_hum(false)
	top_line("")
	tale.set("tune", &"")
	little.visible = false
	if flat > 0.0:
		flat = 0.0
		(player.get("visuals") as Node3D).scale = Vector3.ONE
		player.call("let_go")
	_clear()
	_rest()
