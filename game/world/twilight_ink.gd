extends "res://world/kept_story.gd"
## INVISIBLE INK. Twilight's own story, once she lives with you. There is writing on the farm that only her light shows,
## and it is hers, and she does not remember it. You carry the light: what is under it is there, what is not is grass.
## Evening 1: hoofprints to her lost diary. Evening 2: somepony has been counting. Evening 3: it tells her to go back.
## The first one ends at the diary, on the grass, signed: you pick it up.
## At the end is a box of diaries, one page each. She asks the Princess, every time.
## What stays: a little mound, and the first words again, for the next time.

const CallsYou := preload("res://world/calls_you.gd")
const HOME := Vector2(-80.0, -21.0)
const MenuStyle := preload("res://ui/menu_style.gd")
const HornGlow := preload("res://systems/horn_glow.gd")
const INK := Color("a874ff")
## Her magic.
const LIGHT := Color("ee3d9c")
## How far the light shows it, and how far ahead of you it hangs.
const SHOWS := 2.7
const AHEAD := 1.5
const STEP := 1.15
const PAY := 60
const HEARD := 2.0
const TRAILS: Array = [
	[Vector2(-82.5, -19.0), Vector2(-87.5, -20.5), Vector2(-94.0, -19.5), Vector2(-91.0, -10.0), Vector2(-99.0, -13.5), Vector2(-96.0, -4.5), Vector2(-104.0, -8.0), Vector2(-104.0, -20.0)],
	[Vector2(-81.0, -18.0), Vector2(-86.5, -20.5), Vector2(-93.5, -15.0), Vector2(-97.5, -18.0), Vector2(-103.0, -9.0), Vector2(-96.0, -5.0), Vector2(-101.0, 1.0), Vector2(-110.0, -2.0), Vector2(-114.5, -11.0)],
	[Vector2(-83.0, -18.5), Vector2(-91.0, -18.5), Vector2(-95.0, -8.0), Vector2(-103.0, -12.0), Vector2(-104.5, -21.0), Vector2(-111.0, -18.0), Vector2(-103.5, -5.5), Vector2(-101.0, -1.0), Vector2(-107.5, 4.5), Vector2(-113.0, 3.0)]]
## What is written at each bend; the last is at the end of it.
const WORDS: Array = [
	["My diary:\nthis way!", "Left!", "Other left!", "", "Hop!", "", "Almost!", "Here it is!\nLove, Twilight"],
	["I count 40.", "", "39.", "39. I checked.", "", "38.", "37?", "36.", "Stop counting."],
	["Go back.", "You asked already.", "", "Turn around, Twilight.", "", "She will be nice about it.", "", "She is always nice.", "", "Fine."]]

## The probe reads these.
var want := Vector3.ZERO
var found := 0
var digs := false

var _marks: Array = []
var _orb: Node3D
var _home: Node3D
var _seen := {}
var _call_t := 0.0
var _quiet := 0.0
var _box: Node3D


func _init() -> void:
	name = "TwilightInk"
	HER = &"twilight"
	KEY = "ink"
	hour = 2
	card = "Twilight lost her diary"


func place() -> Vector2:
	return HOME


## The hoofprints of an evening: where, and which way each goes.
static func hoofs(day: int) -> Array:
	var out: Array = []
	var line: Array = TRAILS[day]
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var d := a.distance_to(b)
		var way := (b - a) / d
		var s := 1.5
		while s < d - 1.3:
			var side := 0.16 if out.size() % 2 == 0 else -0.16
			out.append([a + way * s + way.orthogonal() * side, way])
			s += STEP
	return out


## 1 right under the light, 0 out of it.
static func shown(far: float) -> float:
	return 1.0 - smoothstep(SHOWS * 0.55, SHOWS, far)


# --- the ink -------------------------------------------------------------------------------------------------------------

func _keep() -> void:
	var want_it := _has("ink_done") and state == OFF and _far(_g(HOME)) < 85.0
	if want_it and _home == null:
		_home = Node3D.new()
		add_child(_home)
		var end: Vector2 = TRAILS[2][-1]
		_prop(_home, &"tw_mound", _g(end + Vector2(1.2, 0.6)), 0.7)
		# Written again, and this one dry.
		var l := _word(WORDS[0][0], _g(TRAILS[0][0], 0.05), Vector2(-1, 0.6), _home)
		l.modulate.a = 0.5
	elif not want_it and _home != null:
		_home.queue_free()
		_home = null


static func _hoof() -> ArrayMesh:
	# A horseshoe, open at the back, lying flat; it goes -z.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		var pts: Array[Vector3] = []
		for k in 2:
			var u := float(i + k) / 14.0
			var a := lerpf(-2.35, 2.35, u)
			var w := 0.055 * (0.55 + 0.45 * sin(PI * u))
			for r: float in [0.17 + w, 0.17 - w]:
				pts.append(Vector3(sin(a) * r, 0, -cos(a) * r * 1.12))
		for q: int in [0, 2, 1, 1, 2, 3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(pts[q])
	return st.commit()


func _word(text: String, at: Vector3, way: Vector2, on: Node3D) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = MenuStyle.sign_font()
	l.font_size = 96
	l.pixel_size = 0.0052
	l.outline_size = 0
	l.modulate = INK
	l.shaded = false
	l.double_sided = true
	on.add_child(l)
	# Flat on the grass, and right way up for the one who walks it.
	l.global_transform = Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.y)) * Basis(Vector3.RIGHT, -PI * 0.5), at)
	return l


func _write() -> void:
	_marks = []
	var mesh := _hoof()
	for p: Array in hoofs(n):
		var m := MeshInstance3D.new()
		m.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(INK, 0.0)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_set.add_child(m)
		m.global_transform = Transform3D(Basis(Vector3.UP, atan2(-(p[1] as Vector2).x, -(p[1] as Vector2).y)), _g(p[0], 0.05))
		m.visible = false
		_marks.append([m, mat, m.global_position])
	var line: Array = TRAILS[n]
	for i in line.size():
		if WORDS[n][i] == "":
			continue
		var way: Vector2 = (line[i] - line[i - 1]) if i > 0 else (line[1] - line[0])
		var l := _word(WORDS[n][i], _g(line[i], 0.055), way, _set)
		l.modulate.a = 0.0
		l.visible = false
		_marks.append([l, null, l.global_position])


func _light(at: Vector3) -> void:
	for m: Array in _marks:
		var a := shown(Vector2(at.x - m[2].x, at.z - m[2].z).length())
		var node: Node3D = m[0]
		node.visible = a > 0.01
		if m[1] != null:
			(m[1] as StandardMaterial3D).albedo_color.a = a
		else:
			(node as Label3D).modulate.a = a


func _lay() -> void:
	her = StageActor.spawn(_set, HER, _g(HOME))
	her.face(_g(HOME + Vector2(3, 6)))
	her.express(&"worried", 0.0)
	_call_t = 1.0
	found = 0
	digs = false


func _struck() -> void:
	_marks = []
	_orb = null
	_box = null
	digs = false


# --- E -------------------------------------------------------------------------------------------------------------------

func offer(_from: Vector3) -> String:
	if her == null or Cinematic.is_playing():
		return ""
	if state == WAITS:
		return "help Twilight look" if _far(her.global_position) < 3.2 else ""
	if state == PLAY and digs:
		return ["pick up the diary", "", "dig"][n] if _far(want) < 2.4 else ""
	return ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	if state == WAITS:
		_begin()
	else:
		_end()
	return true


func _begin() -> void:
	state = BUSY
	her.face(player.global_position)
	await film([_on_her(4.8, 0.6, 2.7, func() -> void:
		her.express([&"happy", &"worried", &"worried"][n], 0.1)
		_after(0.5, func() -> void: _speak(["trail", "more", "last"][n], ["I left a trail! In invisible ink!", "There's more of it. Take the light.", "I think I told me not to."][n])))], her.global_position)
	if her == null:
		return
	her.clip(&"idle")
	_write()
	_orb = Node3D.new()
	_set.add_child(_orb)
	var ball := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.11
	s.height = 0.22
	ball.mesh = s
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = LIGHT.lightened(0.7)
	ball.material_override = mat
	_orb.add_child(ball)
	# A soft ring of light round it, always toward you.
	var halo := Sprite3D.new()
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	g.gradient.colors = PackedColorArray([Color(LIGHT.lightened(0.6), 0.95), Color(LIGHT, 0.45), Color(LIGHT, 0.0)])
	halo.texture = g
	halo.pixel_size = 0.016
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.shaded = false
	_orb.add_child(halo)
	var o := OmniLight3D.new()
	o.light_color = LIGHT.lightened(0.2)
	o.light_energy = 2.2
	o.omni_range = 3.6
	_orb.add_child(o)
	_orb.global_position = her.global_position + Vector3(0, 1.7, 0)
	# Her light: her horn burns as long as it is out.
	HornGlow.keep(her, _orb)
	SceneSound.play(ranch, &"okay_sparkle", -8.0)
	found = 0
	_seen = {}
	_quiet = 0.0
	want = _g(TRAILS[n][0])
	state = PLAY


func _process(delta: float) -> void:
	_t += delta
	if her == null or Cinematic.is_playing():
		return
	if state == WAITS:
		_call_t -= delta
		if _call_t <= 0.0 and _far(her.global_position) < 20.0 and CallsYou.may(ranch, her):
			_call_t = 11.0
			BarkScript.pop(her, ["Has anypony seen my diary?", "I keep finding my own notes.", "Why would I hide it from me?"][n], 3.2, HER)
	elif state == PLAY:
		_walk(delta)


func _walk(delta: float) -> void:
	# The light hangs ahead of where you look, and lags a little.
	var cam := get_viewport().get_camera_3d()
	var ahead := -cam.global_basis.z if cam != null else -player.global_basis.z
	if cam != null and cam.has_meta(&"forward"):
		ahead = cam.get_meta(&"forward")
	ahead = (ahead * Vector3(1, 0, 1)).normalized()
	var to := player.global_position + ahead * AHEAD + Vector3(0, 0.75 + 0.06 * sin(_t * 2.6), 0)
	_orb.global_position = _orb.global_position.lerp(to, 1.0 - exp(-5.0 * delta))
	_light(_orb.global_position)
	var line: Array = TRAILS[n]
	if digs:
		return
	want = _g(line[found])
	var near := Vector2(_orb.global_position.x, _orb.global_position.z).distance_to(line[found])
	_quiet += delta
	if near < HEARD:
		_quiet = 0.0
		SceneSound.play(ranch, &"pop_up", -12.0, 1.0 + 0.05 * found - 0.12 * n)
		found += 1
		if found >= line.size():
			if n == 0:
				digs = true
				_box = _prop(_set, &"tw_diary", _g(line[-1] + _side() * 0.5 + _way() * 0.75, 0.04), 0.5)
			elif n == 2:
				digs = true
				_box = _prop(_set, &"tw_box", want + Vector3(0, -0.34, 0), 0.4)
			else:
				_end()
	elif _quiet > 16.0:
		# Nothing for a while: the light itself leans the right way.
		_orb.global_position += (want - player.global_position).normalized() * delta * 4.0


func _open_words() -> void:
	super()
	_say_now("Follow the ink to her diary" if n == 0 else "Follow the ink")


func _way() -> Vector2:
	return (TRAILS[n][-1] - TRAILS[n][-2] as Vector2).normalized()


func _side() -> Vector2:
	return Vector2(-_way().y, _way().x)


func _end() -> void:
	state = BUSY
	digs = false
	var at := _g(TRAILS[n][-1])
	var line: Array = TRAILS[n]
	var way: Vector2 = (line[-1] - line[-2] as Vector2).normalized()
	var b := Vector3(way.x, 0, way.y)
	var side := Vector3(-way.y, 0, way.x)
	her.global_position = _g(line[-1] + way * 1.5)
	her.face(at - b * 4.0)
	ranch.call("_place_player", _g(line[-1] - way * 1.9 + Vector2(side.x, side.z) * 1.2, 0.05), atan2(-way.x, -way.y))
	_orb.global_position = at + Vector3(0, 1.25, 0) - side * 0.8
	for m: Array in _marks:
		if (m[2] as Vector3).distance_to(at) < 4.0:
			m[0].visible = true
			if m[1] != null:
				(m[1] as StandardMaterial3D).albedo_color.a = 0.9
			else:
				(m[0] as Label3D).modulate.a = 1.0
		else:
			m[0].visible = false
	# What it says, from over the one who walked here.
	var shots: Array = [{"from": at - b * 1.7 + Vector3(0, 2.7, 0), "to": at - b * 1.4 + Vector3(0, 2.4, 0), "look": at + b * 0.25, "time": 3.4, "fov": 44.0,
		"call": func() -> void:
			player.visible = false
			SceneSound.play(_cues, &"hush", -8.0)}]
	if n == 0:
		shots.append(_on_her(6.6, 0.6, 2.6, func() -> void:
			_orb.visible = false
			her.express(&"happy", 0.1)
			_after(0.5, func() -> void: _speak("mine", "That's my writing!"))
			_after(3.0, func() -> void: her.express(&"worried", 0.8))
			_after(3.6, func() -> void: _speak("when", "...When did I write that?"))))
	elif n == 1:
		shots.append(_on_her(6.8, -0.6, 2.6, func() -> void:
			_orb.visible = false
			her.express(&"worried", 0.1)
			_after(0.6, func() -> void: _speak("counting", "Somepony's been counting ponies."))
			_after(4.2, func() -> void:
				her.express(&"gasp", 0.1)
				_speak("me", "...It's me."))))
	else:
		shots = _box_shots(at, b, side)
	await film(shots, at)
	if her == null:
		return
	player.visible = true
	_pay(PAY + 40 * n)
	_light(Vector3(0, -999, 0))
	if _orb != null:
		_orb.queue_free()
		_orb = null
	her.clip(&"idle")
	her.face(player.global_position)
	_done()
	BarkScript.pop(her, ["I'll look into it. Tomorrow.", "Thirty-six. That can't be right.", "Good evening! Do I know you?"][n], 4.0, HER)


## The box. All of them, one page each. She writes to the Princess, and the Princess writes back.
func _box_shots(at: Vector3, b: Vector3, side: Vector3) -> Array:
	for m: Array in _marks:
		m[0].visible = false
	_orb.visible = false
	return [
		{"from": at - b * 1.9 + Vector3(0, 1.8, 0) + side * 0.5, "to": at - b * 1.5 + Vector3(0, 1.7, 0) + side * 0.3, "look": at + Vector3(0, 0.25, 0), "time": 5.4, "fov": 38.0,
			"call": func() -> void:
				player.visible = false
				SceneSound.play(_cues, &"rock_plonk", -8.0, 0.7)
				var tw := _box.create_tween()
				tw.tween_property(_box, "global_position:y", at.y, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				_after(1.6, func() -> void: _speak("ten", "Ten diaries. One page each."))},
		_on_her(9.6, 0.6, 2.6, func() -> void:
			her.express(&"worried", 0.1)
			_after(0.6, func() -> void: _speak("page", "Today I noticed the count is off."))
			_after(4.0, func() -> void: _speak("page2", "Today I noticed the count is off."))
			_after(7.2, func() -> void:
				her.express(&"sad", 0.6)
				_speak("every", "They all say that."))),
		_on_her(5.2, -0.5, 2.4, func() -> void:
			her.express(&"happy", 0.5)
			_after(0.7, func() -> void: _speak("ask", "I know! I'll ask the Princess!"))
			_after(3.6, func() -> void: SceneSound.play(ranch, &"okay_sparkle", -4.0))),
		# The answer comes from above.
		{"from": at - b * 4.6 + Vector3(0, 1.5, 0) + side * 2.2, "to": at - b * 4.2 + Vector3(0, 1.4, 0) + side * 2.0, "look": her.global_position + Vector3(0, 1.0, 0), "time": 4.6, "fov": 40.0,
			"call": func() -> void:
				her.clip(&"idle")
				her.express(&"happy", 0.0)
				_answer(her.global_position)},
		_on_her(6.4, 0.0, 2.3, func() -> void:
			her.express(&"neutral", 0.0)
			_after(2.4, func() -> void: her.express(&"happy", 0.3))
			_after(2.9, func() -> void: _speak("hi", "Hi! Have you seen my diary?")))]


## Gold, straight down, and warm. Then not.
func _answer(at: Vector3) -> void:
	var beam := Node3D.new()
	_set.add_child(beam)
	beam.global_position = at + Vector3(0, 7.0, 0)
	# Three shells, so its edge is soft.
	var mats: Array[StandardMaterial3D] = []
	for r: float in [0.55, 0.85, 1.15, 1.4]:
		var shell := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = r * 1.5
		c.bottom_radius = r
		c.height = 14.0
		c.cap_top = false
		c.cap_bottom = false
		c.radial_segments = 32
		shell.mesh = c
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_color = Color(1.0, 0.8, 0.38, 0.0)
		shell.material_override = mat
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.add_child(shell)
		mats.append(mat)
	var o := OmniLight3D.new()
	o.light_color = Color(1.0, 0.84, 0.5)
	o.light_energy = 0.0
	o.omni_range = 7.0
	beam.add_child(o)
	o.position.y = -5.4
	var shine := func(u: float) -> void:
		for i in mats.size():
			mats[i].albedo_color.a = u * [0.30, 0.18, 0.11, 0.07][i]
		o.light_energy = 6.0 * u
	var tw := beam.create_tween()
	tw.tween_interval(0.9)
	tw.tween_callback(func() -> void: SceneSound.play(_cues, &"okay_sparkle", 0.0, 0.7))
	tw.tween_method(shine, 0.0, 1.0, 0.35)
	tw.tween_interval(1.5)
	tw.tween_method(shine, 1.0, 0.0, 0.5)
	tw.tween_callback(beam.queue_free)
