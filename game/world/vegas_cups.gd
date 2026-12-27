extends Node3D
## THREE HATS AND A PEA (world/vegas_story.gd): Flim's table. He cheats, a little more each time, and always where you can
## see it if you look: first he is only quick; then the pea hops, green, over his horn; then what is behind his boater
## changes places; and the last time it is under none of the three.

signal over(won: bool)

const GameProps := preload("res://world/game_props.gd")
const KeysScript := preload("res://world/vegas_keys.gd")
const GAP := 1.35
const COST := 5
## What he has lost you in one night, and then it is on the house.
const MOST := 25
const GREEN := Color("7dff8a")
## Each time: how many swaps, how long each, how many hops, does the boater come down, is it gone in the end.
const ROUNDS: Array[Dictionary] = [
	{"swaps": 4, "each": 0.56, "hops": 0, "boater": false, "gone": false},
	{"swaps": 5, "each": 0.44, "hops": 1, "boater": false, "gone": false},
	{"swaps": 6, "each": 0.40, "hops": 1, "boater": true, "gone": false},
	{"swaps": 7, "each": 0.34, "hops": 1, "boater": false, "gone": true},
]

var s: Node3D
var on := false
var round_ := 0
var paid := 0
## Which place the pea is under: 0 to 2, or 3, his own hat.
var pea := 1
var pick := 1
var phase := ""
var _t := 0.0
var _plan: Array = []
var _hats: Array[Node3D] = []
## Which hat stands in which place.
var _in: Array[int] = [0, 1, 2]
var _pea: Node3D
var _boater: Node3D
var _spark: Node3D
var _light: OmniLight3D
var _keys: CanvasLayer
var flim: StageActor


func setup(story: Node3D) -> void:
	name = "Cups"
	s = story


func _table() -> Vector2:
	return s.get("place").get("TABLE")


## A place on the table, in the world.
func spot(i: float, up := 0.0, out := 0.0) -> Vector3:
	var t := _table()
	return s.call("at", t.x + (i - 1.0) * GAP, t.y + 0.1 + out, 1.08 + up)


func begin(flim_: StageActor) -> void:
	flim = flim_
	on = true
	for i in 3:
		var h := GameProps.make_vegas(&"vg_hat")
		add_child(h)
		h.scale = Vector3.ONE * 1.25
		_hats.append(h)
	_in = [0, 1, 2]
	_pea = GameProps.make_vegas(&"vg_pea")
	add_child(_pea)
	_pea.scale = Vector3.ONE * 1.6
	_spark = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.13
	ball.height = 0.26
	ball.radial_segments = 10
	ball.rings = 6
	(_spark as MeshInstance3D).mesh = ball
	(_spark as MeshInstance3D).material_override = lit(GREEN)
	add_child(_spark)
	_light = OmniLight3D.new()
	_light.light_color = GREEN
	_light.omni_range = 3.0
	_light.light_energy = 0.0
	_light.shadow_enabled = false
	add_child(_light)
	_keys = KeysScript.new()
	add_child(_keys)
	s.call("hold_you", true)
	var t := _table()
	s.call("you", t.x - 2.35, t.y + 1.75, t.x, t.y - 0.6)
	s.call("put", flim, t.x, t.y - 1.75, t.x, t.y + 4.0)
	_place()
	_look()
	_deal()


static func lit(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


func _look() -> void:
	var t := _table()
	s.call("lens", s.call("at", t.x + 0.25, t.y + 4.0, 3.75), s.call("at", t.x, t.y - 0.7, 1.45), 46.0)


func end(won: bool) -> void:
	on = false
	phase = ""
	for n: Node in _hats + [_pea, _boater, _spark, _light, _keys]:
		if n != null:
			n.queue_free()
	_hats.clear()
	_boater = null
	_keys = null
	s.call("hold_you", false)
	over.emit(won)


func _deal() -> void:
	pea = randi() % 3
	_start("show", 1.5)
	_plan = plan(ROUNDS[round_], pea, randi())
	_keys.call("show_keys", [])
	s.call("snd", "hat", spot(1), 0.0)


func _start(p: String, _secs := 0.0) -> void:
	phase = p
	_t = 0.0


## What he does, in order: ["swap", a, b], ["hop", from, to], ["boater", a, b]. A hop comes late: you had begun to trust him.
static func plan(r: Dictionary, from: int, seed_: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var out := []
	var at := from
	var last := -1
	for k in int(r.swaps):
		var stay := rng.randi() % 3
		if stay == last:
			stay = (stay + 1 + rng.randi() % 2) % 3
		last = stay
		var a := (stay + 1) % 3
		var b := (stay + 2) % 3
		out.append(["swap", mini(a, b), maxi(a, b)])
		at = b if at == a else a if at == b else at
		if k == int(r.swaps) - 3 and bool(r.boater):
			var i := rng.randi() % 2
			out.append(["boater", i, i + 1])
			at = i + 1 if at == i else i if at == i + 1 else at
		if k == int(r.swaps) - 2 and int(r.hops) > 0:
			var to := (at + 1 + rng.randi() % 2) % 3
			out.append(["hop", at, to])
			at = to
	if bool(r.gone):
		out.append(["hop", at, 3])
		at = 3
	return out


## Where it ends up.
static func ends(steps: Array, from: int) -> int:
	var at := from
	for x: Array in steps:
		if x[0] == "hop":
			at = x[2]
		elif at == x[1]:
			at = x[2]
		elif at == x[2]:
			at = x[1]
	return at


func _process(delta: float) -> void:
	if not on or Cinematic.is_playing():
		return
	_t += delta
	_look()
	_light.light_energy = move_toward(_light.light_energy, 0.0, 5.0 * delta)
	match phase:
		"show":
			_showing()
		"mix":
			_mixing()
		"pick":
			_picking(delta)
		"lift":
			_lifting()
	_jiggle()


func _place() -> void:
	for i in 3:
		_hats[_in[i]].global_position = spot(i)
		_hats[_in[i]].rotation = Vector3.ZERO
	_pea.visible = false
	_spark.visible = false


func _showing() -> void:
	_place()
	var up := smoothstep(0.05, 0.3, _t) * (1.0 - smoothstep(0.95, 1.2, _t))
	var h := _hats[_in[pea]]
	h.global_position = spot(pea, up * 0.75)
	h.rotation.x = -0.5 * up
	_pea.visible = up > 0.02
	_pea.global_position = spot(pea)
	if _t > 1.35:
		s.call("snd", "hat", spot(pea), 0.0)
		_start("mix")


func _each() -> float:
	return ROUNDS[round_].each


func _mixing() -> void:
	if _plan.is_empty():
		_ask()
		return
	var x: Array = _plan[0]
	match x[0]:
		"swap":
			var k := clampf(_t / _each(), 0.0, 1.0)
			_place()
			_cross(x[1], x[2], smoothstep(0.0, 1.0, k))
			if k >= 1.0:
				_swapped(x[1], x[2])
		"hop":
			_hopping(x[1], x[2])
		"boater":
			_cover(x[1], x[2])


func _cross(a: int, b: int, k: float) -> void:
	for r: Array in [[a, b, 1.0], [b, a, -1.0]]:
		_hats[_in[r[0]]].global_position = spot(lerpf(r[0], r[1], k), 0.0, 0.42 * sin(PI * k) * float(r[2]))
		_hats[_in[r[0]]].rotation.z = 0.14 * sin(TAU * k) * float(r[2])


func _swapped(a: int, b: int) -> void:
	var was := _in[a]
	_in[a] = _in[b]
	_in[b] = was
	pea = b if pea == a else a if pea == b else pea
	s.call("snd", "hat", spot(b), -3.0, 9.0, randf_range(0.92, 1.1))
	_next()


func _next() -> void:
	_plan.pop_front()
	_t = 0.0


## The pea goes over, green. His horn is lit before it does.
const HOP := 0.72
func _hopping(a: int, b: int) -> void:
	_place()
	var from := spot(a, 0.55)
	var to := spot(b, 0.55) if b < 3 else _hat_top()
	var k := clampf((_t - 0.16) / (HOP - 0.26), 0.0, 1.0)
	if _t < 0.05:
		_light.global_position = flim.face_point() + Vector3(0, 0.5, 0.4)
		_light.light_energy = 2.2
		flim.express(&"smug", 0.1)
	_spark.visible = k > 0.0 and k < 1.0
	_spark.global_position = from.lerp(to, k) + Vector3(0, 0.55 * sin(PI * k), 0.15)
	_hats[_in[a]].global_position = spot(a, 0.14 * sin(PI * clampf(_t / 0.3, 0.0, 1.0)))
	if b < 3:
		_hats[_in[b]].global_position = spot(b, 0.14 * sin(PI * clampf((_t - HOP + 0.2) / 0.3, 0.0, 1.0)))
	if _t - get_process_delta_time() < 0.16 and _t >= 0.16:
		s.call("snd", "hop", from, 1.0)
	if _t > HOP:
		pea = b
		_next()


func _hat_top() -> Vector3:
	return flim.face_point() + Vector3(0, 0.62, 0.0)


## He takes his hat off to you. It is a wide hat.
const COVER := 1.5
func _cover(a: int, b: int) -> void:
	if _boater == null:
		_boater = GameProps.make(&"cr_boater")
		add_child(_boater)
		_own_hat(false)
		s.call("snd", "swoop", spot(1), -6.0)
	_place()
	var mid := (a + b) * 0.5
	var in_ := smoothstep(0.0, 0.34, _t) * (1.0 - smoothstep(COVER - 0.36, COVER - 0.04, _t))
	_boater.scale = Vector3.ONE * lerpf(1.0, 3.1, in_)
	_boater.global_position = _hat_top().lerp(spot(mid, 0.42, 0.95), in_)
	_boater.rotation = Vector3(PI * 0.5 * in_, 0, 0)
	var k := clampf((_t - 0.42) / (COVER - 0.86), 0.0, 1.0)
	_cross(a, b, smoothstep(0.0, 1.0, k))
	if _t > 0.6 and _t - get_process_delta_time() <= 0.6:
		s.call("snd", "hat", spot(a), -2.0, 9.0, 1.2)
	if _t > COVER:
		_boater.queue_free()
		_boater = null
		_own_hat(true)
		_swapped(a, b)


func _own_hat(yes: bool) -> void:
	var h := flim.find_child("Wear_cr_boater", true, false) as Node3D
	if h != null:
		h.visible = yes


func _ask() -> void:
	_place()
	pick = 1
	_start("pick")
	var rows := [[&"move_left", ""], [&"move_right", "which"], [&"interact", "lift it"]]
	if bool(ROUNDS[round_].gone):
		rows.insert(2, [&"move_forward", "up there"])
	_keys.call("show_keys", rows)
	s.call("bark", flim, ["Round and round! Which?", "Easy as cider. Which?", "Eyes on me, friend. Which?", "Any hat you like, friend!"][round_], 2.4)


func _picking(delta: float) -> void:
	if s.call("pressed", &"move_left"):
		pick = maxi(0, pick - 1) if pick < 3 else 0
	elif s.call("pressed", &"move_right"):
		pick = mini(2, pick + 1) if pick < 3 else 2
	elif s.call("pressed", &"move_forward") and bool(ROUNDS[round_].gone):
		pick = 3
	elif s.call("pressed", &"move_back") and pick == 3:
		pick = 1
	for i in 3:
		var want := spot(i, 0.16 + 0.03 * sin(_t * 6.0)) if i == pick else spot(i)
		var h := _hats[_in[i]]
		h.global_position = h.global_position.lerp(want, 1.0 - exp(-16.0 * delta))
	if _t > 0.35 and (s.call("pressed", &"interact") or s.call("pressed", &"jump")):
		_keys.call("show_keys", [])
		_start("lift")
		s.call("snd", "swoop", spot(pick if pick < 3 else 1), -6.0)


## It is under his own hat, and it can not sit still there.
func _jiggle() -> void:
	var h := flim.find_child("Wear_cr_boater", true, false) as Node3D
	if h == null or h.get_child_count() == 0:
		return
	var on_him := pea == 3 and phase in ["mix", "pick"]
	var c := h.get_child(0) as Node3D
	if not c.has_meta(&"at"):
		c.set_meta(&"at", c.position)
	var j := absf(sin(_t * 9.0)) * 0.07 if on_him and fmod(_t, 1.3) < 0.7 else 0.0
	c.position = (c.get_meta(&"at") as Vector3) + Vector3(0, j, 0)


func _lifting() -> void:
	var up := smoothstep(0.0, 0.3, _t)
	if pick < 3:
		var h := _hats[_in[pick]]
		h.global_position = spot(pick, up * 0.8)
		h.rotation.x = -0.5 * up
		if pea == pick:
			_pea.visible = true
			_pea.global_position = spot(pick)
	if _t < 0.75:
		return
	if pick == pea:
		_right()
	else:
		_wrong()


func _right() -> void:
	s.call("snd", "win", spot(1), -2.0)
	if round_ < 3:
		s.call("your_face", &"happy", 1.6)
		flim.express(&"gasp" if round_ > 0 else &"happy", 0.1)
		s.call("bark", flim, ["Beginner's luck!", "You saw that? You did not see that.", "Nopony looks at the hat!"][round_], 2.2)
		round_ += 1
		_start("wait")
		s.call("after", 2.0, _deal)
		return
	_start("won")
	_hats_off()


func _wrong() -> void:
	s.call("snd", "lose", spot(1), -4.0)
	s.call("your_face", &"oh", 1.6)
	flim.express(&"grin", 0.1)
	# All three go up: he is proud of it.
	for i in 3:
		create_tween().tween_property(_hats[_in[i]], "global_position", spot(i, 0.8), 0.25)
	if pea < 3:
		_pea.visible = true
		_pea.global_position = spot(pea)
	var free := paid + COST > MOST or int(s.call("bits")) < COST
	if not free:
		s.call("pay", COST)
		paid += COST
	s.call("bark", flim, "Not a pea in the place!" if pea == 3 else "On the house, friend. I feel bad." if free else "So close! Five bits, friend.", 2.4)
	_start("wait")
	s.call("after", 2.5, _deal)


## A hat, and a hat, and a hat.
func _hats_off() -> void:
	_own_hat(false)
	var top := _hat_top()
	for k in 3:
		var h := GameProps.make(&"cr_boater")
		add_child(h)
		h.scale = Vector3.ONE * (1.0 - 0.24 * k)
		h.global_position = top + Vector3(0, -0.04 * k, 0)
		var tw := h.create_tween()
		tw.tween_interval(0.15 + 0.55 * k)
		tw.tween_callback(func() -> void: s.call("snd", "pop", top, 0.0, 9.0, 1.0 + 0.2 * k))
		tw.set_parallel(true)
		tw.tween_property(h, "global_position", top + Vector3(-1.5 + 1.5 * k, 1.1, 0.5), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(h, "rotation", Vector3(0.5, 0, 0.5 - 0.5 * k), 0.5)
		tw.set_parallel(false)
		tw.tween_interval(2.2)
		tw.tween_callback(h.queue_free)
	_pea.visible = true
	_pea.global_position = top + Vector3(0, -0.12, 0)
	flim.express(&"gasp", 0.1)
	s.call("after", 2.6, func() -> void:
		_own_hat(true)
		end(true))
