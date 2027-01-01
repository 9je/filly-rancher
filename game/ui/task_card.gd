extends Control
## WHAT THIS GAME WANTS OF YOU, in one line at the top of the screen while you play a pony's game (char_games/char_game.gd task();
## owner 2026-12-31, the thing said most often of all: "Unclear what to do or how things work"). Never floating in the world. The key
## is drawn, not written.
const HouseStyleScript := preload("res://ui/house_style.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")
const TOP := 74.0
const SIZE := 26

var _panel := PanelContainer.new()
var _row := HBoxContainer.new()
var _said := ""
var _count: Label
var _pad := false
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", HouseStyleScript.pill_box(24, 0.92, Vector2(22, 7)))
	var all := HBoxContainer.new()
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.add_theme_constant_override("separation", 14)
	add_child(_panel)
	_panel.add_child(all)
	all.add_child(_row)
	_count = Label.new()
	HouseStyleScript.ink_label(_count, SIZE, HouseStyleScript.GOLD)
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.add_child(_count)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", 9)
	visible = false


## "" puts it away. `count`: "2/5", in gold behind it (char_game.gd count()).
func say(words: String, count := "") -> void:
	if _count.text != count:
		_count.text = count
		_count.visible = count != ""
	var pad := InputDeviceScript.using_gamepad()
	if words == _said and pad == _pad:
		if visible:
			_center()
		return
	_said = words
	_pad = pad
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = words != ""
	if not visible:
		return
	# An E in a line is the button that does things, whatever it is on this device.
	var parts := HouseStyleScript.split_on_key(words, ["E", "W", "C", "SPACE"])
	if String(parts[1]) != "":
		parts[1] = InputDeviceScript.hint({"E": &"interact", "W": &"move_forward", "C": &"sneak", "SPACE": &"jump"}[String(parts[1])])
	HouseStyleScript.fill_glyph_row(_row, parts, SIZE)
	_center()
	# A new line comes in big for a moment: the eye is on the game.
	_panel.pivot_offset = _panel.size * 0.5
	_panel.scale = Vector2.ONE * 1.25
	modulate.a = 0.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, ^"modulate:a", 1.0, 0.2)
	_tween.tween_property(_panel, ^"scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Where it is drawn: no spoken line runs under it (ui/hud.gd corner_rects).
func rect() -> Rect2:
	return _panel.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, _panel.size)


func words() -> String:
	return _said


func _center() -> void:
	var s := _panel.get_combined_minimum_size()
	_panel.size = s
	_panel.position = Vector2(get_viewport().get_visible_rect().size.x * 0.5 - s.x * 0.5, TOP)
