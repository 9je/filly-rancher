class_name ColourPopover
extends Control
## THE COLOUR PICKER (character customization 2026-12-11: "full color spectrum picker"). A
## full-screen catcher with one card on it: a hue wheel, a shade square-in-circle, and a hex
## box. Every change shows on her at once (`changed`); a click outside, Done or Esc closes it.
## Godot's own ColorPicker does the colour maths; this file only dresses and places it.

signal changed(colour: Color)
signal closed

const MenuStyleScript := preload("res://ui/menu_style.gd")
const CARD_W := 330.0

var picker: ColorPicker = null
var _card: PanelContainer = null
var _title: Label = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_card = PanelContainer.new()
	_card.name = "Card"
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.99, 0.97, 0.93)
	box.border_color = Color(0.36, 0.2, 0.5)
	box.set_border_width_all(3)
	box.set_corner_radius_all(18)
	box.set_content_margin_all(14)
	box.shadow_color = Color(0, 0, 0, 0.25)
	box.shadow_size = 10
	_card.add_theme_stylebox_override("panel", box)
	add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_card.add_child(col)
	_title = Label.new()
	_title.add_theme_color_override("font_color", Color(0.36, 0.2, 0.5))
	_title.add_theme_font_size_override("font_size", 22)
	col.add_child(_title)
	picker = ColorPicker.new()
	picker.name = "Picker"
	picker.edit_alpha = false
	picker.picker_shape = ColorPicker.SHAPE_OKHSL_CIRCLE
	picker.sampler_visible = false
	picker.color_modes_visible = false
	picker.sliders_visible = false
	picker.presets_visible = false
	picker.can_add_swatches = false
	picker.hex_visible = true
	picker.custom_minimum_size = Vector2(CARD_W - 28.0, 0)
	picker.color_changed.connect(func(c: Color) -> void: changed.emit(c))
	col.add_child(picker)
	var done := Button.new()
	done.name = "Done"
	done.text = "Done"
	done.focus_mode = Control.FOCUS_NONE
	done.custom_minimum_size = Vector2(0, 44)
	MenuStyleScript.primary_button(done)
	done.pressed.connect(close)
	col.add_child(done)


## Open beside `anchor` (a canvas rect), titled `what`, starting on `start`.
func open(what: String, start: Color, anchor: Rect2) -> void:
	_title.text = what
	picker.color = start
	visible = true
	await get_tree().process_frame
	var vp := get_viewport_rect().size
	var s := _card.get_combined_minimum_size()
	_card.size = s
	var x := anchor.position.x + anchor.size.x + 16.0
	if x + s.x > vp.x - 12.0:
		x = anchor.position.x - s.x - 16.0
	var y := clampf(anchor.position.y + anchor.size.y * 0.5 - s.y * 0.5, 12.0, vp.y - s.y - 12.0)
	_card.position = Vector2(maxf(12.0, x), y)


func is_open() -> bool:
	return visible


func close() -> void:
	if not visible:
		return
	# A hex code typed and not yet entered is taken as she leaves its box, and the picker only
	# takes it while it is on screen.
	var typing := get_viewport().gui_get_focus_owner()
	if typing != null and is_ancestor_of(typing):
		typing.release_focus()
	visible = false
	closed.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		close()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
