extends Control
## THE CARDS AT THE CRUSADERS' FIRE (world/crusader_camp.gd): two or three pieces of paper, a shadow on each and a word or two under
## it. Left and right goes from one to the next, E takes it. The pictures are the same that come up on the tent.

const HouseStyle := preload("res://ui/house_style.gd")
const MenuStyleScript := preload("res://ui/menu_style.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")
const Tales := preload("res://world/camp_tales.gd")
const SHEET := preload("res://assets/textures/tale_shadows.png")
const INK_SHADER := "shader_type canvas_item; void fragment() { COLOR = vec4(COLOR.rgb, texture(TEXTURE, UV).r * COLOR.a); }"
const CARD := Vector2(228, 262)
const GAP := 26.0
const BOTTOM := 208.0

signal moved

var cards: Array = []
var at := 0
var _rows: Array[Control] = []
var _was := 0.0
var _t := 0.0
static var _ink: ShaderMaterial = null


func _init() -> void:
	name = "TaleCards"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	set_process(false)


## `what`: [[picture, words], ...]
func deal(what: Array, from := 0) -> void:
	for r in _rows:
		if is_instance_valid(r):
			r.queue_free()
	_rows.clear()
	cards = what
	at = clampi(from, 0, maxi(0, what.size() - 1))
	_t = 0.0
	if _ink == null:
		_ink = ShaderMaterial.new()
		_ink.shader = Shader.new()
		_ink.shader.code = INK_SHADER
	for i in what.size():
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.size = CARD
		c.pivot_offset = CARD * Vector2(0.5, 1.0)
		c.draw.connect(_paper.bind(c, i))
		var pic := TextureRect.new()
		var a := AtlasTexture.new()
		a.atlas = SHEET
		var cell := Tales.cell(what[i][0])
		a.region = Rect2(Vector2(cell % 8, cell / 8) * 256.0, Vector2(256, 256))
		pic.texture = a
		pic.material = _ink
		pic.modulate = HouseStyle.INK
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.position = Vector2(34, 18)
		pic.size = Vector2(160, 160)
		c.add_child(pic)
		var l := Label.new()
		l.text = what[i][1]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_override("font", MenuStyleScript.title_font())
		l.add_theme_font_size_override("font_size", 27)
		l.add_theme_constant_override("line_spacing", -6)
		l.add_theme_color_override("font_color", HouseStyle.INK)
		l.position = Vector2(10, 180)
		l.size = Vector2(CARD.x - 20, 72)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(l)
		add_child(c)
		_rows.append(c)
	visible = true
	add_to_group(&"has_its_key")
	set_process(true)
	_place(1.0)


func put_away() -> void:
	set_process(false)
	visible = false
	if is_in_group(&"has_its_key"):
		remove_from_group(&"has_its_key")
	cards = []


func word() -> String:
	return String(cards[at][1]) if at < cards.size() else ""


func _process(delta: float) -> void:
	_t += delta
	var x := Input.get_axis(&"move_left", &"move_right")
	if absf(x) > 0.5 and absf(_was) <= 0.5:
		step(1 if x > 0.0 else -1)
	_was = x
	_place(1.0 - exp(-14.0 * delta))


func step(by: int) -> void:
	var was := at
	at = clampi(at + by, 0, maxi(0, cards.size() - 1))
	if at != was:
		moved.emit()
		for r in _rows:
			if is_instance_valid(r):
				r.queue_redraw()


func _place(k: float) -> void:
	var n := _rows.size()
	var wide := n * CARD.x + (n - 1) * GAP
	for i in n:
		var r := _rows[i]
		if not is_instance_valid(r):
			continue
		# (Dealt one after another, from below.)
		var in_ := clampf((_t - 0.07 * i) / 0.28, 0.0, 1.0)
		in_ = 1.0 - pow(1.0 - in_, 3.0)
		var to := Vector2((size.x - wide) * 0.5 + i * (CARD.x + GAP), size.y - BOTTOM - CARD.y - (26.0 if i == at else 0.0) + (1.0 - in_) * 320.0)
		r.position = Vector2(to.x, lerpf(r.position.y, to.y, k)) if _t > 0.6 else to
		var big := 1.1 if i == at else 0.94
		r.scale = r.scale.lerp(Vector2.ONE * big, k)
		r.rotation = lerpf(r.rotation, 0.0 if i == at else deg_to_rad(2.2 * (i - (n - 1) * 0.5) + (1.4 if i % 2 == 0 else -1.0)), k)
		r.modulate = Color(1, 1, 1, in_) if i == at else Color(0.82, 0.8, 0.86, in_)


func _paper(c: Control, i: int) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = HouseStyle.KEY_FACE
	b.set_corner_radius_all(16)
	b.border_color = HouseStyle.GOLD if i == at else HouseStyle.KEY_LIP
	b.set_border_width_all(7 if i == at else 3)
	b.shadow_color = Color(0.05, 0.0, 0.08, 0.45)
	b.shadow_size = 12
	b.shadow_offset = Vector2(0, 6)
	c.draw_style_box(b, Rect2(Vector2.ZERO, CARD))
	# The key that takes it, on the one it takes; and which way there are more of them, on the ones beside.
	if absi(i - at) <= 1:
		var act: StringName = &"interact" if i == at else (&"move_left" if i < at else &"move_right")
		var key: String = InputDeviceScript.binding_name(act, InputDeviceScript.using_gamepad())
		var h := 38.0
		var w := HouseStyle.glyph_width(key, h)
		HouseStyle.draw_glyph(c, Rect2(Vector2(CARD.x * 0.5 - w * 0.5, -h - 12.0), Vector2(w, h)), key)
