class_name PreviewEndCard
extends CanvasLayer
## THE END OF THE FRIENDS PREVIEW (docs/FIRST_HOUR.md, 2026-12-18): the build is Act One, Days 1
## to 3. When Day 4 dawns, the screen fades to a "To be continued..." card. The save is kept, so
## the next build can carry on from it. Two choices: keep wandering, or quit.

signal keep_playing()
signal quit_game()

## The last day the preview plays (Day 4's dawn shows this card). 0 turns the card off.
const LAST_DAY := 3
## THE GAME GOES ON (owner, 2026-12-22, asked where the preview should end: "We have plenty of dev
## time to build a full game bruh"). Day 4's scene behind Sunny Acres still plays; no card stops
## the game after it. True brings the card back for a cut-down build.
const SHOW_CARD := false

const MenuStyleScript := preload("res://ui/menu_style.gd")

var _dim: ColorRect
var _box: VBoxContainer


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim = ColorRect.new()
	_dim.color = Color(0.05, 0.04, 0.08, 0.0)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.add_child(centre)
	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override(&"separation", 18)
	_box.modulate.a = 0.0
	centre.add_child(_box)
	var title := Label.new()
	title.text = "To be continued..."
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MenuStyleScript.style_label(title, 64, MenuStyleScript.COLOR_TITLE)
	_box.add_child(title)
	var sub := Label.new()
	sub.text = "Thanks for playing the Filly Rancher preview."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MenuStyleScript.style_label(sub, 24, MenuStyleScript.COLOR_DIM)
	_box.add_child(sub)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 24)
	_box.add_child(row)
	row.add_child(_button("Keep wandering", func() -> void: _close(); keep_playing.emit()))
	row.add_child(_button("Quit", func() -> void: quit_game.emit()))
	visible = false


func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(240, 56)
	b.add_theme_font_size_override(&"font_size", MenuStyleScript.font_px(24))
	b.pressed.connect(on_press)
	return b


## Fade in over the game. The caller pauses the tree.
func open() -> void:
	visible = true
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_dim, "color:a", 0.92, 1.2)
	tw.tween_property(_box, "modulate:a", 1.0, 0.8)
	tw.tween_callback(func() -> void:
		var first := (_box.get_child(2) as Container).get_child(0) as Button
		first.grab_focus())


## THE END WAITS FOR HER (playtest 2026-12-21 N58: "We got to be continued randomly in the
## casino"). Day 4's dawn only makes the end DUE; it comes once she has been outside and free
## for HOLD seconds on end. Fed by ranch.gd; true on the tick it may start.
class Wait:
	extends RefCounted
	const HOLD := 4.0
	var held := 0.0

	func tick(delta: float, free: bool) -> bool:
		held = held + delta if free else 0.0
		return held >= HOLD


func _close() -> void:
	visible = false
	_dim.color.a = 0.0
	_box.modulate.a = 0.0


## Shows on the dawn of the day after LAST_DAY, once per save.
static func due(day_now: int, already_shown: bool) -> bool:
	return LAST_DAY > 0 and day_now > LAST_DAY and not already_shown
