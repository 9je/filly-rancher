class_name TalkBox
extends CanvasLayer
## THE SPEECH BUBBLE. A rounded cream bubble with a thick outline in the speaker's own coat
## color and a name tab, anchored over her head in screen space, with the line revealed a
## letter at a time and up to two choices as rounded buttons. Mouse, keyboard and
## controller all work: click, the interact key or ui_accept advances (finishing the reveal
## first); choices take a click, the arrow keys / d-pad and accept, or the number keys.
##
## Pure presentation: game/world/people.gd owns the DialogueRunner and calls show_line().

signal advanced
signal chose(index: int)

const REVEAL_CPS := 46.0
const MAX_WIDTH := 640.0
## The top of the screen the box keeps clear (compass and objective banner), as a fraction of
## its height, and the gap it keeps from every edge (P9 item 39).
const TOP_CLEAR := 0.17
const EDGE := 32.0
const MIN_WIDTH := 540.0
## A short line's bubble fits it, down to this (Tumble's "Yay!" sat in a bubble built for a
## paragraph); the name tab and the "click or E" hint still need the room.
const SHORT_MIN_WIDTH := 300.0
## The bubble's padding round its text, each side together.
const TEXT_PAD := 52.0

const FaceGuardScript := preload("res://ui/face_guard.gd")
const MenuStyleScript := preload("res://ui/menu_style.gd")

var anchor: Node3D
var camera: Camera3D
## Which spot round the speaker's face the box took last (kept while it still covers none).
var _spot := -1
var outline := Color(0.55, 0.4, 0.75)
var _panel: PanelContainer
var _name_tab: PanelContainer
var _name_label: Label
var _text: RichTextLabel
var _choices: VBoxContainer
var _hint: Label
var _shown := 0.0
var _total := 0
var _selected := 0
var _buttons: Array[Button] = []


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(MIN_WIDTH, 0)
	root.add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = false
	_text.fit_content = true
	_text.scroll_active = false
	_text.custom_minimum_size = Vector2(MIN_WIDTH - 52.0, 0)
	_text.add_theme_font_size_override("normal_font_size", MenuStyle.font_px(26))
	_text.add_theme_color_override("default_color", Color(0.22, 0.17, 0.25))
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_text)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 8)
	v.add_child(_choices)
	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_size_override("font_size", MenuStyle.font_px(18))
	_hint.add_theme_color_override("font_color", Color(0.45, 0.38, 0.5))
	v.add_child(_hint)
	_name_tab = PanelContainer.new()
	root.add_child(_name_tab)
	_name_label = Label.new()
	_name_label.add_theme_font_size_override("font_size", MenuStyle.font_px(22))
	_name_label.add_theme_color_override("font_color", Color.WHITE)
	_name_tab.add_child(_name_label)
	_panel.gui_input.connect(_on_panel_input)
	visible = false


func is_open() -> bool:
	return visible


func is_revealing() -> bool:
	return int(_shown) < _total


## Show `line` ({who_name, text, choices}) over `speaker`, outlined in `color`.
func show_line(line: Dictionary, speaker: Node3D, color: Color) -> void:
	anchor = speaker
	outline = color
	_style()
	_name_label.text = str(line.get("who_name", ""))
	_text.text = str(line.get("text", ""))
	_total = _text.get_total_character_count()
	var choices_in: Array = line.get("choices", [])
	var width := MIN_WIDTH
	if choices_in.is_empty():
		var font := _text.get_theme_font(&"normal_font")
		var line_w := font.get_string_size(_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x if font != null else MIN_WIDTH
		width = clampf(line_w + TEXT_PAD + 12.0, SHORT_MIN_WIDTH, MIN_WIDTH)
	_panel.custom_minimum_size.x = width
	_text.custom_minimum_size.x = width - TEXT_PAD
	_shown = 0.0
	_text.visible_characters = 0
	for b in _buttons:
		b.queue_free()
	_buttons.clear()
	var choices: Array = line.get("choices", [])
	for i in range(choices.size()):
		var b := Button.new()
		b.text = "%d.  %s" % [i + 1, choices[i]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", MenuStyle.font_px(23))
		b.focus_mode = Control.FOCUS_ALL
		b.mouse_entered.connect(func() -> void: _select(i))
		b.pressed.connect(func() -> void: _pick(i))
		_style_button(b)
		_choices.add_child(b)
		_buttons.append(b)
	_choices.visible = false
	_choice_t = 0.0
	_selected = 0
	_hint.text = ""
	visible = true


func close() -> void:
	visible = false
	anchor = null
	_spot = -1


func _style() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.98, 0.93)
	sb.border_color = outline
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(26)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 22
	sb.content_margin_bottom = 14
	sb.shadow_color = Color(0, 0, 0, 0.18)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	_panel.add_theme_stylebox_override("panel", sb)
	var tab := StyleBoxFlat.new()
	tab.bg_color = outline
	tab.set_corner_radius_all(16)
	tab.content_margin_left = 16
	tab.content_margin_right = 16
	tab.content_margin_top = 4
	tab.content_margin_bottom = 6
	_name_tab.add_theme_stylebox_override("panel", tab)
	_name_label.add_theme_color_override("font_color",
		Color.WHITE if outline.get_luminance() < 0.6 else Color(0.18, 0.14, 0.2))


func _style_button(b: Button) -> void:
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		var hot: bool = state != "normal"
		sb.bg_color = outline.lightened(0.55) if hot else Color(0.98, 0.95, 0.9)
		sb.border_color = outline
		sb.set_border_width_all(3 if hot else 2)
		sb.set_corner_radius_all(18)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_color", Color(0.22, 0.17, 0.25))
	b.add_theme_color_override("font_hover_color", Color(0.15, 0.1, 0.2))
	b.add_theme_color_override("font_focus_color", Color(0.15, 0.1, 0.2))


func _process(delta: float) -> void:
	if not visible:
		return
	if is_revealing():
		_shown = minf(_shown + REVEAL_CPS * delta, float(_total))
		_text.visible_characters = int(_shown)
		if not is_revealing():
			_on_revealed()
	elif not _buttons.is_empty():
		_choice_t += delta
		# (The pause menu, opened over the talk, went off with the highlight.)
		if is_inside_tree() and not get_tree().paused and get_viewport().gui_get_focus_owner() == null:
			_buttons[_selected].grab_focus()
	_place()


func _on_revealed() -> void:
	_text.visible_characters = -1
	if not _buttons.is_empty():
		_choices.visible = true
		_select(0)
		_hint.text = ""
	else:
		_hint.text = "click or E  ▸"


func _place() -> void:
	var vp := get_viewport().get_visible_rect().size
	var size := _panel.get_combined_minimum_size()
	size.x = clampf(size.x, _panel.custom_minimum_size.x, MAX_WIDTH)
	_panel.size = size
	# The laid-out size if the box has grown past its minimum (wrapped text), so the clamp
	# below holds the box it actually draws.
	size = Vector2(maxf(size.x, _panel.size.x), maxf(size.y, _panel.size.y))
	# ON SCREEN AND UNDER THE OBJECTIVE BANNER (P9, playtest 2026-11-10 item 39: the box
	# covered the banner and ran off the screen edge). The top band (compass, banner) is kept
	# clear, and the box never crosses an edge whatever the speaker's head is doing.
	var top := vp.y * TOP_CLEAR
	# BESIDE HER, NEVER ON HER FACE (round 3: with her head high in the frame the clamp pushed
	# the box down over it, as at the Factory's offer). Spots round her face: above, to the
	# right, to the left, below; the first that covers no face (hers or the player's) wins.
	var face := FaceGuardScript.face_rect(camera, anchor) if anchor != null and is_instance_valid(anchor) else Rect2()
	var spots: Array[Rect2] = []
	if face.has_area():
		var fc := face.get_center()
		var gap := 26.0
		spots.append(Rect2(Vector2(fc.x - size.x * 0.5, face.position.y - size.y - gap), size))
		spots.append(Rect2(Vector2(face.end.x + gap, fc.y - size.y * 0.5), size))
		spots.append(Rect2(Vector2(face.position.x - size.x - gap, fc.y - size.y * 0.5), size))
		spots.append(Rect2(Vector2(fc.x - size.x * 0.5, face.end.y + gap), size))
	else:
		spots.append(Rect2(Vector2(vp.x * 0.5 - size.x * 0.5, top), size))
	for i in spots.size():
		spots[i] = FaceGuardScript.clamp_rect(spots[i], Rect2(Vector2.ZERO, vp - Vector2(0, 8.0)),
			EDGE, top)
	var faces: Array[Rect2] = []
	if face.has_area():
		faces.append(face)
		# The player's own face counts for half: hers first, then the speaker's.
		var player := FaceGuardScript.player_of(camera) if camera != null else null
		if player != null:
			var pf := FaceGuardScript.face_rect(camera, player)
			if pf.has_area():
				faces.append(pf)
	_spot = FaceGuardScript.pick(spots, faces, _spot)
	_panel.position = spots[_spot].position
	_name_tab.position = _panel.position + Vector2(26, -_name_tab.get_combined_minimum_size().y * 0.6)


func _select(i: int) -> void:
	if _buttons.is_empty():
		return
	if clampi(i, 0, _buttons.size() - 1) != _selected:
		MenuStyleScript.tick_move()
	_selected = clampi(i, 0, _buttons.size() - 1)
	_buttons[_selected].grab_focus()


func _pick(i: int) -> void:
	if is_revealing():
		return
	MenuStyleScript.tick_confirm()
	chose.emit(i)


func _on_panel_input(e: InputEvent) -> void:
	# (A click on the bubble beside the answers is not an answer.)
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT \
			and (_buttons.is_empty() or is_revealing()):
		_accept()


func _accept() -> void:
	if is_revealing():
		_shown = float(_total)
		_text.visible_characters = -1
		_on_revealed()
		return
	if _buttons.is_empty():
		advanced.emit()
	elif _choice_t >= CHOICE_REST:
		# E ANSWERS TOO (days_film.gd, 2026-12-22): at a choice the talk key did nothing at all, and
		# only Enter, a click or a number got you out of the talk.
		_pick(_selected)


## The choices have been up this long before E takes one, so hurrying a line along never answers it.
const CHOICE_REST := 0.4
var _choice_t := 0.0


func _unhandled_input(e: InputEvent) -> void:
	if not visible:
		return
	if e.is_action_pressed(&"interact") or (e.is_action_pressed(&"ui_accept") and _buttons.is_empty()):
		_accept()
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and _choices.visible:
		var k := (e as InputEventKey).keycode
		if k >= KEY_1 and k <= KEY_9 and k - KEY_1 < _buttons.size():
			_pick(k - KEY_1)
			get_viewport().set_input_as_handled()
