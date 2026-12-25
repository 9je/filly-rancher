extends CanvasLayer
## WHOSE SUN THAT IS, IN PICTURES (playtest 2026-12-25: "The smiley face theme of being Sunny Acres, that didn't
## resonate with my friend. He didn't remember that when he saw it on the train"). When you notice their sun somewhere,
## round pictures come up over the view for a few seconds: always their own front door first, then every place you have
## seen it since, and the new one last, bigger, on the last of the five notes. No words on it.
##
## The pictures are of our own models (scenes/test/bake_sun_pictures.gd). world/sun_signs.gd says when.

const DIR := "res://assets/ui/suns/"
const FIRST := "house"
const SMALL := 92.0
const BIG := 132.0
const GAP := 14.0
const HOLDS := 4.6
## The door and the five latest: more would be a row of buttons.
const MOST := 5
const RIM := Color("ffd75e")

var _row: Control
var _at := 0


## What is on it, in order.
static func pictures(seen: Array) -> Array[String]:
	var out: Array[String] = [FIRST]
	for id: Variant in seen.slice(-MOST):
		if ResourceLoader.exists(DIR + String(id) + ".png"):
			out.append(String(id))
	return out


func _init() -> void:
	name = "SunStrip"
	layer = 8


func show_for(seen: Array) -> void:
	if is_instance_valid(_row):
		_row.queue_free()
	var ids := pictures(seen)
	if ids.size() < 2:
		return
	_at += 1
	_row = Control.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.set_anchors_preset(Control.PRESET_CENTER_TOP)
	add_child(_row)
	var wide := (ids.size() - 1) * (SMALL + GAP) + BIG
	var x := -wide * 0.5
	for i in ids.size():
		var newest := i == ids.size() - 1
		var d := BIG if newest else SMALL
		var disc := _disc(ids[i], d)
		_row.add_child(disc)
		disc.position = Vector2(x, 96.0 + (BIG - d) * 0.5)
		x += d + GAP
		disc.pivot_offset = Vector2(d, d) * 0.5
		disc.scale = Vector2.ZERO
		disc.create_tween().tween_property(disc, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT) \
			.set_delay(1.1 if newest else 0.1 + 0.12 * i)
	var t := _row.create_tween()
	t.tween_interval(HOLDS)
	t.tween_property(_row, "modulate:a", 0.0, 0.5)
	t.tween_callback(_row.queue_free)


func _disc(id: String, d: float) -> Control:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = Vector2(d, d)
	var box := StyleBoxFlat.new()
	box.bg_color = RIM
	box.set_corner_radius_all(int(d))
	box.anti_aliasing = true
	box.shadow_color = Color(0.1, 0.05, 0.15, 0.35)
	box.shadow_size = 6
	p.add_theme_stylebox_override(&"panel", box)
	var pic := TextureRect.new()
	pic.texture = load(DIR + id + ".png")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.position = Vector2(4, 4)
	pic.size = Vector2(d - 8.0, d - 8.0)
	p.add_child(pic)
	return p
