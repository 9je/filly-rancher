extends Control
## TODAY'S REQUISITION, AS SOMETHING THAT MATTERS (playtest 2026-12-21 N36: "Quota isn't seen as
## a big deal at all something. To be missed for ignored"). It was a line of small print under the
## pantry. Now: a jar that fills with color, the count big beside it, and the day running out along
## a track from sun to moon. Short at dusk it turns red and beats, and the pony they would take
## stands on it; met, the jar shines and gets its tick.
##
## Drawn, fed twice a second by the HUD (hud.gd set_debt); it decides nothing.

const HouseStyleScript := preload("res://ui/house_style.gd")
const MenuStyleScript := preload("res://ui/menu_style.gd")

const SIZE := Vector2(330, 104)
const RED := Color(0.86, 0.24, 0.32)
const BANDS: Array[Color] = [Color("e8505b"), Color("f79a4b"), Color("f9d65c"), Color("7fcf7a"),
	Color("5fb4e6"), Color("a57be0")]
## Dusk begins this far through the day (WorldState: 660 of 1200 s).
const DUSK_AT := 0.55

var have := 0
var need := 0
var word := "color"
## How far through the day, 0 at dawn.
var day_part := 0.0

var _fill := 0.0
var _pop := 0.0
var _t := 0.0


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func met() -> bool:
	return need > 0 and have >= need


## Short with the sun going down.
func alarm() -> bool:
	return need > 0 and have < need and day_part >= DUSK_AT


func show_quota(now_have: int, now_need: int, now_word: String, part: float) -> void:
	var was_met := met()
	var same_day := now_need == need
	if now_have != have or now_need != need:
		_pop = 1.0
	have = now_have
	need = now_need
	word = now_word
	day_part = clampf(part, 0.0, 1.0)
	visible = need > 0
	if met() and not was_met and same_day and is_inside_tree():
		var sound := get_node_or_null(^"/root/Sound")
		if sound != null:
			sound.call("play", &"bloom_fanfare")


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	_pop = maxf(0.0, _pop - delta * 2.2)
	_fill = lerpf(_fill, clampf(float(have) / maxf(1.0, float(need)), 0.0, 1.0), minf(1.0, delta * 4.0))
	queue_redraw()


func _draw() -> void:
	var beat := (0.5 + 0.5 * sin(_t * 5.0)) if alarm() else 0.0
	var grow := 1.0 + 0.06 * sin(_pop * PI) + 0.015 * beat
	draw_set_transform(Vector2(0.0, SIZE.y * 0.5) * (1.0 - grow), 0.0, Vector2.ONE * grow)
	var edge := HouseStyleScript.TICK_GREEN if met() else (RED.lerp(Color(1.0, 0.7, 0.6), beat) if alarm()
		else HouseStyleScript.GOLD)
	var box := StyleBoxFlat.new()
	box.bg_color = HouseStyleScript.PLUM_DARK.lerp(RED, 0.28 + 0.2 * beat) if alarm() else HouseStyleScript.PLUM_DARK
	box.bg_color.a = 0.94
	box.border_color = edge
	box.set_border_width_all(3)
	box.set_corner_radius_all(18)
	box.shadow_color = Color(0, 0, 0, 0.3)
	box.shadow_size = 5
	draw_style_box(box, Rect2(Vector2.ZERO, SIZE))
	_draw_jar(Rect2(16, 12, 54, 80))
	var font: Font = MenuStyleScript.numeral_font()
	var ink := Color(1.0, 0.82, 0.78) if alarm() else HouseStyleScript.CREAM
	var count := str(have)
	draw_string(font, Vector2(86, 50), count, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, ink)
	var x := 86.0 + font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x + 6.0
	var rest := "/ %d %s" % [need, word]
	draw_string(font, Vector2(x, 50), rest, HORIZONTAL_ALIGNMENT_LEFT, SIZE.x - x - 62.0, 22, Color(ink, 0.85))
	_draw_day(86.0, SIZE.x - 24.0, 78.0)
	if met():
		var c := Vector2(SIZE.x - 36.0, 34.0)
		draw_circle(c, 17.0, HouseStyleScript.TICK_GREEN)
		draw_polyline(PackedVector2Array([c + Vector2(-8, 0), c + Vector2(-2, 7), c + Vector2(9, -7)]),
			Color.WHITE, 4.0, true)
	elif alarm():
		_draw_taken(Vector2(SIZE.x - 38.0, 33.0), beat)
	draw_set_transform(Vector2.ZERO)


## The jar: color fills it from the bottom in the rainbow's bands, with a live surface.
func _draw_jar(r: Rect2) -> void:
	var glass := Rect2(r.position + Vector2(0, 12), r.size - Vector2(0, 12))
	var back := StyleBoxFlat.new()
	back.bg_color = Color(1, 1, 1, 0.10)
	back.set_corner_radius_all(13)
	draw_style_box(back, glass)
	var inner := glass.grow(-5.0)
	var top := inner.end.y - inner.size.y * _fill
	if _fill > 0.01:
		var n := BANDS.size()
		var band := inner.size.y / float(n)
		for i in n:
			var y1 := inner.end.y - band * float(i)
			var y0 := maxf(y1 - band, top)
			if y0 >= y1:
				break
			var sb := StyleBoxFlat.new()
			sb.bg_color = BANDS[n - 1 - i]
			if i == 0:
				sb.corner_radius_bottom_left = 8
				sb.corner_radius_bottom_right = 8
			draw_style_box(sb, Rect2(inner.position.x, y0, inner.size.x, y1 - y0 + 0.5))
		if _fill < 0.99:
			var wave := PackedVector2Array()
			for i in 9:
				var k := float(i) / 8.0
				wave.append(Vector2(inner.position.x + inner.size.x * k, top + sin(k * TAU + _t * 3.0) * 1.6))
			draw_polyline(wave, Color(1, 1, 1, 0.85), 2.5, true)
	draw_line(glass.position + Vector2(10, 12), glass.position + Vector2(10, glass.size.y - 16), Color(1, 1, 1, 0.5), 3.5, true)
	var rim := StyleBoxFlat.new()
	rim.draw_center = false
	rim.border_color = Color(1, 1, 1, 0.75)
	rim.set_border_width_all(2)
	rim.set_corner_radius_all(13)
	draw_style_box(rim, glass)
	var lid := StyleBoxFlat.new()
	lid.bg_color = HouseStyleScript.GOLD
	lid.set_corner_radius_all(5)
	draw_style_box(lid, Rect2(r.position + Vector2(6, 2), Vector2(r.size.x - 12, 12)))


## The day as a track: gold behind the sun, the moon waiting at the end.
func _draw_day(x0: float, x1: float, y: float) -> void:
	var at := lerpf(x0 + 10.0, x1 - 18.0, day_part)
	draw_line(Vector2(x0, y), Vector2(x1 - 10.0, y), Color(1, 1, 1, 0.18), 6.0, true)
	draw_line(Vector2(x0, y), Vector2(at, y), RED if alarm() else HouseStyleScript.GOLD, 6.0, true)
	var m := Vector2(x1 - 6.0, y)
	draw_circle(m, 10.0, Color("dfe4ff"))
	draw_circle(m + Vector2(5, -3), 8.5, HouseStyleScript.PLUM_DARK)
	var s := Vector2(at, y)
	for i in 8:
		var d := Vector2.from_angle(i * TAU / 8.0 + _t * 0.4)
		draw_line(s + d * 8.0, s + d * 13.0, Color("ffd86a"), 3.0, true)
	draw_circle(s, 8.5, Color("ffd86a"))


## What it costs: a pony's head in a crate's bars.
func _draw_taken(c: Vector2, beat: float) -> void:
	draw_circle(c, 22.0, Color(0, 0, 0, 0.35))
	var coat := Color(1.0, 0.86, 0.9)
	var head := PackedVector2Array([Vector2(-6, -9), Vector2(-3, -16), Vector2(2, -9), Vector2(8, -4),
		Vector2(12, 4), Vector2(9, 9), Vector2(2, 8), Vector2(0, 14), Vector2(-10, 14), Vector2(-11, 0)])
	var mane := PackedVector2Array([Vector2(-4, -11), Vector2(-12, -8), Vector2(-15, 2), Vector2(-14, 13),
		Vector2(-9, 14), Vector2(-8, 2)])
	for set_ in [[mane, BANDS[5]], [head, coat]]:
		var pts := PackedVector2Array()
		for p: Vector2 in set_[0]:
			pts.append(c + p)
		draw_colored_polygon(pts, set_[1])
	draw_circle(c + Vector2(2, -2), 2.4, HouseStyleScript.INK)
	for i in 4:
		var x := -13.5 + 9.0 * float(i)
		draw_line(c + Vector2(x, -18), c + Vector2(x, 18), RED.lerp(Color.WHITE, 0.25 + 0.35 * beat), 3.0, true)
	draw_arc(c, 21.0, 0.0, TAU, 40, RED.lerp(Color.WHITE, 0.25 + 0.35 * beat), 3.0, true)
