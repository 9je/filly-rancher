extends Node3D
## MORE SUNNY ACRES (docs/ENDING.md): the end of the Steward's route, after you are a jar on a sill (last_one.gd).
##
## There is nopony at your ranch any more, and it is a nice piece of land. First your own house: it is the smiling sun
## that hits it, on its chain, as in "A nicer view" (improve_ball.gd). What comes up out of the dust is the house that
## has stood next door since Day 1. Then the five notes, and with every note another, as far as there is grass. Then the
## first morning again, through somepony else's eyes: the picture you had, the words you had, and a tag held up to her
## till the sun on it is all there is. The names go by over what is left of the valley.
##
## Nothing of it is saved, and the title screen comes after it.

const GameProps := preload("res://world/game_props.gd")
const Chop := preload("res://world/chop.gd")
const Smash := preload("res://world/smash.gd")
const MayorIntroScript := preload("res://encounters/scenes/mayor_intro.gd")
const Credits := preload("res://ui/end_credits.gd")
const NightScript := preload("res://world/last_night.gd")

const CELL := Vector3(2.5, 2.4, 3.2)
const BALL := 1.45
const REACH := 3.4
const LINKS := 26
const HANGS := Vector3(-7.0, 20.7, 6.4)
## Where the crane's tip is, by its own foot (improve_ball.gd), and how much larger this one is.
const TIP := Vector2(6.45, 10.35)
const CRANE := 2.0
## It swings from over your shoulder in through the front.
const WAY := Vector3(0.80, 0, -0.60)
## The street they make: how far apart, and how far it goes.
const STEP := Vector2(17.0, 21.0)
const MANY := 150

var last: Node3D
var ranch: Node3D
var player: CharacterBody3D
var _smash: Node3D
var _bits := {}
var _home: Node3D
var _f := Transform3D.IDENTITY
var _ball: Node3D
var _links: Array[Node3D] = []
var _crane: Node3D
var _all_bits: Array = []
var _hang := Vector3.ZERO
var _a := 0.0
var _houses: MultiMesh
var _suns: MultiMesh
var _spots: Array[Transform3D] = []
var _born: PackedFloat32Array = []
var _mid := AABB()
var _model_at := Transform3D.IDENTITY
var _sun_at := Transform3D.IDENTITY
var _t := -1.0


func setup(last_: Node3D) -> void:
	name = "MoreAcres"
	top_level = true
	global_transform = Transform3D.IDENTITY
	last = last_
	ranch = last.get("ranch")
	player = last.get("player")
	_home = ranch.get_node(^"Buildings/Farmhouse") as Node3D
	_f = Transform3D(_home.global_basis.orthonormalized(), _g(_home.global_position))


func _g(p: Vector3) -> Vector3:
	return ranch.call("_ground_point", p)


## By your own house: x to its right as it looks at you, y up from its lawn, z out of the door.
func _at(x: float, y: float, z: float) -> Vector3:
	return _f * Vector3(x, y, z)


func _over(x: float, y: float, z: float) -> Vector3:
	return _g(_f * Vector3(x, 0, z)) + Vector3(0, y, 0)


func _later(secs: float, f: Callable) -> void:
	Cinematic.cue(self).tween_callback(f).set_delay(secs)


func _snd(path: String, db := 0.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load("res://assets/audio/scenes/%s" % path)
	p.volume_db = db
	p.pitch_scale = pitch
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _tune(low := false) -> void:
	SceneSound.play(ranch, &"acres_low" if low else &"acres_tune", 2.0)


# --- the set ----------------------------------------------------------------------------------------------------

func _build() -> void:
	_smash = Smash.new()
	add_child(_smash)
	_smash.call("setup", func(x: float, z: float) -> float: return _g(Vector3(x, 0, z)).y)
	for k: Array in [[&"wood", &"imp_bit_plank", Color("c08a52")], [&"cream", &"imp_bit_chunk", Color("fff0cf")], [&"straw", &"imp_bit_straw", Color("e2b765")]]:
		_smash.call("kind", k[0], k[1], k[2])
	var model := Chop.whole(_home)
	if model != null:
		_bits = Chop.cut(_home, _home, _smash, func(p: Vector3) -> Variant: return Vector3i((p / CELL).floor()))
		_all_bits = _bits.values()
		for n: MeshInstance3D in _home.find_children("*", "MeshInstance3D", true, false):
			n.visible = false
	_ball = GameProps.bright(GameProps.make(&"imp_ball"))
	add_child(_ball)
	_ball.scale = Vector3.ONE * BALL
	for i in LINKS:
		var l := GameProps.bright(GameProps.make(&"imp_link"))
		add_child(l)
		_links.append(l)
	_crane = GameProps.bright(GameProps.make(&"imp_crane"))
	add_child(_crane)
	# (All of it swings about a point over the picture.)
	_hang = HANGS
	_swing(0.0)
	_row()


func _swing(a: float) -> void:
	_a = a
	var top := _at(_hang.x, _hang.y, _hang.z)
	var long := _hang.y - 5.4
	var turn := _f.basis * Basis(WAY.cross(Vector3.UP).normalized(), a)
	var at := top + turn * Vector3(0, -long, 0)
	_ball.global_transform = Transform3D(turn.scaled(Vector3.ONE * BALL), at)
	var foot := at + turn.y * 1.45 * BALL
	for i in _links.size():
		var k := (i + 0.5) / _links.size()
		var link := turn * Basis(Vector3.UP, PI * 0.5 * (i % 2))
		_links[i].global_transform = Transform3D(link * Basis.from_scale(Vector3(1.8, foot.distance_to(top) / _links.size() / 0.42, 1.8)), top.lerp(foot, k))
	_crane.global_transform = Transform3D(_f.basis.scaled(Vector3.ONE * CRANE), _over(_hang.x - TIP.x * CRANE, 0.0, _hang.z))
	_hits()


var _way := 0.0
## What it has got to goes with it. What stood on that comes down by itself.
func _hits() -> void:
	if _way == 0.0:
		return
	var at := _f.affine_inverse() * _ball.global_position
	var hit := 0
	for k: Variant in _bits.keys():
		var n := _bits[k] as Node3D
		var p := _f.affine_inverse() * n.global_position
		# (How far along its way; and only what it really comes by.)
		if (p - at).dot(WAY) * _way > 0.6 or absf(p.y - at.y) > REACH:
			continue
		_bits.erase(k)
		hit += 1
		var v := _f.basis * (WAY * _way * randf_range(7.0, 13.0) + Vector3(randf_range(-4.0, 4.0), randf_range(2.0, 7.0), randf_range(0.0, 5.0)))
		_smash.call("chuck", n, v, Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-4, 4)))
	if hit == 0:
		return
	var here := _ball.global_position
	_smash.call("dust", here, 1.4)
	_smash.call("burst", &"cream", here, 10, _f.basis * Vector3(_way * 8.0, 3.0, 3.0), 4.0, 1.0, 1.4)
	_smash.call("burst", &"wood", here, 8, _f.basis * Vector3(_way * 9.0, 4.0, 3.0), 4.0, 1.4, 1.4)
	_smash.call("burst", &"straw", here + Vector3(0, 2, 0), 8, _f.basis * Vector3(_way * 5.0, 5.0, 3.0), 4.0, 1.2, 1.6)
	_snd("improve/crack_%d.wav" % (1 + randi() % 4), 2.0, randf_range(0.75, 1.0))
	Cinematic.shared(get_tree()).kick(0.22)


## Whatever is left has nothing under it.
func _comes_down(all := false) -> void:
	for k: Variant in _bits.keys():
		var n := _bits[k] as Node3D
		if not all and (_f.affine_inverse() * n.global_position).y < 2.4:
			continue
		_bits.erase(k)
		_smash.call("chuck", n, _f.basis * Vector3(randf_range(-2, 2), randf_range(-1.0, 1.0), randf_range(0.0, 3.0)), Vector3(randf_range(-1.5, 1.5), randf_range(-1, 1), randf_range(-1.5, 1.5)))
	_snd("improve/crash.wav", 3.0, 0.8)
	Cinematic.shared(get_tree()).kick(0.4)
	for i in 5:
		_smash.call("dust", _at(-6.0 + 3.0 * i, 0.8, 1.5 + (i % 2) * 2.0), 2.6)


## The house next door, as often as it fits. The first is where yours was.
func _row() -> void:
	var depot := ranch.get_node(^"Buildings/Depot") as Node3D
	var model := Chop.whole(depot)
	var sun := depot.get_node_or_null(^"AcresSun") as Node3D
	var step := _g(depot.global_position).y
	var stands := Transform3D(depot.global_basis.orthonormalized(), Vector3(depot.global_position.x, step, depot.global_position.z)).affine_inverse()
	_spots = [_f]
	_born = [0.0]
	var c := _f.origin
	# The five you see go up, near enough, from the left to the right; then the rest, from here outward.
	for r in range(-7, 9):
		for q in range(-9, 13):
			var p := Vector3(-75.5 + STEP.x * q, 0, -33.5 + STEP.y * r)
			if q == 0 and r == 0:
				continue
			p = _g(p)
			if p.y < c.y - 12.0 or p.y > c.y + 60.0 or Vector2(p.x - depot.global_position.x, p.z - depot.global_position.z).length() < 16.0:
				continue
			# (Level enough to stand on.)
			var hi := -INF
			var lo := INF
			for o: Vector3 in [Vector3(6, 0, 0), Vector3(-6, 0, 0), Vector3(0, 0, 4), Vector3(0, 0, -4)]:
				var y := _g(p + o).y
				hi = maxf(hi, y)
				lo = minf(lo, y)
			if hi - lo > 4.5:
				continue
			p.y = lo + 0.1
			_spots.append(Transform3D(_f.basis, p))
	var first := _spots.slice(0, 1)
	var rest := _spots.slice(1)
	rest.sort_custom(func(a: Transform3D, b: Transform3D) -> bool: return a.origin.distance_squared_to(c) < b.origin.distance_squared_to(c))
	_spots = []
	_spots.append_array(first)
	_spots.append_array(rest.slice(0, MANY - 1))
	_born.resize(_spots.size())
	_born.fill(INF)
	# (What the Mayor brings keeps its color.)
	if model != null:
		GameProps.bright(depot)
	_houses = _many(Chop.dressed(model) if model != null else BoxMesh.new(), null)
	_model_at = stands * (model.global_transform if model != null else depot.global_transform)
	var s := GameProps.bright(GameProps.make(&"acres_sun"))
	var sm := s.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_suns = _many(sm.mesh, sm.get_active_material(0))
	_sun_at = stands * (sun.global_transform if sun != null else depot.global_transform)
	s.free()
	_stand_all()


func _many(mesh: Mesh, mat: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = _spots.size()
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.custom_aabb = AABB(Vector3(-500, -40, -500), Vector3(1000, 200, 1000))
	n.visibility_range_end = 1500.0
	add_child(n)
	return mm


## Up out of the lawn like bread.
static func rise(k: float) -> Vector3:
	if k <= 0.0:
		return Vector3.ONE * 0.0001
	if k >= 1.0:
		return Vector3.ONE
	var y := 1.0 - pow(2.0, -9.0 * k) * cos(k * 15.0)
	return Vector3(1.0 / sqrt(maxf(0.4, y)), y, 1.0 / sqrt(maxf(0.4, y)))


func _stand_all() -> void:
	for i in _spots.size():
		var b := _spots[i] * Transform3D(Basis.from_scale(rise((_t - _born[i]) / 0.8)), Vector3.ZERO)
		_houses.set_instance_transform(i, b * _model_at)
		_suns.set_instance_transform(i, b * _sun_at)


func _process(delta: float) -> void:
	if _t >= 0.0 and _houses != null:
		_t += delta
		_stand_all()


func _up(i: int, pitch := 1.0) -> void:
	if i >= _spots.size():
		return
	_t = maxf(_t, 0.0)
	_born[i] = _t
	_smash.call("dust", _spots[i].origin + _spots[i].basis.z * 3.0 + Vector3(0, 0.8, 0), 2.4)
	_snd("improve/ding.wav", -2.0, pitch)
	Cinematic.shared(get_tree()).kick(0.1)


## What was there has no business there.
## (How far the gray reaches, gray.gdshaderinc: to the far hills. They had a green edge from up there.)
const ALL := 3.0


## (By gray_valley.gd, not the number alone: trees and dirt painted in one color are grayed by it, and stayed green.)
func _gray(k: float) -> void:
	var g := ranch.call("gray_valley") as Node
	if g == null:
		RenderingServer.global_shader_parameter_set(&"color_gone", k)
		return
	g.call("_middle")
	g.call("_find_plain")
	g.call("_show", k)


func _all_gone() -> void:
	for path in [^"Buildings/Barn", ^"Buildings/Market", ^"Buildings/Board"]:
		var n := ranch.get_node_or_null(path) as Node3D
		if n != null:
			n.visible = false


# --- the film -----------------------------------------------------------------------------------------------------

func run(names: Array) -> void:
	_build()
	_gray(ALL)
	player.visible = false
	var bow: Variant = last.get("_bow")
	if is_instance_valid(bow):
		(bow as Node3D).visible = false
	(ranch.call("first_sight") as Node3D).call("_shine", false)
	var at_the_door: Variant = last.get("mayor")
	if is_instance_valid(at_the_door):
		(at_the_door as Node3D).visible = false
	var aside := StageActor.clear_set(ranch, _f.origin, 500.0)
	var sight := StageActor.clear_view(ranch, [_at(2.0, 2.4, 25.0), _at(10.0, 1.4, 17.0)], _at(0, 5, 0), [_home, self, player], 0.4)
	var cin := Cinematic.shared(get_tree())
	var music := get_node_or_null(^"/root/Music")
	if music != null:
		music.call("hold", &"hush")
	last.call("_dark", false, 0.8)
	await cin.play([_shot_sun_comes(), _shot_swing(), _shot_back(), _shot_new_house(), _shot_street()], {"freeze": [player], "host": ranch})
	await last.call("_dark", true, 0.05)
	StageActor.restore_set(sight)
	_done_with_yours()
	await _newcomer(cin)
	await _names(cin, names, music)
	StageActor.restore_set(aside)


func _drive_off() -> void:
	_way = 0.0
	for n: Node3D in _links + [_ball, _crane]:
		n.visible = false


## What is in the way of the new one goes; the rest may lie there. (`all`: that too.)
func _clear_bits(all := false) -> void:
	for n: Variant in _all_bits:
		if is_instance_valid(n):
			var p := _f.affine_inverse() * (n as Node3D).global_position
			if all or absf(p.x) < 8.5 and absf(p.z) < 5.5 or p.y > 1.2:
				(n as Node3D).visible = false
	_bits = {}


func _done_with_yours() -> void:
	_clear_bits(true)
	_drive_off()
	for i in _spots.size():
		_born[i] = -9.0
	_t = maxf(_t, 0.0)
	_all_gone()


## Your house, of a morning. There is a crane.
func _shot_sun_comes() -> Dictionary:
	return {"from": _over(4.0, 2.2, 27.0), "to": _over(3.0, 2.2, 25.0), "look": _at(-2.4, 6.4, 0), "time": 5.8, "fov": 56.0, "as_framed": true, "sets": false,
		"call": func() -> void:
			_snd("improve/engine.wav", -6.0, 0.8)
			var tw := Cinematic.cue(self)
			tw.tween_method(func(k: float) -> void:
				_hang = Vector3(lerpf(-26.0, HANGS.x, k), HANGS.y, HANGS.z)
				_swing(0.12 * sin(k * 11.0) * (1.0 - k * 0.7)), 0.0, 1.0, 3.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_later(3.6, func() -> void: _tune())}


func _shot_swing() -> Dictionary:
	return {"from": _over(1.0, 1.3, 20.5), "to": _over(2.6, 1.4, 19.0), "look": _at(-4.0, 7.0, 3.0), "look_to": _at(1.0, 5.2, 0), "time": 4.4, "fov": 66.0, "as_framed": true, "sets": false,
		"call": func() -> void:
			_hang = HANGS
			_snd("improve/chain.wav", 0.0)
			var tw := Cinematic.cue(self)
			# Back; it hangs there; and over, through all of it.
			tw.tween_method(_swing, 0.0, -0.58, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.tween_interval(0.25)
			tw.tween_callback(func() -> void:
				_way = 1.0
				_snd("improve/swing.wav", 4.0, 0.7))
			tw.tween_method(func(k: float) -> void:
				_hang.x = lerpf(HANGS.x, HANGS.x + 5.0, k)
				_swing(lerpf(-0.58, 0.72, k)), 0.0, 1.0, 1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			_later(2.85, func() -> void: _comes_down())}


## The same again from behind, for tidiness.
func _shot_back() -> Dictionary:
	return {"from": _over(13.0, 1.6, 15.0), "to": _over(12.0, 1.8, 17.0), "look": _at(0.5, 4.4, 0), "time": 3.8, "fov": 62.0, "as_framed": true, "sets": false,
		"call": func() -> void:
			_comes_down(false)
			_way = -1.0
			_snd("improve/swing.wav", 4.0, 0.8)
			var from := HANGS.x + 5.0
			Cinematic.cue(self).tween_method(func(k: float) -> void:
				_hang.x = from + 4.0 * sin(k * PI)
				_swing(lerpf(0.72, -0.5, k)), 0.0, 1.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_later(1.1, func() -> void: _comes_down(true))
			_later(2.0, func() -> void:
				for i in 4:
					_smash.call("dust", _at(-5.0 + 3.4 * i, 1.0, 2.0), 3.2))}


## The one from next door.
func _shot_new_house() -> Dictionary:
	return {"from": _over(-1.0, 1.7, 20.0), "to": _over(-0.6, 2.4, 16.5), "look": _at(0, 5.0, 0), "look_to": _at(0, 5.6, 0), "time": 4.6, "fov": 54.0, "as_framed": true, "sets": false,
		"call": func() -> void:
			_clear_bits()
			_drive_off()
			_all_gone()
			_later(0.9, func() -> void: _up(0))
			_later(2.4, func() -> void: _tune())}


## And on every note.
func _shot_street() -> Dictionary:
	return {"from": _over(-34.0, 24.0, 44.0), "to": _over(-46.0, 58.0, 92.0), "look": _at(4.0, 2.0, 4.0), "look_to": _at(26.0, 0.0, 6.0), "time": 9.4, "fov": 58.0, "as_framed": true, "sets": false,
		"call": func() -> void:
			_up(0)
			_born[0] = -9.0
			for i in 5:
				_later(0.8 + 0.42 * i, func() -> void: _up(i + 1, [1.0, 1.12, 1.26, 1.5, 1.0][i]))
			_later(0.8, func() -> void: _tune())
			# Then nopony counts any more.
			for i in range(6, _spots.size()):
				var secs := 3.4 + 4.2 * sqrt(float(i - 6) / maxf(1.0, _spots.size() - 6))
				_later(secs, func() -> void:
					_born[i] = _t
					if i % 5 == 0:
						_snd("improve/ding.wav", -8.0, 0.8 + 0.1 * (i / 5 % 8)))
			_later(6.6, func() -> void: _tune())
			_later(8.7, func() -> void: last.call("_dark", true, 0.6))}


## Her first morning. The house, the sun over the door, the five notes: as you had them.
func _newcomer(cin: Cinematic) -> void:
	_gray(0.0)
	player.visible = false
	var d: Transform3D = last.call("_door")
	var by := func(x: float, y: float, z: float) -> Vector3: return _g(d * Vector3(x, 0, z)) + Vector3(0, y, 0)
	var eye: Vector3 = by.call(0.0, 1.35, 15.0)
	# (Whoever has the place by the door now.)
	var boss := bool(last.get("boss"))
	var m: Npc = null
	if not boss:
		m = MayorIntroScript.make_mayor(self, by.call(0.0, 0.0, 11.6), null)
		m.set_physics_process(false)
		m.global_position = by.call(0.0, 0.0, 11.6)
		last.call("_face", m, eye)
		MayorIntroScript.wear(m, &"happy")
	else:
		ranch.call("_place_player", by.call(0.0, 0.05, 11.6), atan2(-d.basis.z.x, -d.basis.z.z))
	var there := func(on: bool) -> void:
		(player if boss else m).visible = on
	var tag := GameProps.bright(GameProps.make(&"home_tag"))
	add_child(tag)
	tag.visible = false
	var face_ := Basis(d.basis.x, Vector3.UP, d.basis.z).orthonormalized()
	last.call("_dark", false, 1.6)
	await cin.play([
		# (encounters/scenes/mayor_intro.gd, its third shot.)
		{"from": by.call(-4.0, 3.4, 13.0), "to": by.call(-1.4, 3.6, 7.2), "look": by.call(0, 2.2, 0), "look_to": by.call(0, 5.2, 0), "time": 5.6, "fov": 46.0, "as_framed": true, "sets": false,
			"call": func() -> void:
				there.call(false)
				_later(3.8, func() -> void: _tune())},
		{"from": eye, "look": by.call(0, 1.5, 11.6), "time": 4.8, "fov": 46.0, "ease": "hold", "as_framed": true, "sets": false,
			"call": func() -> void:
				there.call(true)
				if boss:
					# You have nothing to say. You never had.
					return
				_later(0.9, func() -> void:
					MayorIntroScript.wear(m, &"grin")
					MayorIntroScript.say(cin, m, &"hello", 2.6))},
		# It is for her. She leans in to see what is on it.
		{"from": eye, "look": by.call(0, 1.45, 11.6), "look_to": by.call(0, 1.38, 11.6), "time": 4.4, "fov": 46.0, "ease": "hold", "as_framed": true, "sets": false,
			"call": func() -> void:
				there.call(true)
				tag.visible = true
				var tw := Cinematic.cue(self)
				tw.tween_method(func(k: float) -> void:
					var p := by.call(0.0, 0.6, 12.9).lerp(eye + d.basis.z * -0.47 + Vector3(0, 0.05, 0), k) as Vector3
					tag.global_transform = Transform3D(face_ * Basis(Vector3.BACK, 0.25 * sin(k * 7.0) * (1.0 - k)), p), 0.0, 1.0, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				_later(2.5, func() -> void: _tune(true))
				_later(3.9, func() -> void: last.call("_dark", true, 0.45))},
	], {"freeze": [player], "host": ranch})
	await last.call("_dark", true, 0.05)
	player.visible = false
	if m != null:
		m.queue_free()
	tag.queue_free()


## Over what is left of the valley, going up.
func _names(cin: Cinematic, names: Array, music: Node) -> void:
	_gray(ALL)
	var roll := Credits.make(names)
	add_child(roll)
	if music != null:
		music.call("hold", &"ending_sad")
	last.call("_dark", false, 1.4)
	var secs: float = roll.call("seconds")
	await cin.play([
		{"from": _over(-30.0, 46.0, 88.0), "to": _over(-54.0, 96.0, 150.0), "look": _at(26.0, 0.0, 4.0), "look_to": _at(34.0, 0.0, 0.0), "time": secs, "fov": 56.0, "ease": "linear", "as_framed": true, "sets": false,
			"call": func() -> void: _later(secs - 1.2, func() -> void: last.call("_dark", true, 1.1))},
	], {"freeze": [player], "host": ranch})
	await last.call("_dark", true, 0.05)
	roll.queue_free()
	if music != null:
		music.call("hold", &"")
