class_name MarkPaint
extends RefCounted
## THE PIXELS UNDER THE CUTIE MARK CANVAS. Every operation the painting widget performs,
## as static functions on a plain Image, so the whole of "does the brush work" is GUT
## testable in milliseconds without a Control, a mouse or a viewport
## (game/test/test_mark_paint.gd). game/ui/mark_canvas.gd is the widget; it owns the undo
## stack, the tool state and the input, and it does no pixel arithmetic of its own.
##
## SIXTY FOUR SQUARE, RGBA8, TRANSPARENT WHERE SHE HAS NOT PAINTED. Small enough that the
## whole drawing is a few kilobytes of PNG inside one JSON save
## (game/systems/player_look.gd), large enough to draw a recognisable apple. Transparency is
## load bearing rather than cosmetic: the mark is projected onto the coat as a decal, and
## the coat has to show through everywhere she did not draw.
##
## EVERY WRITE IS CLIPPED. A brush half off the edge paints the half that is on it; a brush
## entirely off the canvas paints nothing. Nothing here ever wraps, because a stroke that
## reappeared on the far side would be a drawing tool that lies about where the ink went.

const SIZE := 128
const FORMAT := Image.FORMAT_RGBA8

## Brush radii, in pixels, that the widget offers. A radius of 0 is one pixel.
const BRUSHES: Array[int] = [1, 2, 4, 8]

## Fully transparent, which is also "she has not drawn anything yet".
const EMPTY := Color(0.0, 0.0, 0.0, 0.0)


static func blank() -> Image:
	var image: Image = Image.create_empty(SIZE, SIZE, false, FORMAT)
	image.fill(EMPTY)
	return image


static func copy_of(image: Image) -> Image:
	if image == null:
		return blank()
	return Image.create_from_data(image.get_width(), image.get_height(), false,
		image.get_format(), image.get_data())


static func clear(image: Image) -> void:
	if image != null:
		image.fill(EMPTY)


## A round brush `radius` pixels from middle to edge, its edge smoothed (2026-12-21, N3: it was
## a square block of pixels). Ink blends over what is there; clear ink rubs out.
static func dot(image: Image, at: Vector2i, colour: Color, radius: int) -> void:
	stroke(image, at, at, colour, radius)


## One smooth stroke from `from` to `to`: every pixel by its distance to the line between them.
static func stroke(image: Image, from: Vector2i, to: Vector2i, colour: Color,
		radius: int) -> void:
	if image == null:
		return
	# The eraser reaches a pixel further, so it takes a stroke's smooth edge off with it.
	var r := maxf(0.0, radius) + (1.5 if colour.a <= 0.0 else 0.5)
	var a := Vector2(from)
	var along := Vector2(to) - a
	var long2 := maxf(along.length_squared(), 0.0001)
	var pad := int(ceil(r)) + 1
	for y in range(maxi(mini(from.y, to.y) - pad, 0), mini(maxi(from.y, to.y) + pad, image.get_height() - 1) + 1):
		for x in range(maxi(mini(from.x, to.x) - pad, 0), mini(maxi(from.x, to.x) + pad, image.get_width() - 1) + 1):
			var p := Vector2(x, y)
			var k := clampf((p - a).dot(along) / long2, 0.0, 1.0)
			var cover := clampf(r + 0.5 - p.distance_to(a + along * k), 0.0, 1.0)
			if cover <= 0.0:
				continue
			var was := image.get_pixel(x, y)
			if colour.a <= 0.0:
				var left := was.a * (1.0 - cover)
				image.set_pixel(x, y, Color(was, left) if left > 0.004 else EMPTY)
			elif cover >= 1.0:
				image.set_pixel(x, y, colour)
			else:
				image.set_pixel(x, y, was.blend(Color(colour, colour.a * cover)))


## THE MARK IS THE ROUND PATCH, NOT THE SQUARE ROUND IT (N3: "being able to draw outside the
## circle is off"): nothing shows or is kept past the circle the canvas draws. `rim`: how far
## inside the picture's edge the circle stops, as a share of its width.
const RIM := 0.012


static func clip_round(image: Image) -> void:
	var n := image.get_width()
	var mid := Vector2(n, n) * 0.5
	var r := n * (0.5 - RIM)
	for y in n:
		# Only the ends of each row are outside it.
		var dy := absf(y + 0.5 - mid.y)
		var half := sqrt(maxf(0.0, r * r - dy * dy))
		var inner := int(mid.x - half) + 2
		for x in inner if half > 1.0 else int(mid.x) + 1:
			for px: int in [x, n - 1 - x]:
				var keep := clampf(r + 0.5 - Vector2(px + 0.5, y + 0.5).distance_to(mid), 0.0, 1.0)
				if keep >= 1.0:
					continue
				var c := image.get_pixel(px, y)
				if c.a > 0.0:
					image.set_pixel(px, y, Color(c, c.a * keep) if keep > 0.0 else EMPTY)


static func in_circle(at: Vector2i, slack := 0.0) -> bool:
	return Vector2(at.x + 0.5, at.y + 0.5).distance_to(Vector2(SIZE, SIZE) * 0.5) <= SIZE * (0.5 - RIM) + slack


## AN ASYMMETRIC FIGURE, FOR PROVING WHICH WAY UP A FLANK IS. Not a stamp, and never
## offered to the player: game/systems/mark_stamps.gd holds the shapes she may start from.
## This one exists so that game/test/test_cutie_mark.gd, scenes/test/creation_test.gd and
## the model gallery's --mark row all check the SAME drawing, and so that a person looking
## at a rendered flank can say "that is an F" or "that is not one".
##
## AN F, AND AN F ON PURPOSE. It has no symmetry of any kind: turn it upside down and it
## stops being an F, mirror it and it stops being an F, and turn it half way round (which
## is what a flip plus a mirror is, and what the 2026-08-31 playtest actually saw) and it
## stops being an F. A heart or a star would have survived at least one of those three.
static func orientation_probe(colour := Color(0.10, 0.10, 0.12, 1.0)) -> Image:
	var image: Image = blank()
	# The spine, down the LEFT of the canvas; y grows downward, so 8 is near the top.
	stroke(image, Vector2i(18, 8), Vector2i(18, 56), colour, 3)
	# The long top arm and the short middle one, both reaching RIGHT.
	stroke(image, Vector2i(18, 11), Vector2i(50, 11), colour, 3)
	stroke(image, Vector2i(18, 30), Vector2i(40, 30), colour, 3)
	return image


static func is_blank(image: Image) -> bool:
	if image == null:
		return true
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.0:
				return false
	return true


## Pixel for pixel, which is what "round trips pixel identical" means in the save test.
## Compares the raw buffers rather than pixel by pixel: a PNG round trip preserves bytes,
## and a byte comparison is the strongest statement available.
static func equal(a: Image, b: Image) -> bool:
	if a == null or b == null:
		return false
	if a.get_width() != b.get_width() or a.get_height() != b.get_height():
		return false
	if a.get_format() != b.get_format():
		return false
	return a.get_data() == b.get_data()



## FILL (character customization 2026-12-11, "better cutie mark editor"): the bucket. Every
## pixel joined to `at` (four ways) that matches its colour becomes `colour`; all fully clear
## pixels count as one colour. Returns how many changed.
static func fill(image: Image, at: Vector2i, colour: Color) -> int:
	if image == null or at.x < 0 or at.y < 0 or at.x >= image.get_width() or at.y >= image.get_height():
		return 0
	var target := image.get_pixelv(at)
	if _same(target, colour):
		return 0
	var w := image.get_width()
	var h := image.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack: Array[Vector2i] = [at]
	var n := 0
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h:
			continue
		var k := p.y * w + p.x
		if seen[k] == 1:
			continue
		seen[k] = 1
		var here := image.get_pixelv(p)
		if not _same(here, target):
			# A stroke's smooth edge: the fill goes in behind it, so no pale seam is left.
			if target.a < 0.05 and here.a < 0.99 and colour.a > 0.0:
				image.set_pixelv(p, colour.blend(here))
			continue
		image.set_pixelv(p, colour)
		n += 1
		stack.append(Vector2i(p.x + 1, p.y))
		stack.append(Vector2i(p.x - 1, p.y))
		stack.append(Vector2i(p.x, p.y + 1))
		stack.append(Vector2i(p.x, p.y - 1))
	return n


static func _same(a: Color, b: Color) -> bool:
	if a.a < 0.05 and b.a < 0.05:
		return true
	return absf(a.r - b.r) < 0.02 and absf(a.g - b.g) < 0.02 and absf(a.b - b.b) < 0.02 \
		and absf(a.a - b.a) < 0.02
