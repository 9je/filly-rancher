extends "res://world/improve.gd"
## A SECOND SHIFT (docs/IMPROVEMENTS.md): the big press at Sunny Acres, and you have the lever. There is a paper
## screen along the belt, for privacy, and a lantern behind it.
##   E   the press comes down
## They come one step a beat, and one a beat bites somewhere in the hall already: press when a shadow is on the
## printed sun. Two side by side are two jars. Some stop short and think, and come half a beat late. The one with
## the hat and the broom works here.
## The belt gets quicker. Then it all stops, and there is one more, and she is small. Press or do not.
## Nothing is ever seen but the paper: a shadow, a thud, a color in a jar, a bow on the belt.

const Works := preload("res://world/rainbow_factory.gd")

const BEAT := 1.5
## Which press is yours, and how far along the hall the paper hangs.
const MINE := 2
const PAPER_Z := 44.4
const PAPER := Vector3(3.9, 1.55, PAPER_Z)
const WIDE := 8.4
const MARK := 1.8
const STEP := 1.4
const NEAR_ := 0.13
const FAIR := 0.27
const MESSY := 0.42

enum { PONY, STAFF, SMALL }

## [beat, how many, staff?]. A half is somepony who stopped to think.
const SONG: Array = [
	[5, 1], [7, 1], [9, 1], [10, 1], [12, 2], [14, 1], [15, 0], [16, 1], [17, 1],
	[19.5, 1], [21, 1], [22, 1], [23.5, 1], [25, 2], [26, 0], [27, 1], [28, 1], [29.5, 1], [31, 1], [32, 1],
	[34, 1], [35, 1], [36, 2], [37.5, 1], [39, 1], [40, 0], [41, 1], [42, 1], [43.5, 1], [45, 1], [46, 1], [47, 1], [48, 2]]
## The belt's pace from which beat.
const PACE: Array = [[0, 1.0], [10, 1.08], [18, 1.2], [26, 1.32], [33, 1.45], [41, 1.6]]
const LAST := 53.0
const WAITS := 9.0

var works: Node3D
var got := 0
var perfect := 0
var missed := 0
var kevins := 0
var beat := 0.0
var _from := 0.0
var _mat: ShaderMaterial
var _who: Array[Dictionary] = []
var _next_one := 0
var _shelf_at := Vector3.ZERO
var _ram := 0.0
var _ram_t := 9.0
var _flush := 0.0
var _color := Color.WHITE
var _bows: Array[Array] = []
var _late := 0.0
var _quiet := false
var _small_t := -1.0
var _lamp: OmniLight3D
var _colors: Array[Color] = []
var _mayor_t := 0.0
var _empty := 0


func id() -> StringName:
	return &"press"


func may() -> bool:
	return true


func keys() -> String:
	return "%s  press" % key(&"interact")


func _w(x: float, y: float, z: float) -> Vector3:
	return works.call("at", x, y, z)


func _lay() -> void:
	works = ranch.call("rainbow_factory")
	works.call("enter", Vector3(9.0, 0.05, PAPER_Z), PI * 0.5)
	player.visible = false
	fov = 54.5
	_scrub(1.0)
	got = 0
	perfect = 0
	missed = 0
	kevins = 0
	_empty = 0
	_who.clear()
	_bows.clear()
	_colors.clear()
	_next_one = 0
	_quiet = false
	_small_t = -1.0
	_ram_t = 9.0
	_flush = 0.0
	var stuck: Array[float] = [Works.FACE_UP, Works.FACE_UP, Works.FACE_UP, -1.0, -1.0]
	works.set("stuck", stuck)
	works.set("hurry", 1.0)
	prop(&"imp_screen", _w(PAPER.x, PAPER.y, PAPER.z), PI * 0.5)
	var q := QuadMesh.new()
	q.size = Vector2(WIDE, 2.2)
	var paper := MeshInstance3D.new()
	paper.mesh = q
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/paper_screen.gdshader")
	_mat.set_shader_parameter(&"shadows", load("res://assets/textures/improve/paper_shadows.png"))
	paper.material_override = _mat
	paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_set.add_child(paper)
	paper.global_position = _w(PAPER.x, PAPER.y + 1.3, PAPER.z)
	paper.rotation.y = PI * 0.5
	_shelf_at = _w(PAPER.x + 0.62, PAPER.y - 0.02, PAPER.z)
	prop(&"imp_shelf", _shelf_at, PI * 0.5)
	prop(&"imp_podium", _w(PAPER.x + 1.2, 1.5, PAPER_Z - 5.15), PI * 0.5 + 0.35)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.84, 0.56)
	_lamp.light_energy = 1.6
	_lamp.omni_range = 7.0
	_set.add_child(_lamp)
	_lamp.global_position = _w(PAPER.x + 2.6, 3.6, PAPER_Z - 1.0)
	for k: Array in [[&"spark", &"imp_bit_chunk", Color("ffd36b")], [&"wood", &"imp_bit_plank", Color("d9a765")]]:
		smash.call("kind", k[0], k[1], k[2], 24)
	smash.set("ground", func(_x: float, _z: float) -> float: return Works.ORIGIN.y)
	she(_w(PAPER.x + 1.2, 1.5, PAPER_Z - 5.15), _w(9.0, 1.5, PAPER_Z - 1.0))
	_rig.global_position = _w(10.4, 3.55, PAPER_Z - 1.2)
	_aim.global_position = _w(PAPER.x, 2.85, PAPER_Z - 1.2)
	_paint()


func _hello() -> Array:
	return [
		{"from": _w(8.6, 5.0, 33.5), "to": _w(8.9, 4.4, 36.0), "look": _w(2.0, 2.6, 46.0), "time": 3.2, "fov": 52.0,
			"call": func() -> void:
				snd("whistle", _w(6, 6, 40), 0.0)
				says("We're a few hooves short tonight.", 0.7)},
		{"from": _w(8.4, 2.9, 40.6), "to": _w(8.0, 2.8, 41.4), "look": _w(PAPER.x, 2.7, PAPER_Z + 1.0), "time": 3.0, "fov": 46.0,
			"call": func() -> void: says("The paper is for privacy, dear.", 0.3)},
	]


## Beats since you took the lever, on the hall's own clock.
func _beat() -> float:
	return float(works.get("_t")) / BEAT - _from


func _step(dt: float) -> void:
	if t <= dt * 1.5:
		_from = floorf(float(works.get("_t")) / BEAT)
	beat = minf(_beat(), LAST) if _quiet else _beat()
	var pace := 1.0
	for p: Array in PACE:
		if beat >= float(p[0]):
			pace = p[1]
	works.set("hurry", pace)
	if _tune != null and is_instance_valid(_tune):
		_tune.pitch_scale = 0.8 * pace
	while _next_one < SONG.size() and float(SONG[_next_one][0]) - beat < 7.0:
		var e: Array = SONG[_next_one]
		_next_one += 1
		for k in maxi(1, int(e[1])):
			_who.append({"at": float(e[0]), "kind": STAFF if int(e[1]) == 0 else PONY, "cell": 4 if int(e[1]) == 0 else (_next_one * 3 + k * 2) % 4, "pair": k, "gone": -1.0, "seen": false, "tall": 1.0})
	_press(dt)
	_walk(dt)
	if beat > 49.2 and not _quiet:
		_hush()
	if _quiet:
		_the_last(dt)
	_paint()


## Everything holds its breath.
func _hush() -> void:
	_quiet = true
	_tune_down(0.25)
	snd("groan", _w(0, 4, 50), -4.0)
	works.set("stuck", [Works.FACE_UP, Works.FACE_UP, Works.FACE_UP, Works.FACE_UP, Works.FACE_UP] as Array[float])
	_who.append({"at": LAST, "kind": SMALL, "cell": 5, "pair": 0, "gone": -1.0, "seen": false, "tall": 1.0})
	Cinematic.shared(get_tree()).line("")


func _the_last(dt: float) -> void:
	var small := _who.filter(func(w: Dictionary) -> bool: return w.kind == SMALL)
	if small.is_empty():
		return
	if beat >= LAST and _small_t < 0.0:
		_small_t = 0.0
		works.call("hold_belt", true)
	if _small_t < 0.0:
		return
	_small_t += dt
	if float(small[0].gone) >= 0.0:
		return
	if _small_t > 3.0 and _small_t - dt <= 3.0:
		Cinematic.shared(get_tree()).line(keys())
	if _small_t > WAITS:
		says("I've got it, dear.")
		after(1.1, func() -> void: _bite_the_last(small[0]))
		_small_t = -1000.0


func _bite_the_last(w: Dictionary) -> void:
	if float(w.gone) >= 0.0:
		return
	_ram_t = 0.0
	w.gone = 0.0
	_color = Color("ffe9a8")
	_flush = 0.55
	snd("res://assets/audio/scenes/factory/slam_1.wav", _w(0, 2, Works.PRESS_Z[MINE]), -9.0, 1.25)
	after(0.7, func() -> void: _jar(_color, 0.62))
	after(0.9, func() -> void: _bow(Color("ff8fb8"), 0.6))
	after(0.5, func() -> void: works.call("hold_belt", false))
	works.set("hurry", 0.6)
	well = clampf(float(got) / 36.0 * 0.7 + float(perfect) / 36.0 * 0.4 - kevins * 0.05 - _empty * 0.01, 0.0, 1.0)
	after(3.6, func() -> void: done_ = true)


# --- the press ----------------------------------------------------------------------------------------------------

static func ram_at(s: float) -> float:
	if s < 0.09:
		return lerpf(Works.FACE_UP, Works.FACE_DOWN, (s / 0.09) ** 2)
	if s < 0.26:
		return Works.FACE_DOWN + 0.03 * absf(sin(s * 60.0))
	return lerpf(Works.FACE_DOWN, Works.FACE_UP, smoothstep(0.26, 0.62, s))


func _press(dt: float) -> void:
	_ram_t += dt
	_flush = maxf(0.0, _flush - dt * 1.7)
	(works.get("stuck") as Array)[MINE] = ram_at(_ram_t)
	if not pressed(&"interact") or _ram_t < 0.42 or _small_t < -1.0:
		return
	if _quiet and _small_t < 0.4:
		return
	_ram_t = 0.0
	for w in _who:
		if w.kind == SMALL and float(w.gone) < 0.0:
			_bite_the_last(w)
			return
	_down()


## How near the beat: 2 dead on, 1 near enough, 0 a mess, -1 not under it at all.
static func judge(off_secs: float) -> int:
	var o := absf(off_secs)
	return 2 if o <= NEAR_ else (1 if o <= FAIR else (0 if o <= MESSY else -1))


func _down() -> void:
	var secs := BEAT / float(works.get("hurry"))
	var under := _who.filter(func(w: Dictionary) -> bool: return float(w.gone) < 0.0 and judge((float(w.at) - beat - 0.04) * secs) >= 0)
	var p := _w(0, 2.0, Works.PRESS_Z[MINE])
	if under.is_empty():
		_empty += 1
		snd("clunk_1", p, -2.0)
		snd("oops", p, -8.0)
		kick(0.12)
		return
	var how := judge((float(under[0].at) - beat - 0.04) * secs)
	snd("res://assets/audio/scenes/factory/slam_%d.wav" % (1 + randi() % 3), p, 4.0, 1.0 if how == 2 else 0.9)
	kick([0.22, 0.32, 0.46][how])
	smash.call("dust", _w(2.6, 1.5, Works.PRESS_Z[MINE]), 0.6, Color(1.0, 0.93, 0.85))
	for w: Dictionary in under:
		w.gone = 0.0
		if w.kind == STAFF:
			_kevin()
			continue
		got += 1
		perfect += int(how == 2)
		_color = _coat(got)
		_flush = 1.0
		var c := _color
		var full := [0.55, 0.85, 1.0][how] as float
		after(0.16 + 0.14 * int(w.pair), func() -> void: _jar(c, 1.0, full))
		after(0.3 + 0.2 * int(w.pair), func() -> void: _bow(c.lerp(Color.WHITE, 0.35), 1.0))
	if how == 2:
		snd("ding", _shelf_at, -4.0, 1.0 + 0.04 * mini(perfect, 12))
		if perfect in [6, 14, 24]:
			calls({6: "What a sense of rhythm!", 14: "Lovely color, that one.", 24: "You were MADE for this!"}[perfect], 1.8)
			snd("clap", mayor.global_position, 0.0)


func _kevin() -> void:
	kevins += 1
	snd("oops", _shelf_at, -2.0)
	_color = Color("9a9a90")
	_flush = 0.7
	calls("That was Kevin, dear." if kevins == 1 else ("That was the new Kevin." if kevins == 2 else "I'll put up a notice."), 2.2)
	for id_: StringName in [&"imp_broom", &"imp_hat"]:
		var n := prop(id_, _w(0.5, 3.4, Works.PRESS_Z[MINE] + 0.6))
		smash.call("chuck", n, Vector3(5.4, 8.5, -2.0 - randf() * 2.0), Vector3(3, 2, 7))


static func _coat(i: int) -> Color:
	var ids: Array = RecitalScript.COLORS.keys()
	var c := Color(str((RecitalScript.COLORS[ids[(i * 7) % ids.size()]] as Array)[i % 2]))
	return Color.from_hsv(c.h, clampf(c.s * 1.6 + 0.12, 0.35, 0.9), maxf(c.v, 0.85))


## Where the `i`th stands, from the press end on; a second row in front of the first.
func _place(i: int) -> Vector3:
	return _shelf_at + Vector3(0.1 if i % 2 else -0.08, 0.0, WIDE * 0.5 - 0.2 - 0.205 * i)


func _jar(c: Color, size: float, full := 1.0) -> void:
	var i := _colors.size()
	_colors.append(c)
	var j := bright(GameProps.make(&"color_jar"))
	_set.add_child(j)
	GameProps.tint(j, c, 0.75)
	var s := 1.35 * size
	# (The small one stands by itself.)
	j.global_position = _place(i) if size > 0.9 else _shelf_at + Vector3(0.16, 0.0, WIDE * 0.5 - 0.2 - 0.205 * (i + 1.7))
	j.rotation.y = PI * 0.5 + 0.2 * sin(i * 2.1)
	j.scale = Vector3.ONE * 0.05
	var sw := j.find_child("Swirl", true, false) as Node3D
	if sw != null:
		sw.scale.y = 0.05
		sw.create_tween().tween_property(sw, "scale:y", full, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	j.create_tween().tween_property(j, "scale", Vector3.ONE * s, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	snd("fill_%d" % (1 + i % 3), j.global_position, -3.0, 1.0 if size > 0.9 else 1.5)
	after(0.4, func() -> void: snd("cork", _place(i), -8.0, 0.9 + randf() * 0.3))


## Out at the far end of the paper.
func _bow(c: Color, size: float) -> void:
	var b := GameProps.make(&"ribbon_bow")
	_set.add_child(b)
	GameProps.tint(b, c)
	b.scale = Vector3.ONE * 1.5 * size
	b.rotation = Vector3(-0.9, PI * 0.5 + randf_range(-0.5, 0.5), 0)
	_bows.append([b, float(works.call("belt_now"))])


func _walk(dt: float) -> void:
	for i in range(_who.size() - 1, -1, -1):
		var w := _who[i]
		if float(w.gone) >= 0.0:
			w.gone += dt
			if w.gone > 0.5:
				_who.remove_at(i)
			continue
		if w.kind == PONY and not bool(w.seen) and (beat - float(w.at)) * BEAT > 0.62:
			w.seen = true
			missed += 1
			if missed in [2, 7]:
				calls("The next one will get her." if missed == 2 else "Do keep up, dear.", 1.8)
		if beat - float(w.at) > 3.0:
			_who.remove_at(i)
	for b in _bows:
		var n: Node3D = b[0]
		if is_instance_valid(n):
			var z := Works.PRESS_Z[MINE] + 0.3 + float(works.call("belt_now")) - float(b[1])
			n.global_position = _w(0.6, 1.42, z)
			n.visible = z < 58.0


## How far from the printed sun, in metres, `b` beats before (or after) hers.
static func off_mark(b: float) -> float:
	# One step a beat, over before the beat is: as the belt goes.
	var n := floorf(b)
	return (n + smoothstep(0.23, 0.8, b - n)) * STEP


func _paint() -> void:
	var out: Array[Vector4] = []
	for w in _who:
		if out.size() >= 8:
			break
		var b := beat - float(w.at)
		var x := MARK - off_mark(b) - (0.62 if int(w.pair) else 0.0)
		if x > WIDE + 1.6 or x < -1.6:
			continue
		var into := b - floorf(b)
		var up := 0.09 * absf(sin(clampf((into - 0.23) / 0.57, 0.0, 1.0) * TAU))
		var tall: float = w.tall
		if float(w.gone) >= 0.0:
			tall = maxf(0.02, 1.0 - float(w.gone) / 0.07)
			if float(w.gone) > 0.3:
				continue
		elif w.kind == SMALL and _small_t >= 0.0:
			# She waves.
			up = 0.05 * absf(sin(_small_t * 7.0)) * float(fmod(_small_t, 2.6) < 1.0)
		out.append(Vector4(x, float(w.cell), up, tall))
	while out.size() < 8:
		out.append(Vector4(0, -1, 0, 0))
	_mat.set_shader_parameter(&"who", out)
	_mat.set_shader_parameter(&"face", ram_at(_ram_t) - PAPER.y - 0.2)
	_mat.set_shader_parameter(&"color", _color)
	_mat.set_shader_parameter(&"flush", _flush)
	_mat.set_shader_parameter(&"bite", Vector2(MARK, 1.45))
	_mat.set_shader_parameter(&"dim", 1.0 if _quiet else 0.0)


func _bye() -> Array:
	var z := Works.PRESS_Z[MINE] + 3.2
	works.call("hold_belt", false)
	return [
		{"from": _w(0.5, 2.5, z + 2.5), "to": _w(0.4, 2.2, z + 2.1), "look": _w(0.2, 1.75, z - 1.2), "look_to": _w(0.3, 1.4, z - 0.4), "time": 4.2, "fov": 40.0,
			"call": func() -> void:
				Cinematic.shared(get_tree()).line("")
				# The small one, by itself.
				for b in _bows:
					(b[0] as Node3D).visible = false
				if _bows.is_empty():
					return
				var last: Node3D = _bows[-1][0]
				_bows.clear()
				last.visible = true
				last.rotation = Vector3(-0.35, 0.35, 0)
				last.global_position = _w(0.4, 1.42, z - 1.4)
				last.create_tween().tween_property(last, "global_position:z", _w(0, 0, z + 0.3).z, 2.6)},
		{"from": _shelf_at + Vector3(3.2, 0.75, 1.5), "to": _shelf_at + Vector3(2.4, 0.65, -2.6), "look": _shelf_at + Vector3(0, 0.25, 0.8), "look_to": _shelf_at + Vector3(0, 0.25, -3.3), "time": 5.0, "fov": 44.0,
			"call": func() -> void:
				snd("claps", mayor.global_position, 0.0)
				says("And that is the quota! Take a bow.", 0.6)},
	]


## Nothing on the belt but bows. (It is a small one that goes by last.)
func _scrub(on: float) -> void:
	var m := works.get("_belt_mat") as ShaderMaterial
	if m != null:
		m.set_shader_parameter(&"clean", on)


func _strike() -> void:
	if works == null:
		return
	if done_:
		imp.call("story").call("set_var", "imp_jars", _colors.size())
	_scrub(0.0)
	works.call("hold_belt", false)
	works.set("stuck", [-1.0, -1.0, -1.0, -1.0, -1.0] as Array[float])
	works.set("hurry", 1.0)
	works.call("leave")
	_who.clear()
	_bows.clear()


# --- for good -----------------------------------------------------------------------------------------------------

const CART := Vector3(-80.6, 0, -6.2)
const CART_YAW := 1.45


## Fresh today: a stall by the road, and it glows.
func left(on: Node3D) -> void:
	var at := g(CART)
	var c := prop(&"imp_cart", at, CART_YAW, 1.0, on)
	solid(on, at, Vector3(2.7, 2.4, 1.3), CART_YAW)
	var n := clampi(int(imp.call("num", "imp_jars", 21)), 6, 21)
	for i in n:
		var j := bright(GameProps.make(&"color_jar"))
		c.add_child(j)
		var row := i / 7
		j.position = Vector3(-1.02 + 0.34 * (i % 7), [0.755, 1.105, 1.455][row], [0.44, 0.12, -0.2][row])
		j.rotation.y = 0.3 * sin(i * 1.7)
		var small := i == n - 1
		j.scale = Vector3.ONE * (0.55 if small else 0.95)
		GameProps.tint(j, Color("ffe9a8") if small else _coat(i + 1), 0.7)


func views() -> Array:
	var at := g(CART)
	var f := Basis(Vector3.UP, CART_YAW)
	return [[at + f * Vector3(0.8, 1.9, 4.4), at + Vector3(0, 1.4, 0)], [at + f * Vector3(5.0, 3.0, 9.0), at + Vector3(0, 1.4, 0)]]
