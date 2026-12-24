extends "res://world/improve.gd"
## RAINBOW BY THE YARD (docs/IMPROVEMENTS.md): Rainbow Dash's bit of rainbow (world/rainbow_run.gd), laid out flat
## along her track. You roll it up.
##   right  push. It gets bigger, and heavier
##   E      hop, and come down on it: whoever is under your hooves goes flat
## Somepony is in it, running. They run from the roll, and they get tired, and they look round. Roll into one who is
## still up and it throws you back, and some of it comes undone.

const Herd := preload("res://world/herd.gd")
const Run := preload("res://world/rainbow_run.gd")
const RUN_SHADER := preload("res://shaders/rainbow_run.gdshader")

## Brought round to the west lawn, where there is room: from FROM on, away to the north.
const FROM := Vector2(-108.5, 3.0)
const LONG := 29.0
const WIDE := 2.6
const R0 := 0.34
const R1 := 1.22
const FAST := 1.95
const REACH := 2.5
const LUMP := 0.75
const RUNNERS := 9
const HOP := 0.42

var s := 0.0
var _v := 0.0
var _hop := -1.0
var _flat_n := 0
var _thrown := 0
var _who: Array[Dictionary] = []
var _next_who := 0
var _band: MeshInstance3D
var _band_mat: ShaderMaterial
var _roll: Node3D
var _skin: MeshInstance3D
var _cap: MeshInstance3D
var _bow: Node3D
var _hum: AudioStreamPlayer3D
var _turned := 0.0
var _looks: Array = []
var _over := -1.0
var _stun := 0.0
var _gait := 0.0


func id() -> StringName:
	return &"carpet"


## She has to have finished with it.
func may() -> bool:
	return bool(imp.call("has", "dash_done"))


func keys() -> String:
	return "%s  push    %s  stamp" % [key(&"move_right"), key(&"interact")]


## `m` along it, `side_` toward the ranch.
func _p(m: float, side_ := 0.0, up := 0.0) -> Vector3:
	return Vector3(FROM.x + side_, _high(m, side_) + up, FROM.y - m)


## The lawn under it, looked up once: [along * 4] in three rows, its two edges and its middle.
var _lawn: Array[PackedFloat32Array] = []
const BEFORE := 4.0


func _high(m: float, side_: float) -> float:
	if absf(side_) > WIDE * 0.5 + 0.01 or m < -BEFORE or m > LONG + 3.0:
		return ground(FROM.x + side_, FROM.y - m)
	if _lawn.is_empty():
		for r in 3:
			var row := PackedFloat32Array()
			for i in int((LONG + BEFORE + 4.0) * 4.0) + 1:
				row.append(ground(FROM.x + (r - 1) * WIDE * 0.5, FROM.y - (i / 4.0 - BEFORE)))
			_lawn.append(row)
	var at := (m + BEFORE) * 4.0
	var i := int(at)
	var a := side_ / (WIDE * 0.5) + 1.0
	var r := mini(int(a), 1)
	return lerpf(lerpf(_lawn[r][i], _lawn[r][i + 1], at - i), lerpf(_lawn[r + 1][i], _lawn[r + 1][i + 1], at - i), a - r)


## x along it, z toward the ranch.
static func _axes() -> Basis:
	return Basis(Vector3.UP, PI * 0.5)


static func radius(rolled: float) -> float:
	return sqrt(R0 * R0 + (R1 * R1 - R0 * R0) * clampf(rolled / LONG, 0.0, 1.0))


func _lay() -> void:
	s = 0.0
	_v = 0.0
	_hop = -1.0
	_flat_n = 0
	_thrown = 0
	_who.clear()
	_next_who = 0
	_turned = 0.0
	_over = -1.0
	_stun = 0.0
	fov = 44.0
	clear([&"_rainbow_run", &"_strays", &"_cloud", &"_recital"], true)
	var rr := ranch.call("rainbow_run") as Node3D
	_looks = (rr.call("who") as Array) if rr != null else []
	_looks = _looks.duplicate()
	for c: Array in Run.STRANGERS:
		_looks.append(Herd.look(c))
	_band = MeshInstance3D.new()
	_band.mesh = ArrayMesh.new()
	_band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_band_mat = _skin_mat()
	_band_mat.set_shader_parameter(&"tall", WIDE)
	_band_mat.set_shader_parameter(&"pony", 2.35)
	_band.material_override = _band_mat
	_set.add_child(_band)
	_band.global_transform = Transform3D.IDENTITY
	_roll = Node3D.new()
	_set.add_child(_roll)
	_skin = _tube()
	_skin.material_override = _skin_mat()
	(_skin.material_override as ShaderMaterial).set_shader_parameter(&"len", 100.0)
	_roll.add_child(_skin)
	_cap = _end()
	_roll.add_child(_cap)
	_hum = hum("roll", _roll, -60.0)
	for k: Array in [[&"red", Color("eb3a4b")], [&"gold", Color("ffd83a")], [&"green", Color("4fc45a")], [&"blue", Color("4a8df0")]]:
		smash.call("kind", k[0], &"imp_bit_chunk", k[1], 24)
	she(_p(LONG * 0.55, -4.2), _p(0))
	player.visible = true
	_strip_now()
	_place(0.0)
	_camera(1.0)


func _skin_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = RUN_SHADER
	m.set_shader_parameter(&"herd", Herd.SHEET)
	m.set_shader_parameter(&"tall", WIDE)
	var c: Color = _looks[0][0]
	m.set_shader_parameter(&"more", Vector3(c.r, c.g, c.b))
	return m


## A tube of radius 1 and the carpet's width, striped as it is.
func _tube() -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	n.mesh = ArrayMesh.new()
	n.material_override = _skin_mat()
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	for i in 41:
		var q := TAU * i / 40.0
		a.append(Vector3(cos(q), sin(q), WIDE * 0.5))
		b.append(Vector3(cos(q), sin(q), -WIDE * 0.5))
	Run._strip(n, a, b)
	return n


## Its near end: turn on turn of the last stripe.
func _end() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c: Color = (_looks[0][0] as Color).linear_to_srgb()
	const TURNS := 7.0
	const N := 168
	for i in N:
		for e: Array in [[i, 0.0], [i + 1, 0.0], [i + 1, 1.0], [i, 0.0], [i + 1, 1.0], [i, 1.0]]:
			var k := float(e[0]) / N
			var r := clampf((k * TURNS + float(e[1])) / (TURNS + 1.0), 0.0, 1.0)
			st.set_color(c.darkened(0.42) if float(e[1]) < 0.5 else c.lightened(0.18))
			st.set_normal(Vector3.BACK)
			var q := TAU * k * TURNS
			st.add_vertex(Vector3(cos(q) * r, sin(q) * r, WIDE * 0.5 + 0.005))
	# Dark at the heart of it, not daylight.
	for i in 24:
		for e: Array in [[0.0, 0], [0.94, i], [0.94, i + 1]]:
			st.set_color(c.darkened(0.6))
			st.set_normal(Vector3.BACK)
			var q := TAU * float(e[1]) / 24.0
			st.add_vertex(Vector3(cos(q) * float(e[0]), sin(q) * float(e[0]), WIDE * 0.5 - 0.02))
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


func _hello() -> Array:
	return [
		{"from": _p(-3.0, 7.0, 3.2), "to": _p(2.0, 7.4, 3.4), "look": _p(9.0, 0.0, 0.2), "look_to": _p(14.0, 0.0, 0.0), "time": 3.6, "fov": 50.0,
			"call": func() -> void:
				says("Do you know what this sells for?", 0.5)
				for i in 3:
					_come(4.0 + 3.2 * i)
				_show()},
	]


func _come(at: float) -> void:
	_who.append({"at": at, "look": _looks[_next_who % _looks.size()], "ran": randf() * 5.0, "wind": 1.0, "here": 0.0, "flat": -1.0, "still": 0.0})
	_next_who += 1


## Whether a hop that comes down at `from` has her.
static func under(gap: float) -> bool:
	return gap > -0.6 and gap < REACH


func _step(dt: float) -> void:
	var r := radius(s)
	# The nearest one still up.
	var near := INF
	for w in _who:
		if float(w.flat) < 0.0:
			near = minf(near, float(w.at) - s)
	if _over >= 0.0:
		_over += dt
	_stun = maxf(0.0, _stun - dt)
	var push := maxf(0.0, side()) if _stun <= 0.0 and _hop < 0.0 and _over < 0.0 else 0.0
	_v = move_toward(_v, push * FAST * lerpf(1.0, 0.68, s / LONG), dt * (4.5 if _v < 0.0 else 3.0))
	s = clampf(s + _v * dt, 0.0, LONG)
	_turned -= _v * dt / r
	if _hop < 0.0 and _over < 0.0 and _stun <= 0.0 and pressed(&"interact"):
		_hop = 0.0
		snd("res://assets/audio/scenes/factory/steam.wav", _p(s), -26.0, 2.0)
	if _hop >= 0.0:
		_hop += dt
		if _hop >= HOP:
			_hop = -1.0
			_stamp()
	if near < LUMP and _hop < 0.0 and _over < 0.0:
		_throw()
	_herd(dt)
	_strip_now()
	_place(dt)
	_camera(dt)
	_hum.volume_db = lerpf(_hum.volume_db, -5.0 if absf(_v) > 0.2 else -50.0, 1.0 - exp(-dt * 8.0))
	_hum.pitch_scale = clampf(0.75 + 0.3 * absf(_v), 0.6, 1.6)
	if s >= LONG - 0.02 and _over < 0.0 and near == INF:
		_done_rolling()


func _stamp() -> void:
	var got := 0
	for w in _who:
		if float(w.flat) < 0.0 and under(float(w.at) - s):
			w.flat = 0.0
			got += 1
	kick(0.36 if got > 0 else 0.16)
	var at := _p(s + 1.0, 0.0, 0.2)
	if got == 0:
		snd("clunk_1", at, -8.0, 1.6)
		_stun = 0.18
		return
	_flat_n += got
	snd("stamp_%d" % (1 + _flat_n % 3), at, 4.0)
	smash.call("dust", at, 0.8, Color(1.0, 0.95, 0.98))
	for c: StringName in [&"red", &"gold", &"green", &"blue"]:
		smash.call("burst", c, at, 4, Vector3(0.5, 2.0, -1.5), 2.6, 0.42, 0.8)
	match _flat_n:
		2:
			calls("Flat as a rug!", 1.8)
		5:
			calls("They don't feel it. I asked.", 2.2)
		8:
			calls("So tidy!", 1.8)


## She was still up: over it goes, and back.
func _throw() -> void:
	_thrown += 1
	_v = -3.4
	_stun = 0.75
	kick(0.2)
	snd("oops", _p(s), -1.0)
	snd("roll", _p(s), 0.0, 1.8)
	if _thrown == 1:
		calls("Stamp on the lump, dear.", 2.0)


func _herd(dt: float) -> void:
	var up := 0
	var last := s
	for i in range(_who.size() - 1, -1, -1):
		var w := _who[i]
		w.here = minf(1.0, float(w.here) + dt * 1.6)
		if float(w.flat) >= 0.0:
			w.flat += dt
			if float(w.flat) > 0.5:
				_who.remove_at(i)
			continue
		up += 1
		last = maxf(last, float(w.at))
		var gap := float(w.at) - s
		# They keep ahead for as long as they have the breath for it.
		var go := 0.0
		if gap < 5.5:
			w.wind = maxf(0.0, float(w.wind) - dt * 0.42)
			go = lerpf(0.0, 3.3, float(w.wind)) * float(_v > 0.05 or gap < 3.0)
		else:
			w.wind = minf(1.0, float(w.wind) + dt * 0.15)
		var to := minf(float(w.at) + go * dt, LONG - 0.9)
		w.ran = float(w.ran) + (to - float(w.at))
		w.still = 0.0 if to - float(w.at) > 0.004 else float(w.still) + dt
		w.at = to
	if up < 3 and _next_who < RUNNERS and last < LONG - 6.0:
		_come(minf(last + 3.0 + randf() * 2.0, LONG - 1.5))
	_show()


func _show() -> void:
	var r := PackedVector4Array()
	var c := PackedVector4Array()
	var m := PackedVector4Array()
	for i in 6:
		if i < _who.size():
			var w := _who[i]
			var l: Array = w.look
			var frame := float(int(float(w.ran) / 2.6 * Herd.RUN) % Herd.RUN)
			if float(w.still) > 0.1:
				frame = float(Herd.RUN) + clampf(floorf((float(w.still) - 0.1) * 8.0), 0.0, 3.0)
			var k := float(w.here) * (1.0 if float(w.flat) < 0.0 else maxf(0.0, 1.0 - float(w.flat) * 2.4))
			r.append(Vector4(float(w.at) - s + 0.4, frame, l[2], k))
			c.append(Vector4(l[0].r, l[0].g, l[0].b, 1.0))
			m.append(Vector4(l[1].r, l[1].g, l[1].b, 1.0))
		else:
			r.append(Vector4(-50, 0, 0, 0))
			c.append(Vector4.ONE)
			m.append(Vector4.ONE)
	_band_mat.set_shader_parameter(&"runner", r)
	_band_mat.set_shader_parameter(&"coat", c)
	_band_mat.set_shader_parameter(&"mane", m)
	_band_mat.set_shader_parameter(&"runners", mini(6, _who.size()))


## What is still down, from the roll on. A lump where somepony is.
func _strip_now() -> void:
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	var n := maxi(2, int((LONG - s) * 2.5))
	for i in n + 1:
		var m := lerpf(s - 0.4, LONG, float(i) / n)
		var h := 0.0
		for w in _who:
			var d := absf(m - float(w.at)) / 0.95
			if d < 1.0:
				var k := float(w.here) * (1.0 if float(w.flat) < 0.0 else maxf(0.0, 1.0 - float(w.flat) * 9.0))
				h = maxf(h, 0.42 * k * (1.0 - d * d))
		a.append(_p(m, WIDE * 0.5, 0.07 + h * 0.55))
		b.append(_p(m, -WIDE * 0.5, 0.07 + h))
	_band.visible = LONG - s > 0.1
	if _band.visible:
		Run._strip(_band, a, b)
		# (It counts round and round: nopony comes back in at the other end.)
		_band_mat.set_shader_parameter(&"len", 200.0)


func _place(dt: float) -> void:
	var r := radius(s)
	var c := _p(s, 0.0, r + 0.05)
	_roll.global_position = c
	_roll.global_basis = _axes() * Basis(Vector3.BACK, _turned)
	_skin.scale = Vector3(r, r, 1.0)
	_cap.scale = Vector3(r, r, 1.0)
	if _over >= 0.0:
		return
	var at := _p(s - r - 0.62, 0.35)
	var clip := &"idle"
	var pos := -1.0
	if _hop >= 0.0:
		var k := _hop / HOP
		at = _p(s - lerpf(r + 0.62, -0.7, k), 0.35, 0.0)
		at.y += 4.0 * k * (1.0 - k) * (r + 1.1) + 0.2 * k
		clip = &"jump"
		pos = 0.18 + 0.4 * k
	elif _stun > 0.0:
		clip = &"idle"
	elif absf(_v) > 0.1:
		clip = &"walk"
		_gait += dt * (0.5 + 0.45 * absf(_v))
		pos = _gait
	player.global_position = at
	player.velocity = Vector3.ZERO
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.global_rotation = Vector3(0, 0, 0)
	_clip(clip, pos)


func _clip(clip: StringName, at := -1.0) -> void:
	var an: AnimationPlayer = player.call("get_animation_player") if player.has_method("get_animation_player") else null
	if an == null or not an.has_animation(clip):
		return
	if an.current_animation != clip:
		an.play(clip, 0.1, 0.0 if at >= 0.0 else 1.0)
	if at >= 0.0:
		an.seek(fposmod(at, an.get_animation(clip).length), true)


func _camera(dt: float) -> void:
	var at := _p(minf(s + 2.4, LONG - 1.0), 0.0, 0.7)
	_aim.global_position = at if dt >= 1.0 else _aim.global_position.lerp(at, 1.0 - exp(-dt * 3.5))
	_rig.global_position = _aim.global_position + _axes() * Vector3(-0.6, 4.6, 7.6)


func _done_rolling() -> void:
	_over = 0.0
	_v = 0.0
	well = clampf(1.0 - 0.13 * _thrown - maxf(0.0, t - 45.0) / 60.0, 0.0, 1.0)
	_bow = prop(&"imp_bow_big", _roll.global_position, 0.0)
	_bow.global_basis = _axes() * Basis(Vector3.UP, PI * 0.5)
	_bow.scale = Vector3.ONE * 0.05
	_bow.create_tween().tween_property(_bow, "scale", Vector3.ONE * R1 * 2.03, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	snd("ding", _roll.global_position, 2.0)
	snd("claps", mayor.global_position, 2.0)
	calls("Gift-wrapped!", 1.8)
	after(1.8, func() -> void: done_ = true)


func _bye() -> Array:
	# One of them has not stopped.
	var mid := _roll.global_position
	return [
		{"from": _p(LONG - 5.0, 8.0, 3.6), "to": _p(LONG * 0.45, 10.0, 5.0), "look": _p(LONG - 2.0, 0.0, 0.6), "look_to": _p(LONG * 0.5, -1.0, 0.0), "time": 4.4, "fov": 50.0,
			"call": func() -> void: says("Grass! How sensible.", 1.6)},
		{"from": mid + _axes() * Vector3(-0.9, 0.5, 4.6), "to": mid + _axes() * Vector3(-0.5, 0.25, 3.7), "look": mid, "time": 4.8, "fov": 40.0,
			"call": func() -> void:
				(_skin.material_override as ShaderMaterial).set_shader_parameter(&"len", TAU)
				# It knocks, from in there.
				for k in [1.3, 1.65, 2.9, 3.2]:
					after(k, func() -> void:
						snd("stamp_1", mid, -10.0, 0.6)
						var tw := _roll.create_tween()
						tw.tween_property(_roll, "position:z", _roll.position.z - 0.05, 0.05)
						tw.tween_property(_roll, "position:z", _roll.position.z, 0.12))},
	]


func _strike() -> void:
	clear([], false)
	_who.clear()


func _back() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.0), _p(LONG - 8.0, 5.0) + Vector3(0, 0.1, 0)) if done_ else _at


# --- for good ------------------------------------------------------------------------------------------------------

const SHOP := Vector3(-84.6, 0, 10.4)


## By the road, with its bow on and a price.
func left(on: Node3D) -> void:
	var rr := ranch.call("rainbow_run") as Node3D
	_looks = (rr.call("who") as Array) if rr != null else []
	if _looks.is_empty():
		_looks = [Herd.look(Run.STRANGERS[0])]
	var at := g(SHOP)
	var n := Node3D.new()
	on.add_child(n)
	n.global_position = at + Vector3(0, R1, 0)
	n.rotation.y = 0.95
	for m: MeshInstance3D in [_tube(), _end()]:
		n.add_child(m)
		m.scale = Vector3(R1, R1, 1.0)
	var bow := bright(GameProps.make(&"imp_bow_big"))
	n.add_child(bow)
	bow.rotation.y = PI * 0.5
	bow.scale = Vector3.ONE * R1 * 2.03
	for x: float in [-1.0, 1.0]:
		var c := GameProps.make(&"imp_bit_chunk")
		n.add_child(c)
		GameProps.tint(c, Color("c08a52"))
		c.position = Vector3(x * R1 * 0.75, -R1 + 0.12, WIDE * 0.35)
		c.scale = Vector3.ONE * 1.6
	prop(&"imp_price", at + n.global_basis * Vector3(1.7, 0, 1.6) + Vector3(0, ground(at.x, at.z) - at.y, 0), 0.95, 1.0, on)
	solid(on, at, Vector3(2.3, 2.3, 2.7), 0.95)


func views() -> Array:
	var at := g(SHOP)
	var dash: Vector3 = (ranch.call("rainbow_run") as Node3D).call("_cloud_at")
	return [[at + Vector3(3.6, 2.0, 5.0), at + Vector3(0, 1.1, 0)], [dash + Vector3(2.4, 1.0, 5.5), dash + Vector3(0, 0.4, 0)]]
