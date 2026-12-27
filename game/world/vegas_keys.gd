extends CanvasLayer
## THE KEYS OF A GAME, low in the middle: each with a word, and lit when it is time (world/vegas_*.gd).

const HouseStyle := preload("res://ui/house_style.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")
const MenuStyleScript := preload("res://ui/menu_style.gd")

var _rows: Array = []
var _hot := {}
var _t := 0.0
var _paper: Control
## The ride is a film from end to end, and has keys all the same.
var in_films := false


func _init() -> void:
	layer = 6
	_paper = Control.new()
	_paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.draw.connect(_draw_all)
	add_child(_paper)


## [[action, word], ...]
func show_keys(rows: Array) -> void:
	_rows = rows
	_hot.clear()
	visible = not rows.is_empty()
	_paper.queue_redraw()


func hot(action: StringName, on: bool) -> void:
	if bool(_hot.get(action, false)) != on:
		_hot[action] = on


func _process(delta: float) -> void:
	_t += delta
	if visible:
		_paper.visible = in_films or not Cinematic.is_playing()
		_paper.queue_redraw()


static func name_of(action: StringName) -> String:
	return "E" if DisplayServer.get_name() == "headless" else InputDeviceScript.hint(action)


func _draw_all() -> void:
	const H := 46.0
	var font := MenuStyleScript.title_font()
	var wide := 0.0
	var each := []
	for r: Array in _rows:
		var k := name_of(r[0])
		var w := HouseStyle.glyph_width(k, H) + 10.0 + font.get_string_size(r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		each.append([k, w])
		wide += w + 34.0
	var at := Vector2(_paper.size.x * 0.5 - (wide - 34.0) * 0.5, _paper.size.y - 92.0)
	for i in _rows.size():
		var lit := bool(_hot.get(_rows[i][0], false))
		var gw := HouseStyle.glyph_width(each[i][0], H)
		var s := 1.0 + (0.12 + 0.05 * sin(_t * 14.0) if lit else 0.0)
		var mid := at + Vector2(gw, H) * 0.5
		if lit:
			_paper.draw_circle(mid, H * 0.86 * s, Color(1.0, 0.86, 0.3, 0.55))
		HouseStyle.draw_glyph(_paper, Rect2(mid - Vector2(gw, H) * 0.5 * s, Vector2(gw, H) * s), each[i][0])
		var p := at + Vector2(gw + 10.0, H * 0.68)
		_paper.draw_string_outline(font, p, _rows[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 9, Color("2e2140"))
		_paper.draw_string(font, p, _rows[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("ffe38a") if lit else Color("fff6e6"))
		at.x += float(each[i][1]) + 34.0
