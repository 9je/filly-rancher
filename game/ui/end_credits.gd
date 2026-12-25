extends CanvasLayer
## THE END, AND WHO MADE IT. Words over a shot that is still running (world/the_fall.gd, world/more_acres.gd): a title
## that stands a moment, then the names come up between the bars. The shot is the clock, and Hold Esc is the
## cinematic's own, so there is nothing here to get stuck in. First who was in it, by where they are now.

const Epilogue := preload("res://ui/epilogue.gd")
const MenuStyleScript := preload("res://ui/menu_style.gd")

const TITLE_SECONDS := 4.2
const PACE := 62.0
const FIRST := 5.2

var rows: Array[String] = []
var _t := 0.0
var _title: Label
var _roll: VBoxContainer
var _box: Control


## `cast`: [[heading, [names]]]. Empty ones are left out.
static func make(cast: Array) -> CanvasLayer:
	var c: CanvasLayer = (load("res://ui/end_credits.gd") as GDScript).new()
	var out: Array[String] = []
	for part: Array in cast:
		if (part[1] as Array).is_empty():
			continue
		out.append("# " + String(part[0]))
		for n: Variant in part[1]:
			out.append(String(n))
		out.append("")
	out.append_array(Epilogue.credit_rows())
	c.rows = out
	return c


## How long a shot has to be: the last of them comes to rest in the middle, and stays a moment. (In the tree.)
func seconds() -> float:
	return FIRST + _far() / _pace() + 3.5


func _far() -> float:
	return _roll.get_combined_minimum_size().y + _box.size.y * 0.42


func _pace() -> float:
	return PACE * _box.size.y / 842.0


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	_title = Label.new()
	_title.add_theme_font_override(&"font", MenuStyleScript.title_font())
	MenuStyleScript.style_label(_title, 120, Color(1.0, 0.97, 0.9))
	_title.add_theme_color_override(&"font_outline_color", Color(0.24, 0.11, 0.3))
	_title.add_theme_constant_override(&"outline_size", MenuStyleScript.font_px(30))
	_title.text = "The End"
	# (Over their heads, not on their faces.)
	_title.set_anchors_preset(Control.PRESET_CENTER)
	_title.anchor_top = 0.3
	_title.anchor_bottom = 0.3
	_title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_title.grow_vertical = Control.GROW_DIRECTION_BOTH
	_title.modulate.a = 0.0
	add_child(_title)
	# Between the bars.
	_box = Control.new()
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.anchor_top = Cinematic.BAR_FRACTION
	_box.anchor_bottom = 1.0 - Cinematic.BAR_FRACTION
	_box.clip_contents = true
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	_roll = VBoxContainer.new()
	_roll.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_roll.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_roll.add_theme_constant_override(&"separation", 8)
	for r in rows:
		var l := Label.new()
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var head := r.begins_with("#")
		l.add_theme_font_override(&"font", MenuStyleScript.title_font())
		MenuStyleScript.style_label(l, 40 if head else 28, Color(1.0, 0.86, 0.42) if head else Color(1.0, 0.98, 0.94))
		l.add_theme_color_override(&"font_outline_color", Color(0.18, 0.09, 0.22))
		l.add_theme_constant_override(&"outline_size", MenuStyleScript.font_px(14))
		l.text = r.trim_prefix("# ")
		_roll.add_child(l)
	_box.add_child(_roll)
	_place()


func _place() -> void:
	_roll.position.y = _box.size.y - minf(maxf(0.0, _t - FIRST) * _pace(), _far())


func _process(delta: float) -> void:
	_t += delta
	_title.modulate.a = clampf(_t / 1.2, 0.0, 1.0) * clampf((TITLE_SECONDS + 1.0 - _t) / 1.0, 0.0, 1.0)
	_place()
