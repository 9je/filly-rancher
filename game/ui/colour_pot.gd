class_name ColourPot
extends Button
## THE ANY-COLOUR POT (character customization 2026-12-11). Sits last in a swatch row: a
## rainbow ring, and inside it the custom colour she picked (or a "+" while she has none).
## Gold ring when the custom colour is the one she is on.

const SIZE := Vector2(52.0, 52.0)
const GOLD := Color(1.0, 0.86, 0.42)

var slot: StringName = &""
var chosen := false:
	set(v):
		chosen = v
		queue_redraw()
var colour := Color(0, 0, 0, 0):
	set(v):
		colour = v
		queue_redraw()


func _init(slot_name: StringName = &"") -> void:
	slot = slot_name
	custom_minimum_size = SIZE
	focus_mode = Control.FOCUS_NONE
	flat = true
	tooltip_text = "Any colour"
	name = "AnyColour_%s" % slot_name


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 3.0
	if chosen:
		draw_circle(c, r + 3.0, GOLD)
	var steps := 36
	for i in steps:
		var a0 := TAU * float(i) / steps
		var a1 := TAU * float(i + 1) / steps
		draw_arc(c, r - 4.0, a0, a1 + 0.02, 4, Color.from_hsv(float(i) / steps, 0.75, 1.0), 8.0, true)
	var inner := r - 9.0
	if colour.a > 0.0:
		draw_circle(c, inner, colour)
	else:
		draw_circle(c, inner, Color(0.98, 0.96, 0.92))
		var plum := Color(0.36, 0.2, 0.5)
		draw_line(c - Vector2(inner * 0.5, 0), c + Vector2(inner * 0.5, 0), plum, 3.0, true)
		draw_line(c - Vector2(0, inner * 0.5), c + Vector2(0, inner * 0.5), plum, 3.0, true)
	if is_hovered() and not chosen:
		draw_arc(c, r + 1.5, 0.0, TAU, 48, Color(GOLD, 0.6), 2.0, true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_ENTER or what == NOTIFICATION_MOUSE_EXIT:
		queue_redraw()
