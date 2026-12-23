extends RefCounted
## THE DRAWING DERPY LEAVES YOU (world/dead_letters.gd): in crayon, you and her, holding a letter between you.
## Your colors are your own.


static func texture(coat: Color, mane: Color) -> ImageTexture:
	var img := Image.new()
	img.load_svg_from_string(_svg(coat, mane), 2.0)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## The same line, three times over, never quite in the same place.
static func _wax(d: String, col: String, w: float) -> String:
	var out := ""
	for i in 3:
		out += "<path d='%s' transform='translate(%.1f %.1f) rotate(%.2f 250 180)' fill='none' stroke='#%s' stroke-width='%.1f' stroke-linecap='round' stroke-linejoin='round' opacity='0.75'/>" % [
			d, [0.0, 1.8, -1.6][i], [0.0, -1.4, 1.7][i], [0.0, 0.35, -0.3][i], col, w * [1.0, 0.7, 0.6][i]]
	return out


## Filled in the way a filly fills in: to and fro, and out over the edge here and there.
static func _scribble(x: float, y: float, w: float, h: float, col: String, seed_: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var d := "M%.0f %.0f" % [x, y]
	var k := 0
	var at := y
	while at < y + h:
		at += h / maxf(6.0, h / 9.0)
		k += 1
		var u := clampf((at - y) / h, 0.0, 1.0)
		var half := w * 0.5 * sqrt(maxf(0.12, 1.0 - pow(u * 2.0 - 1.0, 2.0)))
		d += " L%.0f %.0f" % [x + w * 0.5 + (half if k % 2 == 0 else -half) + rng.randf_range(-6, 6), at + rng.randf_range(-3, 3)]
	return "<path d='%s' fill='none' stroke='#%s' stroke-width='9' stroke-linecap='round' stroke-linejoin='round' opacity='0.8'/>" % [d, col]


static func _pony(x: float, coat: String, mane: String, crossed: bool, flip: bool) -> String:
	var dark := Color.html(coat).darkened(0.45).to_html(false)
	var hair := Color.html(mane).darkened(0.15).to_html(false)
	var s := ""
	s += _scribble(-38, 60, 84, 52, coat, 3)
	s += _scribble(28, -14, 74, 68, coat, 4)
	s += _wax("M-40 84 C-44 58 40 52 50 78 C56 108 40 116 0 116 C-30 116 -40 106 -40 84", dark, 4.5)
	for l: float in [-32, -14, 20, 38]:
		s += _wax("M%.0f 112 L%.0f 164 L%.0f 164 L%.0f 113" % [l, l - 2, l + 11, l + 10], dark, 4.0)
	s += _wax("M30 20 C26 -20 104 -24 106 18 C108 52 70 60 48 50 C36 44 30 36 30 20", dark, 4.5)
	s += _wax("M44 -8 L42 -30 L60 -14", dark, 4.0)
	# Hair, all one go.
	s += _wax("M34 34 C10 30 14 4 30 6 C18 -14 40 -26 50 -14 C62 -30 88 -26 86 -8", mane, 11.0)
	s += _wax("M-42 80 C-70 78 -62 112 -76 122 C-60 126 -50 112 -46 96", mane, 10.0)
	s += _wax("M34 34 C10 30 14 4 30 6", hair, 2.5)
	# Eyes: hers go where they like.
	for e in 2:
		var ex := 62.0 + 26.0 * e
		s += "<ellipse cx='%.0f' cy='14' rx='10' ry='13' fill='#ffffff' stroke='#%s' stroke-width='3.5'/>" % [ex, dark]
		var p := Vector2(ex + (2 if e == 0 else 1), 16) if not crossed else Vector2(ex + (-4 if e == 0 else 5), 8 if e == 0 else 21)
		s += "<circle cx='%.1f' cy='%.1f' r='4.6' fill='#%s'/>" % [p.x, p.y, "c99a16" if crossed else "2b2333"]
	s += _wax("M62 36 C70 48 90 46 96 34", "c0394f", 4.0)
	if crossed:
		s += _wax("M-8 66 C-26 30 -52 34 -60 44 C-48 48 -40 60 -20 72", dark, 4.0)
		for b: Array in [[-22, 88, 7], [-8, 98, 6], [-24, 102, 5]]:
			s += "<circle cx='%d' cy='%d' r='%d' fill='none' stroke='#6fb9e8' stroke-width='3'/>" % b
	return "<g transform='translate(%.0f 118) scale(%s1.12 1.12)'>%s</g>" % [x, "-" if flip else "", s]


static func _svg(coat: Color, mane: Color) -> String:
	var s := "<svg xmlns='http://www.w3.org/2000/svg' width='500' height='360' viewBox='0 0 500 360'><rect width='500' height='360' fill='#fbf4e2'/>"
	s += "<path d='M0 118 H500 M0 236 H500' stroke='#eadfc4' stroke-width='3'/><path d='M250 0 V360' stroke='#eadfc4' stroke-width='3'/>"
	# A sun with a face, the grass, a muffin.
	s += _scribble(18, 12, 66, 60, "ffd24a", 9) + _wax("M50 8 C84 8 90 44 84 58 C70 84 24 80 18 48 C16 24 30 10 50 8", "f0a820", 4.0)
	for r: Array in [[96, 40, 122, 42], [88, 66, 110, 84], [66, 84, 74, 108], [36, 84, 30, 106]]:
		s += _wax("M%d %d L%d %d" % r, "f0a820", 4.5)
	var grass := "M4 318"
	for i in 30:
		grass += " L%d %d L%d %d" % [i * 17 + 10, 296 + (i * 7) % 12, i * 17 + 18, 320]
	s += _wax(grass, "5cab3c", 5.0)
	s += _pony(118, "bdc3d0", "f3e27a", true, false)
	s += _pony(384, coat.to_html(false), mane.to_html(false), false, true)
	# What they hold between them.
	s += "<rect x='224' y='150' width='56' height='38' fill='#ffffff' transform='rotate(-6 252 169)'/>" + _wax("M224 154 L278 148 L282 184 L228 190 Z M224 154 L254 172 L278 148", "8a7a9a", 3.5)
	s += _wax("M252 128 C240 108 222 124 252 146 C282 124 264 108 252 128", "e2415c", 6.0)
	s += _wax("M418 40 L424 70 L456 70 L462 40 M410 40 C406 22 426 12 440 16 C458 10 474 24 470 40 Z", "a8693a", 5.0)
	return s + "</svg>"
