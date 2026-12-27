extends Node3D
## THE SHOW (world/vegas_story.gd): Flam's star has walked out, so you are on. Seen from the front row: swing, let go when
## the next bar is lit, catch it. Then through a ring of fire with your legs tucked, then with the Flying Prairinos on you,
## who can not agree what they are; and last a dive into a tank that is being wheeled away.

signal over(won: bool)

const GameProps := preload("res://world/game_props.gd")
const KeysScript := preload("res://world/vegas_keys.gd")
const Folk := preload("res://world/gala_folk.gd")

const PIVOT := 15.0
const ROPE := 5.5
const WIDE := 0.86
## Out from the stage's front.
const DEEP := -6.4
const BARS: Array[float] = [-60.6, -52.4, -44.2, -36.0]
const PERCH := -67.6
const PERCH_TOP := 8.8
const TANK_TOP := 4.6
const TANK_R := 1.75
const G := 11.0
## How long a jump from bar to bar takes.
const FLIGHT := 0.62

var s: Node3D
var place: Node3D
var on := false
## "perch", "swing", "fly", "fall", "dive", "done"
var phase := ""
## The bar you hang from, or came from.
var bar := 0
var falls := 0
var _t := 0.0
var _clock := 0.0
var _x := PERCH
var _from := Vector3.ZERO
var _vel := Vector3.ZERO
var _to := Vector3.ZERO
var _caught := false
var _tucked := false
var _spin := 0.0
var _bars: Array[Node3D] = []
var _tank: Node3D
var _hoop: Node3D
var _mark: MeshInstance3D
var _dogs: Array[Node3D] = []
var _on_you := 0
var _keys: CanvasLayer
var _eye := Vector3.ZERO
var _mat: Node3D
var flam: StageActor
var pusher: StageActor


func setup(story: Node3D) -> void:
	name = "Show"
	s = story
	place = s.get("place")


## On the line it all happens along.
func p(x: float, y: float) -> Vector3:
	return (place.get("O") as Vector3) + Vector3(x, y, float(place.get("STAGE_Z")) + DEEP)


## How far over a bar is, and how fast it goes. They all keep one time, each out of step with the last: the first is there
## to be caught for nearly a second of every swing, the next for half of one, the last for a third.
const BEAT := 2.8
const STEP: Array[float] = [0.0, 0.9, 1.2, 1.95]


static func angle(i: int, t: float) -> float:
	return WIDE * sin(TAU * t / BEAT + STEP[i] * PI)


static func pace(i: int, t: float) -> float:
	return WIDE * TAU / BEAT * cos(TAU * t / BEAT + STEP[i] * PI)


static func bar_at(i: int, t: float) -> Vector2:
	var a := angle(i, t)
	return Vector2(BARS[i] + ROPE * sin(a), PIVOT - ROPE * cos(a))


## Let go now, and is the next one there to be caught? 0 not at all, 1 right into your hooves.
static func reach(i: int, t: float) -> float:
	if i + 1 >= BARS.size():
		return 0.0
	var a := bar_at(i, t)
	var b := bar_at(i + 1, t + FLIGHT)
	var gap := b - a
	if gap.x < 0.2 or pace(i, t) < -0.9:
		return 0.0
	return clampf((4.6 - gap.length()) / 1.6, 0.0, 1.0)


func begin(flam_: StageActor, pusher_: StageActor) -> void:
	flam = flam_
	pusher = pusher_
	on = true
	for i in BARS.size():
		var b := GameProps.make_vegas(&"vg_trapeze")
		add_child(b)
		b.global_position = p(BARS[i], PIVOT)
		_bars.append(b)
	var perch := GameProps.make_vegas(&"vg_perch")
	add_child(perch)
	perch.name = "Perch"
	perch.global_position = p(PERCH, 1.2)
	_tank = GameProps.make_vegas(&"vg_tank")
	add_child(_tank)
	_hoop = GameProps.make_vegas(&"vg_hoop")
	add_child(_hoop)
	_hoop.scale = Vector3.ONE * 0.82
	_mat = GameProps.make(&"tw_mattress")
	add_child(_mat)
	_mat.visible = false
	_mark = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.72
	ring.outer_radius = 0.95
	ring.rings = 32
	ring.ring_segments = 8
	_mark.mesh = ring
	_mark.material_override = GameProps.vegas_bulbs().duplicate()
	_mark.material_override = _lit(Color("fff0b0"))
	add_child(_mark)
	for i in 3:
		var d := GameProps.make_vegas(&"vg_pdog")
		add_child(d)
		d.scale = Vector3.ONE * 1.35
		_dogs.append(d)
	_keys = KeysScript.new()
	add_child(_keys)
	s.call("hold_you", true)
	s.call("play", "galop", -7.0)
	_reset(0)


static func _lit(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


## Up again where you fell from; the first time on the perch.
func _reset(at_bar: int) -> void:
	bar = at_bar
	_t = 0.0
	_spin = 0.0
	_mat.visible = false
	_tucked = false
	if at_bar == 0:
		phase = "perch"
		_keys.call("show_keys", [[&"jump", "grab the bar"]])
	else:
		_hang(at_bar)
	_eye = _eye_at()


func _hang(i: int) -> void:
	bar = i
	phase = "swing"
	_t = 0.0
	s.call("your_clip", &"idle")
	s.call("snd", "grab", player_at(), 0.0)
	if i == 2:
		_all_aboard()
	if i == BARS.size() - 1:
		_keys.call("show_keys", [[&"jump", "dive"]])
	else:
		_keys.call("show_keys", [[&"jump", "let go"]])


func player_at() -> Vector3:
	return (s.get("player") as Node3D).global_position


func _process(delta: float) -> void:
	if not on or Cinematic.is_playing():
		return
	delta = minf(delta, 0.05)
	# In the fire's ring there is time to think.
	var slow := 0.34 if phase == "fly" and bar == 1 and not _tucked and _near_fire() else 1.0
	delta *= slow
	_t += delta
	_clock += delta
	_things()
	match phase:
		"perch":
			_perch()
		"swing":
			_swing()
		"fly":
			_fly()
		"dive":
			_dive(delta)
		"fall":
			_fall(delta)
	_look(delta)


func _things() -> void:
	for i in BARS.size():
		_bars[i].rotation.z = angle(i, _clock)
		var glow := _bars[i].find_child("Glow", true, false) as Node3D
		var lit := phase == "swing" and i == bar + 1 and _can() or phase == "perch" and i == 0 and _perch_can()
		glow.visible = lit
		glow.scale = Vector3.ONE * (1.6 + 0.2 * sin(_clock * 20.0))
		glow.rotation.y = PI * 0.5
	_hoop.global_position = p((BARS[1] + BARS[2]) * 0.5, 9.0)
	_hoop.rotation.x = _clock * 2.0
	_tank.global_position = p(tank_x(_clock), 1.2)
	for i in _dogs.size():
		var d := _dogs[i]
		if i < _on_you:
			continue
		d.global_position = p(-39.5 + i * 0.95, 1.2 + 0.25 * absf(sin(_clock * 6.0 + i)))
		d.rotation.y = 0.0


## Somepony is wheeling it away; she has second thoughts.
static func tank_x(t: float) -> float:
	return -30.4 + 2.5 * sin(t * 0.85)


func _easy() -> float:
	return minf(0.12 * falls, 0.4)


func _can() -> bool:
	return bar + 1 < BARS.size() and reach(bar, _clock) > 0.12 - _easy() * 0.3 and reach(bar, _clock) > 0.0


func _perch_can() -> bool:
	return bar_at(0, _clock + 0.4).x < BARS[0] - 2.6


func _perch() -> void:
	_stand(p(PERCH, PERCH_TOP), 0.0)
	_keys.call("hot", &"jump", _perch_can())
	if _t > 0.3 and s.call("pressed", &"jump"):
		_from = p(PERCH, PERCH_TOP) + Vector3(0, 1.6, 0)
		bar = -1
		_caught = _perch_can()
		_leap(0)


func _leap(to: int) -> void:
	phase = "fly"
	_t = 0.0
	_tucked = false
	_keys.call("show_keys", [[&"move_back", "tuck your legs"]] if to == 2 and _caught else [])
	s.call("snd", "swoop", player_at(), -3.0)
	if not _caught:
		phase = "fall"
		_vel = Vector3(5.2, 2.2, 0) if to == 0 else Vector3(ROPE * pace(bar, _clock) * cos(angle(bar, _clock)), maxf(1.5, ROPE * pace(bar, _clock) * sin(angle(bar, _clock))), 0)
		s.call("snd", "gasp", p(BARS[1], 4.0), 0.0, 20.0)


func _swing() -> void:
	var a := bar_at(bar, _clock)
	_hold(p(a.x, a.y), angle(bar, _clock))
	if bar == BARS.size() - 1:
		_aim()
		return
	_keys.call("hot", &"jump", _can())
	if _t > 0.25 and s.call("pressed", &"jump"):
		_from = p(a.x, a.y)
		_caught = _can()
		_leap(bar + 1)


func _near_fire() -> bool:
	var k := _t / FLIGHT
	return k > 0.12 and k < 0.52


func _fly() -> void:
	var k := clampf(_t / FLIGHT, 0.0, 1.0)
	var b := bar_at(bar + 1, _clock)
	var at := _from.lerp(p(b.x, b.y), k) + Vector3(0, 0.9 * sin(PI * k), 0)
	if bar == 1 and not _tucked:
		if s.call("pressed", &"move_back") or s.call("pressed", &"interact"):
			_tucked = true
			_keys.call("show_keys", [])
			s.call("snd", "ding", at, 0.0)
		elif k > 0.55:
			# A singed tail, and down she goes.
			s.call("snd", "zap", at, 0.0)
			s.call("your_face", &"oh", 1.4)
			phase = "fall"
			_vel = Vector3(3.0, 1.0, 0)
			_from = at
			_caught = false
			return
	_spin = TAU * smoothstep(0.1, 0.9, k) if bar != 1 or _tucked else 0.0
	_hold(at, -0.3, _spin)
	if k >= 1.0:
		_spin = 0.0
		_hang(bar + 1)
		if bar == 2:
			s.call("snd", "claps", p(BARS[1], 3.0), -8.0, 20.0)


# --- the way down ------------------------------------------------------------------------------------------------------

## Where you would come down if you let go now.
func landing() -> float:
	var a := bar_at(bar, _clock)
	var v := _off()
	var y := a.y - 0.8
	var t := (v.y + sqrt(maxf(v.y * v.y + 2.0 * G * (y - TANK_TOP), 0.0))) / G
	return a.x + v.x * t


func _off() -> Vector2:
	var a := angle(bar, _clock)
	return Vector2(ROPE * pace(bar, _clock) * cos(a), ROPE * pace(bar, _clock) * sin(a)) * 0.62


func _over_it(x: float) -> bool:
	return absf(x - tank_x(_clock + 0.9)) < TANK_R + 0.7 + _easy() * 2.0


func _aim() -> void:
	var x := landing()
	_mark.visible = x > BARS[3] - 3.0
	_mark.global_position = p(clampf(x, -66.0, -26.4), TANK_TOP + 0.12)
	var good := _over_it(x)
	(_mark.material_override as StandardMaterial3D).albedo_color = Color("ffe04a") if good else Color("ff6a7a")
	_mark.scale = Vector3.ONE * (1.25 if good else 0.9)
	_keys.call("hot", &"jump", good)
	if _t > 0.8 and s.call("pressed", &"jump"):
		var a := bar_at(bar, _clock)
		_from = p(a.x, a.y - 0.8)
		var v := _off()
		_vel = Vector3(v.x, v.y, 0)
		phase = "dive"
		_t = 0.0
		_mark.visible = false
		_shake_off()
		_keys.call("show_keys", [[&"move_left", ""], [&"move_right", "steer"]])
		s.call("snd", "gasp", p(BARS[1], 4.0), 0.0, 20.0)


func _dive(delta: float) -> void:
	var steer := Input.get_axis(&"move_left", &"move_right")
	_vel.x += steer * 9.0 * delta
	_vel.y -= G * delta
	_from += _vel * delta
	_spin += 7.0 * delta
	_hold(_from + Vector3(0, 0.8, 0), 0.0, _spin)
	var mid := p(tank_x(_clock), TANK_TOP)
	if _from.y <= mid.y and absf(_from.x - mid.x) < TANK_R + 0.35 + _easy():
		_splash()
	elif _from.y < p(0, 1.9).y:
		_landed_badly()


func _splash() -> void:
	phase = "done"
	on = false
	_keys.call("show_keys", [])
	_drops(p(tank_x(_clock), TANK_TOP), 70, 9.0)
	s.call("snd", "splash", p(tank_x(_clock), TANK_TOP), 3.0, 20.0)
	over.emit(true)


## Water, for a while: over the front rows with it.
func _drops(at: Vector3, n: int, hard: float) -> void:
	var c := CPUParticles3D.new()
	c.emitting = false
	c.one_shot = true
	c.amount = n
	c.lifetime = 1.6
	c.explosiveness = 0.95
	c.direction = Vector3(0, 1.0, 0.55)
	c.spread = 38.0
	c.initial_velocity_min = hard * 0.45
	c.initial_velocity_max = hard
	c.gravity = Vector3(0, -12.0, 0)
	c.scale_amount_min = 0.5
	c.scale_amount_max = 1.5
	var ball := SphereMesh.new()
	ball.radius = 0.13
	ball.height = 0.26
	ball.radial_segments = 8
	ball.rings = 5
	c.mesh = ball
	c.material_override = _lit(Color("a8ecf4"))
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(c)
	c.global_position = at
	c.emitting = true
	c.finished.connect(c.queue_free)


## Down, onto what the Prairinos hold out under you; it is funny every time.
func _fall(delta: float) -> void:
	_vel.y -= G * delta
	_from += _vel * delta
	_from.x = clampf(_from.x, p(-68.0, 0).x, p(-28.0, 0).x)
	_spin += 5.0 * delta
	_mat.visible = true
	_mat.global_position = Vector3(_from.x, p(0, 1.75).y, _from.z)
	for i in 2:
		_dogs[i].global_position = _mat.global_position + Vector3(-1.1 + 2.2 * i, -0.55, 0.1)
	_hold(_from, 0.0, _spin)
	if _from.y < p(0, 2.7).y:
		_landed_badly()


func _landed_badly() -> void:
	falls += 1
	phase = "down"
	_t = 0.0
	_mark.visible = false
	_keys.call("show_keys", [])
	_stand(Vector3(_from.x, p(0, 2.05).y if _mat.visible else p(0, 1.2).y, _from.z), 0.0)
	s.call("snd", "crash", player_at(), -12.0, 9.0, 1.8)
	s.call("snd", "laugh", p(BARS[1], 3.0), -2.0, 20.0)
	s.call("your_face", &"dazed_goofy", 1.4)
	s.call("bark", flam, ["They love it! Again!", "That's a laugh! Now the other one!", "Do that twice nightly!", "Keep it in!"][mini(falls - 1, 3)], 1.8)
	s.call("after", 1.5, func() -> void:
		if on:
			_shake_off()
			_reset(maxi(bar, 0)))


# --- the Flying Prairinos --------------------------------------------------------------------------------------------------

func _all_aboard() -> void:
	if _on_you > 0:
		return
	for i in 3:
		var d := _dogs[i]
		var was := d.global_position
		var tw := create_tween()
		tw.tween_interval(0.25 * i)
		tw.tween_method(func(k: float) -> void: d.global_position = was.lerp(_dog_at(i), k) + Vector3(0, 3.0 * sin(PI * k), 0), 0.0, 1.0, 0.5)
		tw.tween_callback(func() -> void:
			if phase in ["swing", "fly"]:
				_on_you = i + 1
			s.call("snd", "pop", player_at(), 0.0, 9.0, 1.0 + 0.15 * i))
	s.call("bark", _dogs[1], "Pyramid!", 1.0)
	s.call("after", 1.1, func() -> void: s.call("bark", _dogs[2], "TOWER!", 1.6))


func _dog_at(i: int) -> Vector3:
	var v: Node3D = s.call("visuals")
	return v.global_transform * Vector3(0, 0.55 - 0.1 * i, 0.75 + 0.62 * i)


func _shake_off() -> void:
	_on_you = 0


# --- you, and the lens -----------------------------------------------------------------------------------------------------

## Hanging by the front hooves from there, legs after.
func _hold(at: Vector3, lean: float, spin := 0.0) -> void:
	var b := Basis(Vector3.UP, -PI * 0.5) * Basis(Vector3.RIGHT, 1.12 + spin * -1.0) if spin != 0.0 else Basis(Vector3.BACK, lean) * Basis(Vector3.UP, -PI * 0.5) * Basis(Vector3.RIGHT, 1.12)
	# Her front hooves are a long way under her nose.
	var hoof := Vector3(0, 0.95, -0.98) if spin == 0.0 else Vector3(0, 0.75, 0)
	s.call("carry", Transform3D(b, at - b * hoof))
	s.call("your_clip", &"idle")
	for i in _on_you:
		_dogs[i].global_position = _dog_at(i)
		_dogs[i].rotation.y = PI * 0.5


func _stand(at: Vector3, _lean: float) -> void:
	s.call("carry", Transform3D(Basis(Vector3.UP, -PI * 0.5), at))
	s.call("your_clip", &"idle")


func _eye_at() -> Vector3:
	var x := clampf(player_at().x + 3.0, p(-62.0, 0).x, p(-35.5, 0).x)
	return Vector3(x, p(0, 8.3).y, p(0, 0).z)


func _look(delta: float) -> void:
	_eye = _eye.lerp(_eye_at(), 1.0 - exp(-3.2 * delta))
	s.call("lens", _eye + Vector3(0, 0.9, 17.0), _eye, 47.0)


func end() -> void:
	on = false
	phase = ""
	for c in get_children():
		c.queue_free()
	_bars.clear()
	_dogs.clear()
	_on_you = 0
	s.call("hold_you", false)
