extends CanvasLayer
## What you see with your head under the cloth (world/apple_fun.gd): the glass, its corners, and the plate as
## it comes out, with a ring round whoever spoilt it.

const INK := Color("33232c")

var _g: Glass
var _print: Print


func open(key: String, back: String) -> void:
	layer = 5
	_g = Glass.new()
	_g.key = key
	_g.back = back
	add_child(_g)


## Nothing but what is in front of the lens (while the plate is made).
func clear(on: bool) -> void:
	_g.visible = not on
	if not on and _print != null:
		_print.queue_free()
		_print = null


func develop(img: Image, marks: Array[Vector2]) -> void:
	_print = Print.new()
	_print.marks = marks
	_print.pic = ImageTexture.create_from_image(img) if img != null else null
	add_child(_print)


class Glass extends Control:
	var key := ""
	var back := ""

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(size * 0.1, size * 0.8)
		var dark := Color(INK, 0.94)
		draw_rect(Rect2(0, 0, size.x, r.position.y), dark)
		draw_rect(Rect2(0, r.end.y, size.x, size.y - r.end.y), dark)
		draw_rect(Rect2(0, r.position.y, r.position.x, r.size.y), dark)
		draw_rect(Rect2(r.end.x, r.position.y, size.x - r.end.x, r.size.y), dark)
		var k := size.y / 900.0
		draw_rect(r.grow(5 * k), Color("c9964a"), false, 10 * k)
		var c := Color("fff4dc")
		var f := get_theme_default_font()
		draw_string(f, Vector2(0, size.y * 0.965), "%s: when they all look      %s: walk away" % [key, back], HORIZONTAL_ALIGNMENT_CENTER, size.x, int(34 * k), c)
		for x: float in [0.0, 1.0]:
			for y: float in [0.0, 1.0]:
				var at := r.position + r.size * Vector2(x, y) + Vector2(1 - 2 * x, 1 - 2 * y) * 34 * k
				draw_line(at, at + Vector2(1 - 2 * x, 0) * 60 * k, c, 5 * k, true)
				draw_line(at, at + Vector2(0, 1 - 2 * y) * 60 * k, c, 5 * k, true)


class Print extends Control:
	var pic: Texture2D
	var marks: Array[Vector2] = []
	var _t := 0.0

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var k := size.y / 900.0
		draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.55))
		var up := 1.0 - pow(1.0 - clampf(_t / 0.35, 0.0, 1.0), 3.0)
		var w := Vector2(960, 600) * k
		draw_set_transform(size * Vector2(0.5, 0.5) + Vector2(0, (1.0 - up) * size.y * 0.7), -0.03 * up, Vector2.ONE)
		var box := Rect2(-w * 0.5, w)
		draw_rect(Rect2(box.position - Vector2(26, 26) * k, box.size + Vector2(52, 96) * k), Color("fdf5de"))
		if pic != null:
			draw_texture_rect(pic, box, false, Color(1.0, 0.94, 0.84).lerp(Color(0.25, 0.2, 0.18), 1.0 - clampf((_t - 0.1) / 0.6, 0.0, 1.0)))
		else:
			draw_rect(box, Color("c9b08a"))
		if _t > 0.6:
			var on := clampf((_t - 0.6) / 0.3, 0.0, 1.0)
			for m in marks:
				var at := box.position + box.size * ((m - Vector2(0.1, 0.1)) / 0.8)
				draw_arc(at, 78 * k, -1.9, -1.9 + TAU * 1.04 * on, 40, Color("e23b3b"), 9 * k, true)
		# The flash of it.
		if _t < 0.25:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 1.0 - _t / 0.25))
