extends CanvasLayer
## THE F9 TUNING PANEL (owner, 2026-12-18: adjust constants during a playtest, with bounded
## sliders "to see how it reacts"). An autoload, so it works in every scene and in the
## exported builds, and stays hidden (nothing drawn, no text) until F9 is pressed.
##
## Nothing pauses: the game keeps running behind it so a change can be felt at once. While
## it is open the mouse is free; while the pointer is over the panel (or a slider is being
## dragged) the game's own actions are released, so a click, a scroll or a held key there
## never fires the beam, zooms the camera or walks the pony.
##
## Values, bounds and persistence live in game/systems/tuning.gd; this file only draws them.

const TuningScript := preload("res://systems/tuning.gd")
const HouseStyleScript := preload("res://ui/house_style.gd")
const MenuStyleScript := preload("res://ui/menu_style.gd")

const TOGGLE_KEY := KEY_F9
const PANEL_WIDTH := 440.0
const MARGIN := 18.0
## Seconds after the last change before the file is written (a drag sends many changes).
const SAVE_DELAY := 0.4

var _root: Control
var _panel: PanelContainer
var _rows: Dictionary = {}   # id -> {"slider", "value", "reset", "label"}
var _mouse_before := Input.MOUSE_MODE_VISIBLE
var _dragging := 0
var _save_in := -1.0
var _syncing := false


func _ready() -> void:
	layer = 125
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	TuningScript.apply_all()


func is_open() -> bool:
	return visible


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func open() -> void:
	if visible:
		return
	if _root == null:
		_build()
	_sync_all()
	visible = true
	_mouse_before = Input.mouse_mode
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	if not visible:
		return
	visible = false
	_dragging = 0
	_flush_save()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = _mouse_before


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).keycode == TOGGLE_KEY:
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not visible or not _has_focus():
		return
	# The pointer is on the panel: whatever game action this event pressed is let go again
	# before any gameplay code polls it. The GUI still gets the event.
	if event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton:
		_release_game_actions(event)


func _process(delta: float) -> void:
	if _save_in >= 0.0:
		_save_in -= delta
		if _save_in < 0.0:
			_flush_save()
	if not visible:
		return
	# A menu closing behind the panel recaptures the mouse: keep it free while open, and
	# hand back whatever the game asked for last when the panel closes.
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE and DisplayServer.get_name() != "headless":
		_mouse_before = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _has_focus():
		_release_game_actions(null)


## Over the panel, or still dragging a slider that started there.
func _has_focus() -> bool:
	if _panel == null or not visible:
		return false
	if _dragging > 0:
		return true
	return _panel.get_global_rect().has_point(_panel.get_viewport().get_mouse_position())


## Let go of every game action `event` matches (or every pressed one, with null). The
## engine's own ui_* actions stay, because the sliders and the scroll use them.
func _release_game_actions(event: InputEvent) -> void:
	for action: StringName in InputMap.get_actions():
		if String(action).begins_with("ui_"):
			continue
		if event != null and not event.is_action(action):
			continue
		if Input.is_action_pressed(action) or event != null:
			Input.action_release(action)


func _flush_save() -> void:
	_save_in = -1.0
	TuningScript.save()


func _changed(id: StringName, v: float) -> void:
	if _syncing:
		return
	TuningScript.set_value(id, v)
	_sync_row(id)
	_save_in = SAVE_DELAY


func _reset(id: StringName) -> void:
	TuningScript.reset(id)
	_sync_row(id)
	_save_in = SAVE_DELAY


func _reset_all() -> void:
	TuningScript.reset_all()
	_sync_all()
	_save_in = SAVE_DELAY


func _sync_all() -> void:
	for id: StringName in _rows:
		_sync_row(id)


func _sync_row(id: StringName) -> void:
	var row: Dictionary = _rows.get(id, {})
	if row.is_empty():
		return
	var v := TuningScript.f(id)
	var changed := not TuningScript.is_default(id)
	_syncing = true
	(row["slider"] as HSlider).value = v
	_syncing = false
	var value_label: Label = row["value"]
	value_label.text = format_value(id, v)
	value_label.add_theme_color_override(&"font_color",
		HouseStyleScript.GOLD if changed else HouseStyleScript.CREAM_DIM)
	var reset: Button = row["reset"]
	reset.disabled = not changed
	reset.modulate.a = 1.0 if changed else 0.35


## "5.2 m/s", "1.50x", "-6 dB": as many decimals as the step needs.
static func format_value(id: StringName, v: float) -> String:
	var d := TuningScript.def(id)
	var step := float(d.get("step", 0.1))
	var decimals := 0
	if step < 1.0:
		decimals = 1 if step >= 0.1 or is_equal_approx(step, 0.5) else 2
	var unit := String(d.get("unit", ""))
	var text := ("%." + str(decimals) + "f") % v
	if unit == "dB" and v > 0.0:
		text = "+" + text
	if unit == "x":
		return text + "x"
	return text + (" " + unit if unit != "" else "")


# --- building ------------------------------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.name = "TuningRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_panel = PanelContainer.new()
	_panel.name = "TuningPanel"
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 0.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -PANEL_WIDTH - MARGIN
	_panel.offset_right = -MARGIN
	_panel.offset_top = MARGIN
	_panel.offset_bottom = -MARGIN
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override(&"panel", HouseStyleScript.pill_box(18, 0.94, Vector2(18, 14)))
	_root.add_child(_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 8)
	_panel.add_child(column)

	# Header: the title, what F9 does, Reset all.
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 10)
	column.add_child(head)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override(&"separation", 0)
	head.add_child(titles)
	var title := Label.new()
	title.text = "Tuning"
	HouseStyleScript.ink_label(title, 28, HouseStyleScript.GOLD)
	titles.add_child(title)
	var sub := Label.new()
	sub.text = "F9 closes. Saved as you go."
	HouseStyleScript.ink_label(sub, 15, HouseStyleScript.CREAM_DIM, false)
	titles.add_child(sub)
	var all := _pill_button("Reset all", 16)
	all.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	all.pressed.connect(_reset_all)
	head.add_child(all)

	var rule := ColorRect.new()
	rule.color = Color(HouseStyleScript.GOLD_DIM, 0.6)
	rule.custom_minimum_size = Vector2(0, 2)
	column.add_child(rule)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override(&"separation", 4)
	# Room on the right for the scroll bar, so it never sits over the Reset buttons.
	var gutter := MarginContainer.new()
	gutter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gutter.add_theme_constant_override(&"margin_right", 16)
	gutter.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(gutter)
	gutter.add_child(list)

	var group := ""
	for d: Dictionary in TuningScript.defs():
		if String(d["group"]) != group:
			group = String(d["group"])
			var g := Label.new()
			g.text = group
			HouseStyleScript.ink_label(g, 19, HouseStyleScript.GOLD)
			if list.get_child_count() > 0:
				var gap := Control.new()
				gap.custom_minimum_size = Vector2(0, 6)
				list.add_child(gap)
			list.add_child(g)
		list.add_child(_row(d))


func _row(d: Dictionary) -> Control:
	var id := StringName(d["id"])
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	var when := "Live" if String(d["when"]) == "live" else "On next use"
	var tip := "%s\n%s. Range %s to %s, default %s." % [String(d["tip"]), when,
		format_value(id, float(d["min"])), format_value(id, float(d["max"])),
		format_value(id, float(d["default"]))]
	box.tooltip_text = tip

	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 8)
	top.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(top)
	var label := Label.new()
	label.text = String(d["label"])
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.tooltip_text = tip
	HouseStyleScript.ink_label(label, 17, HouseStyleScript.CREAM, false)
	top.add_child(label)
	if String(d["when"]) != "live":
		var next := Label.new()
		next.text = "next use"
		next.mouse_filter = Control.MOUSE_FILTER_PASS
		HouseStyleScript.ink_label(next, 13, HouseStyleScript.CREAM_DIM, false)
		next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(next)
	var value := Label.new()
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.custom_minimum_size = Vector2(84, 0)
	value.mouse_filter = Control.MOUSE_FILTER_PASS
	HouseStyleScript.numeral_label(value, 17)
	value.add_theme_constant_override(&"outline_size", 0)
	top.add_child(value)
	var reset := _pill_button("Reset", 13)
	reset.tooltip_text = "Back to %s" % format_value(id, float(d["default"]))
	reset.pressed.connect(_reset.bind(id))
	top.add_child(reset)

	var slider := HSlider.new()
	slider.min_value = float(d["min"])
	slider.max_value = float(d["max"])
	slider.step = float(d["step"])
	slider.focus_mode = Control.FOCUS_NONE
	slider.custom_minimum_size = Vector2(0, 22)
	slider.mouse_filter = Control.MOUSE_FILTER_PASS
	slider.tooltip_text = tip
	_style_slider(slider)
	slider.value_changed.connect(func(v: float) -> void: _changed(id, v))
	slider.drag_started.connect(func() -> void: _dragging += 1)
	slider.drag_ended.connect(func(_c: bool) -> void: _dragging = maxi(0, _dragging - 1))
	box.add_child(slider)

	_rows[id] = {"slider": slider, "value": value, "reset": reset, "label": label}
	return box


func _style_slider(slider: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(HouseStyleScript.PLUM, 0.9)
	track.border_color = Color(HouseStyleScript.GOLD_DIM, 0.5)
	track.set_border_width_all(1)
	track.set_corner_radius_all(4)
	track.content_margin_top = 3.0
	track.content_margin_bottom = 3.0
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = Color(HouseStyleScript.GOLD, 0.85)
	fill.border_color = HouseStyleScript.GOLD
	slider.add_theme_stylebox_override(&"slider", track)
	slider.add_theme_stylebox_override(&"grabber_area", fill)
	slider.add_theme_stylebox_override(&"grabber_area_highlight", fill)
	slider.add_theme_icon_override(&"grabber", _knob(false))
	slider.add_theme_icon_override(&"grabber_highlight", _knob(true))


## A cream knob with a plum ring (gold when under the pointer), drawn once.
static var _knobs: Dictionary = {}


static func _knob(lit: bool) -> Texture2D:
	if _knobs.has(lit):
		return _knobs[lit]
	var size := 18
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := (size - 1) * 0.5
	var ring := HouseStyleScript.GOLD if lit else HouseStyleScript.PLUM_DARK
	for y in size:
		for x in size:
			var r := Vector2(x - c, y - c).length()
			var col := Color(0, 0, 0, 0)
			if r <= c - 3.0:
				col = HouseStyleScript.KEY_FACE
			elif r <= c:
				col = ring
			if r > c - 0.5 and r <= c + 0.5:
				col.a *= clampf(c + 0.5 - r, 0.0, 1.0)
			img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	_knobs[lit] = tex
	return tex


func _pill_button(text: String, size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = {&"normal": Color(HouseStyleScript.PLUM, 0.95),
			&"hover": HouseStyleScript.PLUM.lightened(0.15),
			&"pressed": HouseStyleScript.PLUM_DARK,
			&"disabled": Color(HouseStyleScript.PLUM, 0.5)}[state]
		box.border_color = HouseStyleScript.GOLD if state == &"hover" else HouseStyleScript.GOLD_DIM
		box.set_border_width_all(1)
		box.set_corner_radius_all(10)
		box.content_margin_left = 10.0
		box.content_margin_right = 10.0
		box.content_margin_top = 2.0
		box.content_margin_bottom = 3.0
		b.add_theme_stylebox_override(state, box)
	b.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	b.add_theme_font_override(&"font", MenuStyleScript.title_font())
	b.add_theme_font_size_override(&"font_size", size)
	for slot: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color",
			&"font_focus_color", &"font_hover_pressed_color"]:
		b.add_theme_color_override(slot, HouseStyleScript.CREAM)
	b.add_theme_color_override(&"font_disabled_color", HouseStyleScript.CREAM_DIM)
	b.add_theme_constant_override(&"outline_size", 0)
	return b
