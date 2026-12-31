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
const HOP_LONG := 9.0

enum { OFF, THINKS, ROLLS, DONE }
enum { ONE, TWO, LOW }

var tale: Node3D
var caves: Node3D
var state := OFF
var twist := ONE
var ball: Node3D
var little: Node3D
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
	ball.scale = Vector3.ONE * R
	little = small(GameProps.make(&"cv_geode"), 70.0)
	add_child(little)
	little.scale = Vector3.ONE * SMALL_R
	little.visible = false
	_rest()
	_laid = true


func _rest() -> void:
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
	_want_maud()
	if maud != null and is_instance_valid(maud):
		maud.visible = true
	var p := player.global_position
	var b := ball.global_position
	var to := b - p
	to.y = 0.0
	to = to.normalized() if to.length() > 0.1 else Vector3(0, 0, 1)
	var side := to.cross(Vector3.UP)
	var out := _w(along(9.0), 0.1)
	var way := out - p
	var shots: Array = [
		{"from": p - to * 2.6 + side * 3.4 + Vector3(0, 1.5, 0), "look": (p + b) * 0.5 + Vector3(0, 0.9, 0), "time": 3.6, "fov": 52.0, "with_you": true,
			"call": func() -> void:
				player.call("play_once", &"buck")
				snd("strays/slam", b, 0.0, 0.8)
				var tw := Cinematic.cue(self)
				tw.tween_interval(1.7)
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
		_roll(minf(delta, 0.05))


func _roll(delta: float) -> void:
	t += delta
	var q := _l()
	var her := s_of(q)
	var lead := her - _s
	# As fast as you can, whatever that is today.
	_top = clampf(maxf(_top, Vector2(player.velocity.x, player.velocity.z).length()), TuningScript.f(&"player.run_speed"), 11.0)
	var run := _top
	# Faster than you, but for the corners; and it does not let you get out of sight of it.
	var here := along(_s)
	var bend := absf((along(_s + 5.0) - here).angle_to(here - along(_s - 3.0)))
	var want := run * (1.4 if lead > 13.0 else 1.1 if lead > 7.0 else 0.98)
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
		# One hoof, or one pebble; and a rock twice as high as either.
		{"from": m - inward * 1.5 + side * 3.6 + up * 1.2, "to": m - inward * 1.2 + side * 3.2 + up * 1.2, "look": (m + b) * 0.5 + up * 0.8, "time": 2.7 if here else 4.2, "fov": 52.0, "with_you": true,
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
