## The owner's "read nothing" test (friends build brief: "Day 3 test: play with text hidden"):
## every word on screen goes see-through, the panels and icons behind them stay, so a frame
## shows what a player who reads nothing would see. Call hide_all(root) every few frames.
class_name NoText
extends RefCounted


static func hide_all(n: Node) -> void:
	if n is Label or n is RichTextLabel:
		(n as CanvasItem).self_modulate.a = 0.0
	elif n is Label3D:
		(n as Label3D).modulate.a = 0.0
		(n as Label3D).outline_modulate.a = 0.0
	elif n is Button and (n as Button).text != "":
		(n as Button).add_theme_color_override(&"font_color", Color(0, 0, 0, 0))
		(n as Button).add_theme_color_override(&"font_hover_color", Color(0, 0, 0, 0))
		(n as Button).add_theme_color_override(&"font_pressed_color", Color(0, 0, 0, 0))
		(n as Button).add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0))
	for c in n.get_children():
		hide_all(c)
