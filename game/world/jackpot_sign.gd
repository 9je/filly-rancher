extends Node3D
## THE JACKPOT SIGN OVER THE SLOTS (owner 2026-12-26, Q32). It was two lines of type and a dark sheet laid flat against
## the wall, and the wall is not flat: the frames and the columns stood out through them, JACKPOT was cut in half by a
## gold moulding and the sheet showed at either side of a red panel. A sign with a body now, hung out in front of the
## columns and tipped to the floor: a box with a gold rim, bulbs that run round it, raised letters, the pot in a dark
## window and a rainbow over the top, for what it takes to win it.
##
## fit(): the pot has dropped. The bulbs race, the light under it swells, the figure runs down to what is left. It goes on
## under a paused tree: the table she won at has the world stopped.

const MenuStyleScript := preload("res://ui/menu_style.gd")
const JackpotScript := preload("res://systems/jackpot.gd")
const ToonStylerScript := preload("res://systems/toon_styler.gd")

const SIZE := Vector3(4.9, 2.0, 0.34)
const GOLD := Color(0.98, 0.80, 0.36)
const RAINBOW: Array[Color] = [Color(0.93, 0.25, 0.28), Color(0.97, 0.58, 0.20), Color(0.98, 0.86, 0.30),
	Color(0.36, 0.78, 0.40), Color(0.30, 0.58, 0.95), Color(0.62, 0.38, 0.86)]
const LAMP := 1.1
const BULBS := 42

var _pot := JackpotScript.SEED
var _figure: Label3D
var _bulbs: Array[MeshInstance3D] = []
var _lamp: OmniLight3D
var _t := 0.0
var _fit := 0.0
var _fit_for := 1.0
var _from := 0
var _step := -1


func _init() -> void:
	name = "JackpotSign"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	var body := Node3D.new()
	add_child(body)
	_box(body, SIZE, Vector3.ZERO, Color(0.55, 0.12, 0.26))
	_box(body, Vector3(SIZE.x - 0.44, SIZE.y - 0.44, 0.06), Vector3(0, 0, SIZE.z * 0.5), Color(0.24, 0.09, 0.30))
	for s: float in [-1.0, 1.0]:
		_box(body, Vector3(SIZE.x + 0.12, 0.09, SIZE.z + 0.1), Vector3(0, s * SIZE.y * 0.5, 0), GOLD)
		_box(body, Vector3(0.09, SIZE.y + 0.12, SIZE.z + 0.1), Vector3(s * SIZE.x * 0.5, 0, 0), GOLD)
		# What it hangs by.
		_box(body, Vector3(0.09, 0.09, 1.0), Vector3(s * 1.7, 0.5, -0.6), GOLD)
	ToonStylerScript.style(body, &"building")
	var face := SIZE.z * 0.5
	var window := MeshInstance3D.new()
	var pane := QuadMesh.new()
	pane.size = Vector2(SIZE.x - 1.0, 0.82)
	window.mesh = pane
	window.material_override = _glow(Color(0.07, 0.02, 0.10), 0.0)
	window.position = Vector3(0, -0.34, face + 0.07)  # (4 mm off the panel, it fought with it from across the hall.)
	window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(window)
	# Raised letters: the side of them, and the face.
	_letters("JACKPOT", 96, Color(0.62, 0.30, 0.10), Vector3(0, 0.425, face + 0.045), 20)
	_letters("JACKPOT", 96, Color(1.0, 0.86, 0.42), Vector3(0, 0.455, face + 0.085), 0)
	_figure = _letters(JackpotScript.sign_text(_pot), 128, Color(1.0, 0.90, 0.55), Vector3(0, -0.34, face + 0.11), 0)
	for i in 3:
		var some := MeshInstance3D.new()
		some.mesh = _bulb_mesh(i)
		some.position = Vector3(0, 0, face + 0.02)
		some.material_override = _glow(Color(1.0, 0.95, 0.75), 0.6)
		some.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(some)
		_bulbs.append(some)
	var arch := MeshInstance3D.new()
	arch.mesh = _arch_mesh()
	arch.material_override = _paint()
	arch.position = Vector3(0, SIZE.y * 0.5 + 0.02, 0.0)
	arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(arch)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.75, 0.45)
	_lamp.light_energy = LAMP
	_lamp.omni_range = 7.0
	_lamp.position = Vector3(0, -0.9, 1.4)
	add_child(_lamp)


func set_pot(pot: int) -> void:
	_pot = pot
	if _figure != null and _fit <= 0.0:
		_figure.text = JackpotScript.sign_text(pot)


func pot_text() -> String:
	return JackpotScript.sign_text(_pot)


func fit(seconds := 7.0) -> void:
	_from = int(_figure.text.replace(",", ""))
	_fit = seconds
	_fit_for = seconds


func in_fit() -> bool:
	return _fit > 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	var step := int(_t * (11.0 if _fit > 0.0 else 2.5))
	if step != _step:
		_step = step
		for i in 3:
			var on := (step + i) % 3 == 0 if _fit <= 0.0 else (step + i) % 3 != 0
			var m := _bulbs[i].material_override as StandardMaterial3D
			m.albedo_color = Color(1.0, 0.96, 0.78) if on else Color(0.62, 0.40, 0.26)
			m.emission_energy_multiplier = 1.5 if on else 0.0
	if _fit <= 0.0:
		return
	_fit = maxf(0.0, _fit - delta)
	var gone := _fit_for - _fit
	_lamp.light_energy = LAMP + 1.2 * smoothstep(0.0, 0.4, gone) * smoothstep(0.0, 1.0, _fit) * (0.8 + 0.2 * sin(gone * 5.0))
	var down := clampf((gone - 1.7) / 2.2, 0.0, 1.0)
	_figure.text = JackpotScript.sign_text(roundi(lerpf(float(_from), float(_pot), down)))


func _box(on: Node3D, size: Vector3, at: Vector3, ink: Color) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = ink
	box.material = m
	mi.mesh = box
	mi.position = at
	on.add_child(mi)


static func _glow(ink: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = ink
	m.emission_enabled = true
	m.emission = ink
	m.emission_energy_multiplier = energy
	return m


static func _paint() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	return m


func _letters(text: String, px: int, ink: Color, at: Vector3, edge: int) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = MenuStyleScript.sign_font(px <= 100)
	l.font_size = px
	l.pixel_size = 0.0066
	l.outline_size = edge
	l.outline_modulate = Color(0.16, 0.04, 0.20)
	l.modulate = ink
	l.shaded = false
	l.position = at
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(l)
	return l


## Every third bulb round the rim, in one mesh.
static func _bulb_mesh(which: int) -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radius = 0.062
	ball.height = 0.124
	ball.radial_segments = 10
	ball.rings = 5
	var st := SurfaceTool.new()
	var w := SIZE.x - 0.24
	var h := SIZE.y - 0.24
	var long := 2.0 * (w + h)
	for i in BULBS:
		if i % 3 != which:
			continue
		var d := long * float(i) / float(BULBS)
		var at := Vector3(-w * 0.5 + d, h * 0.5, 0)
		if d > 2.0 * w + h:
			at = Vector3(-w * 0.5, -h * 0.5 + (d - 2.0 * w - h), 0)
		elif d > w + h:
			at = Vector3(w * 0.5 - (d - w - h), -h * 0.5, 0)
		elif d > w:
			at = Vector3(w * 0.5, h * 0.5 - (d - w), 0)
		st.append_from(ball, 0, Transform3D(Basis.IDENTITY, at))
	return st.commit()


## Half a rainbow, thick enough to have a side.
static func _arch_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 28
	for b in RAINBOW.size():
		var r1 := 1.02 - 0.115 * b
		var r0 := r1 - 0.115
		for i in N:
			var a := Vector2.from_angle(PI * i / N)
			var c := Vector2.from_angle(PI * (i + 1) / N)
			_quad(st, RAINBOW[b], Vector3(a.x * r1, a.y * r1, 0.09), Vector3(c.x * r1, c.y * r1, 0.09),
				Vector3(c.x * r0, c.y * r0, 0.09), Vector3(a.x * r0, a.y * r0, 0.09))
			if b == 0:
				_quad(st, RAINBOW[0].darkened(0.3), Vector3(a.x * r1, a.y * r1, -0.09), Vector3(c.x * r1, c.y * r1, -0.09),
					Vector3(c.x * r1, c.y * r1, 0.09), Vector3(a.x * r1, a.y * r1, 0.09))
	return st.commit()


static func _quad(st: SurfaceTool, ink: Color, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for p: Vector3 in [a, b, c, a, c, d]:
		st.set_color(ink)
		st.add_vertex(p)
	# (And from behind.)
	for p: Vector3 in [a, c, b, a, d, c]:
		st.set_color(ink)
		st.add_vertex(p)
