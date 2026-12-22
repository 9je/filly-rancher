class_name MarkArt
extends RefCounted
## THE CUTIE MARK SYMBOLS, DRAWN (playtest 2026-12-21 N3: "Stamp symbols kinda shit"). They were
## signed distance shapes in one fill and one detail; these are pictures (tools/marks/
## build_marks.py -> assets/marks/*.png) whose channels are inks: red the fill, green the
## detail, blue white, and what is left the outline, the fill's own dark. So every symbol still
## takes any two colours. MarkComposer and MarkLayout both lay marks from here.

const DIR := "res://assets/marks/%s.png"
const FULL := 256

## name -> {size -> Image}: the picture at 256, 128, 64 and 32, so a small stamp stays smooth.
static var _art := {}


static func has(name: String) -> bool:
	return not _levels(name).is_empty()


static func _levels(name: String) -> Dictionary:
	if _art.has(name):
		return _art[name]
	var out := {}
	var path := DIR % name
	if ResourceLoader.exists(path):
		var img := load(path) as Image
		if img != null:
			var at := img.duplicate() as Image
			out[FULL] = at
			for s: int in [128, 64, 32]:
				at = at.duplicate() as Image
				at.resize(s, s, Image.INTERPOLATE_BILINEAR)
				out[s] = at
	_art[name] = out
	return out


## The outline that goes with a fill.
static func line_of(a: Color) -> Color:
	return Color(a.r * 0.34, a.g * 0.32, a.b * 0.42, 1.0)


## Lay symbol `name` over `img`: centred at `at` (0 to 1), `scale` of the mark wide, turned `rot`.
static func lay(img: Image, name: String, at: Vector2, scale: float, rot: float, a: Color, b: Color) -> void:
	var levels := _levels(name)
	if levels.is_empty():
		return
	var size := img.get_width()
	var wide := maxf(scale * size, 1.0)
	var level := FULL
	while level > 32 and float(level) * 0.5 >= wide * 0.9:
		level /= 2
	var art: Image = levels[level]
	var line := line_of(a)
	var reach := scale * 0.71
	var x0 := maxi(int((at.x - reach) * size), 0)
	var x1 := mini(int((at.x + reach) * size) + 1, size - 1)
	var y0 := maxi(int((at.y - reach) * size), 0)
	var y1 := mini(int((at.y + reach) * size) + 1, size - 1)
	var step := Vector2(1, 0).rotated(-rot) * (level / wide)
	var down := Vector2(0, 1).rotated(-rot) * (level / wide)
	var mid := Vector2(level, level) * 0.5 - Vector2(0.5, 0.5)
	var from := Vector2(x0 + 0.5, y0 + 0.5) - at * size
	var top := level - 1
	for y in range(y0, y1 + 1):
		var q := mid + step * from.x + down * (from.y + (y - y0))
		for x in range(x0, x1 + 1):
			var p := q
			q += step
			if p.x < 0.0 or p.y < 0.0 or p.x >= top or p.y >= top:
				continue
			var ix := int(p.x)
			var iy := int(p.y)
			var fx := p.x - ix
			var fy := p.y - iy
			var c := art.get_pixel(ix, iy).lerp(art.get_pixel(ix + 1, iy), fx) \
				.lerp(art.get_pixel(ix, iy + 1).lerp(art.get_pixel(ix + 1, iy + 1), fx), fy)
			if c.a <= 0.004:
				continue
			var k := maxf(0.0, 1.0 - c.r - c.g - c.b)
			var out := Color(a.r * c.r + b.r * c.g + c.b + line.r * k, a.g * c.r + b.g * c.g + c.b + line.g * k,
				a.b * c.r + b.b * c.g + c.b + line.b * k, c.a)
			img.set_pixel(x, y, img.get_pixel(x, y).blend(out))
