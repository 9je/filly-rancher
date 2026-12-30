extends "res://world/kept_story.gd"
## THE NEEDLE. Rarity's own story, once she lives with you: a cloth too big to turn, so you run and she keeps the thread.
## The chalk shows a few steps ahead; the thread lies where you went, straight or not. From the grass you cannot tell
## what it is. Then the camera goes up.
## Day 1: a heart. Day 2: a star, and the wind is taking the chalk. Day 3: an order from Sunny Acres. It came chalked.
## What stays: the last one, on a line, its back to you.

const CallsYou := preload("res://world/calls_you.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const HornGlow := preload("res://systems/horn_glow.gd")

const FIELD := Vector2(-107.0, -17.2)
const W := 12.0
const D := 8.4
const STEP := 0.3
const OFF_BY := 0.62
const LOSE := 1.5
const AHEAD := 3.0
const PAY := 60
## How fast the wind takes the chalk on the second day, and its start.
const WIND := 3.0
const H := 1.8
const CLOTHS: Array[Color] = [Color("f7e6ef"), Color("dfeefb"), Color("f8dc72")]
const THREADS: Array[Color] = [Color("ef5fa0"), Color("6f5fd0"), Color("c22f3f")]

## The probe reads these: which stroke, how far along it, and where to go next.
var stroke := 0
var along := 0.0
var want := Vector3.ZERO
var stitches := 0
var crooked := 0
var gone := 0.0

var _lines: Array = []
var _cloth: Node3D
var _spool: Node3D
var _thread: MeshInstance3D
var _sewn: MultiMeshInstance3D
var _chalk: MultiMeshInstance3D
var _cue: Decal
var _sewn_to := 0.0
var _off := Vector2.ZERO
var _in := false
var _home: Node3D
var _call_t := 0.0
var _said := 0.0


func _init() -> void:
	name = "RarityThread"
	HER = &"rarity"
	KEY = "thread"
	card = "Rarity needs a needle"


func place() -> Vector2:
	return FIELD + Vector2(W * 0.5 + 1.2, 0.0)


## On the cloth: x to the right and y down, as from above.
func _at(p: Vector2, up := 0.05) -> Vector3:
	return _g(FIELD + p, up)


static func _curve(f: Callable, many: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in many + 1:
		out.append(f.call(float(i) / many))
	return out


## The strokes of a day, in the order they are sewn.
static func pattern(day: int) -> Array:
	if day == 0:
		var heart := _curve(func(u: float) -> Vector2:
			var a := PI + TAU * u
			return Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) * 0.185, 60)
		return [heart]
	if day == 1:
		var star := PackedVector2Array()
		for i in 6:
			var a := -PI * 0.5 + TAU * 2.0 * i / 5.0
			star.append(Vector2(cos(a), sin(a)) * 3.5 + Vector2(-0.4, 0.3))
		return [star, _curve(func(u: float) -> Vector2: return Vector2(4.4, -0.2) + Vector2(cos(TAU * u), sin(TAU * u)) * 0.95, 20)]
	# Four letters. Never two strokes of one after another.
	var l := func(k: int, pts: Array) -> PackedVector2Array:
		var o := PackedVector2Array()
		for p: Array in pts:
			o.append(Vector2(-5.05 + 2.7 * k + p[0], p[1] * H))
		return o
	return [
		l.call(2, [[2.0, 1], [0, 1], [0, -1]]), l.call(0, [[0, -1], [0, 1]]), l.call(1, [[1.5, 0], [0, 0]]),
		l.call(3, [[0, 1], [0, -1], [1.5, -1], [2, -0.7], [2, -0.3], [1.5, 0], [0, 0]]), l.call(0, [[0, 0], [2, 0]]),
		l.call(1, [[2, 1], [0, 1], [0, -1], [2, -1]]), l.call(0, [[2, 1], [2, -1]])]


static func length(line: PackedVector2Array) -> float:
	var d := 0.0
	for i in line.size() - 1:
		d += line[i].distance_to(line[i + 1])
	return d


static func point(line: PackedVector2Array, s: float) -> Vector2:
	for i in line.size() - 1:
		var d := line[i].distance_to(line[i + 1])
		if s <= d:
			return line[i].lerp(line[i + 1], s / maxf(d, 0.001))
		s -= d
	return line[-1]


# --- what lies there ---------------------------------------------------------------------------------------------------

func _keep() -> void:
	var want_it := _has("thread_done") and state == OFF and _far(_g(FIELD)) < 85.0
	if want_it and _home == null:
		_home = Node3D.new()
		add_child(_home)
		var at := FIELD + Vector2(-5.6, -4.6)
		_prop(_home, &"rr_line", _g(at), PI * 0.5 + 0.35, 1.0)
		# Its back to the house: the letters are the wrong way round from there.
		var c := _sheet(_home, 2, 0.4)
		c.global_transform = Transform3D(Basis(Vector3.UP, -PI * 0.5 + 0.35) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.4, 1.0, 0.4)), _g(at, 1.42))
		var stitches: Array[Transform3D] = []
		for line: PackedVector2Array in pattern(2):
			var s := 0.0
			while s < length(line):
				var p := point(line, s)
				var way := point(line, s + 0.05) - p
				for side: float in [1.0, -1.0]:
					stitches.append(Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.y)), Vector3(p.x, 0.04 * side, p.y)))
				s += STEP
		_stitch_on(c, stitches)
	elif not want_it and _home != null:
		_home.queue_free()
		_home = null


func _sheet(on: Node3D, day: int, size := 1.0) -> Node3D:
	var c := _prop(on, &"rr_cloth", Vector3.ZERO, 0.0, size)
	GameProps.tint(c, CLOTHS[day], 0.0)
	return c


## (All of them one thing to draw: two hundred nodes, each with a mesh and a material of its own, were 12 to 19 ms.)
func _stitch_on(c: Node3D, at: Array[Transform3D]) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _dash()
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = THREADS[2]
	m.material_override = mat
	c.add_child(m)


static func _dash(size := 1.0) -> CapsuleMesh:
	var k := CapsuleMesh.new()
	k.radius = 0.075 * size
	k.height = 0.27 * size
	k.radial_segments = 8
	k.rings = 2
	return k


func _many(c: Color, count: int, glow := 0.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _dash()
	mm.instance_count = count
	mm.visible_instance_count = 0
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 1.0
	if glow > 0.0:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	i.material_override = mat
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_set.add_child(i)
	i.global_transform = Transform3D.IDENTITY
	i.custom_aabb = AABB(_g(FIELD) - Vector3(8, 2, 8), Vector3(16, 4, 16))
	return i


## A dash lying along `way`.
static func _lie(at: Vector3, way: Vector2) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.y)) * Basis(Vector3.RIGHT, PI * 0.5), at)


func _lay() -> void:
	_cloth = _sheet(_set, n)
	_cloth.global_position = _g(FIELD, 0.02)
	_spool = _prop(_set, &"rr_spool", _g(place() + Vector2(0.3, 2.0)), 0.4)
	GameProps.tint(_spool, THREADS[n], 0.0)
	_prop(_set, &"rr_pins", _g(place() + Vector2(0.9, -1.7)), 1.0)
	her = StageActor.spawn(_set, HER, _g(place() + Vector2(0.4, 0)))
	her.face(_g(place() + Vector2(8, 3)))
	her.express(&"happy", 0.0)
	_call_t = 1.0
	_lines = pattern(n)


func _struck() -> void:
	_cloth = null
	_thread = null
	_sewn = null
	_chalk = null
	_cue = null


# --- E -----------------------------------------------------------------------------------------------------------------

func offer(_from: Vector3) -> String:
	if state == WAITS and her != null and not Cinematic.is_playing() and _far(her.global_position) < 3.2:
		return "be Rarity's needle"
	return ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	_begin()
	return true


func _begin() -> void:
	state = BUSY
	her.face(player.global_position)
	await film([_on_her(4.4, 0.6, 2.8, func() -> void:
		her.express([&"happy", &"worried", &"grin"][n], 0.1)
		_after(0.5, func() -> void: _speak(["needle", "wind", "order"][n], ["You be the needle, darling.", "The wind! It's taking my chalk!", "An order! From Sunny Acres!"][n])))], her.global_position)
	if her == null:
		return
	her.clip(&"idle")
	her.face(_g(FIELD))
	_thread = _rope_mesh()
	(_thread.material_override as StandardMaterial3D).albedo_color = THREADS[n]
	_sewn = _many(THREADS[n], 420)
	_chalk = _many(Color(1, 1, 1) if n < 2 else Color("fffbe8"), 24, 1.0)
	_cue = GroundCue.make(Color(1.0, 0.85, 0.35), 0.6)
	_set.add_child(_cue)
	stroke = 0
	along = 0.0
	stitches = 0
	crooked = 0
	gone = -5.0
	_in = false
	state = PLAY


func _process(delta: float) -> void:
	_t += delta
	if her == null or Cinematic.is_playing():
		return
	if state == WAITS:
		_call_t -= delta
		if _call_t <= 0.0 and _far(her.global_position) < 20.0 and CallsYou.may(ranch, her):
			_call_t = 11.0
			BarkScript.pop(her, ["I need a very big needle.", "Quickly! Before the wind!", "They even chalked it for me."][n], 3.2, HER)
	elif state == PLAY:
		_sew(delta)


func _sew(delta: float) -> void:
	var line: PackedVector2Array = _lines[stroke]
	# She pays it out to you.
	HornGlow.keep(her, _spool, [_spool])
	var long := length(line)
	var me := player.global_position
	var here := Vector2(me.x, me.z) - FIELD
	if not _in:
		want = _at(line[0])
		if here.distance_to(line[0]) < 0.7:
			_in = true
			gone = -1.2
			_sewn_to = 0.0
			_off = here - line[0]
			SceneSound.play(ranch, &"okay_sparkle", -14.0, 1.2)
	else:
		# As far along as the nearest of what is just ahead.
		var best := along
		var near := here.distance_to(point(line, along))
		for i in 9:
			var s := minf(long, along + 0.16 * i)
			var d := here.distance_to(point(line, s))
			if d < near:
				near = d
				best = s
		along = best
		want = _at(point(line, minf(long, along + 0.7)))
		_off = _off.lerp((here - point(line, along)).limit_length(1.2), 1.0 - exp(-6.0 * delta))
		while _sewn_to + STEP <= along:
			_sewn_to += STEP
			_stitch(line, near)
		if near > LOSE and _said <= 0.0:
			_said = 5.0
			BarkScript.pop(her, "Darling. The line.", 1.8, HER)
		if n == 1:
			# The wind takes it, from where it began.
			gone += delta * WIND
			if gone > along + 0.4:
				gone = along - 1.0
				crooked += 3
				SceneSound.play(ranch, &"letters_flutter", -6.0)
				if _said <= 0.0:
					_said = 5.0
					BarkScript.pop(her, "Faster, darling! Faster!", 1.8, HER)
		if along >= long - 0.25:
			while _sewn_to + STEP * 0.5 <= long:
				_sewn_to += STEP
				_stitch(line, near)
			_in = false
			along = 0.0
			gone = 0.0
			stroke += 1
			SceneSound.play(ranch, &"pop_up", -10.0, 1.0 + 0.06 * stroke)
			if stroke >= _lines.size():
				_finish()
				return
	_said -= delta
	_mark()
	_draw(_thread, _spool.global_position + Vector3(0, 0.75, 0), _mouth(), 0.5, 0.0, 0.022)


## She pulls it straight as she goes: what you did wrong is still there, but it can be read.
func _stitch(line: PackedVector2Array, off: float) -> void:
	var k := _sewn.multimesh.visible_instance_count
	if k >= 420:
		return
	var s := _sewn_to - STEP * 0.5
	var at := point(line, s) + _off * 0.38
	_sewn.multimesh.set_instance_transform(k, _lie(_at(at, 0.085), point(line, s + 0.1) - point(line, maxf(0.0, s - 0.1))))
	_sewn.multimesh.visible_instance_count = k + 1
	stitches += 1
	crooked += int(off > OFF_BY)
	SceneSound.play(ranch, &"tw_wiggle", -30.0, 1.9 if off <= OFF_BY else 1.2)


## The chalk: only what is just ahead; when the needle is up, where it goes in.
func _mark() -> void:
	var mm := _chalk.multimesh
	var k := 0
	var line: PackedVector2Array = _lines[stroke]
	var long := length(line)
	var s := ceilf(along / 0.5) * 0.5
	while _in and s < minf(long, along + AHEAD) and k < 24:
		mm.set_instance_transform(k, _lie(_at(point(line, s), 0.06), point(line, minf(long, s + 0.1)) - point(line, maxf(0.0, s - 0.1))))
		k += 1
		s += 0.5
	mm.visible_instance_count = k
	_cue.visible = not _in
	_cue.global_position = _at(line[0]) if not _in else want


func _finish() -> void:
	state = BUSY
	_chalk.multimesh.visible_instance_count = 0
	_cue.visible = false
	(_thread.mesh as ImmediateMesh).clear_surfaces()
	var c := _g(FIELD)
	var fair := stitches > 0 and float(crooked) / stitches < 0.35
	HornGlow.fade(her)
	her.global_position = _g(FIELD + Vector2(W * 0.5 + 1.1, 0.4))
	her.face(_g(FIELD))
	ranch.call("_place_player", _g(FIELD + Vector2(W * 0.5 + 2.4, 1.5), 0.05), PI * 0.5)
	var shots: Array = [
		# From the grass it is only thread.
		{"from": _g(FIELD + Vector2(1.2, 5.6), 1.25), "to": _g(FIELD + Vector2(1.6, 5.2), 1.25), "look": _g(FIELD + Vector2(5.6, 0.6), 0.75), "time": 3.2, "fov": 44.0,
			"call": func() -> void:
				her.express(&"happy", 0.1)
				_after(0.5, func() -> void: _speak("voila", "And... voila!"))},
		{"from": c + Vector3(0, 3.2, 7.4), "to": c + Vector3(0, 11.6, 2.6), "look": c + Vector3(0, 0, 0.25), "time": 3.4 if n < 2 else 4.2, "fov": 48.0,
			"call": func() -> void:
				SceneSound.play(_cues, &"okay_sparkle" if n < 2 else &"hush", -4.0)},
		{"from": c + Vector3(0, 11.6, 2.6), "to": c + Vector3(0, 11.2, 2.5), "look": c + Vector3(0, 0, 0.25), "time": 3.0 if n < 2 else 5.0, "fov": 48.0, "ease": "linear"},
	]
	if n == 2:
		shots.append(_on_her(8.4, 0.6, 2.7, func() -> void:
			her.face(_g(FIELD + Vector2(W * 0.5 - 1.0, 9.0)))
			her.express(&"gasp", 0.05)
			_after(2.6, func() -> void: her.express(&"worried", 0.8))
			_after(4.0, func() -> void:
				_speak("spacing", "...The spacing is dreadful."))
			_after(6.8, func() -> void: her.express(&"sad", 1.0))))
	else:
		shots.append(_on_her(3.8, 0.6, 2.7, func() -> void:
			her.express(&"happy" if fair else &"worried", 0.1)
			_after(0.4, func() -> void:
				if fair:
					_speak("divine", "Divine!")
				else:
					_speak("rustic", "We'll call it... rustic."))))
	# She turns before the lens is set, not after.
	var last: Dictionary = shots[-1]
	var frame: Callable = last["setup"]
	last["setup"] = func() -> Dictionary:
		her.face(_g(FIELD + Vector2(W * 0.5 - 1.0, 9.0)))
		return frame.call()
	await film(shots, c)
	if her == null:
		return
	_pay(PAY + (30 if fair else 0) + 40 * n)
	her.clip(&"idle")
	_done()
	BarkScript.pop(her, ["Tomorrow, something daring.", "One more order. A big one.", "I shan't be sending it back."][n], 3.8, HER)
