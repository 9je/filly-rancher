class_name CasinoPaint
extends RefCounted
## THE CASINO'S OWN DRAWING VOCABULARY. game/ui/menu_style.gd owns the panel chrome every
## menu in the game shares; this file owns the felt, the chips, the cards and the glyphs that
## only the Palace has. Static only, no state, no scene, preloaded by path.
##
## THERE ARE NO 2D ART ASSETS IN THIS PROJECT AND THIS FILE ACQUIRES NONE. Everything below
## is a polygon, an arc, a StyleBoxFlat or a string. If it cannot be one of those four it is
## not in this slice: no texture, no Gradient resource on disk, no nine patch, no atlas.
##
## EVERY GLYPH IS SPLIT IN TWO, and the split is the whole reason drawn art can ship in a
## project whose CI has no GPU. The *_points() half is pure geometry with no CanvasItem in
## sight, so game/test/test_casino_paint.gd can assert that a star has ten points and that
## none of them leaks outside the box it was handed. The draw_* half is three lines feeding
## those points to draw_colored_polygon.
##
## THE PALETTE IS THE PALACE'S OWN. PLUM and GOLD are Buildings/Palace's wall_color and
## trim_color read straight out of game/world/ranch.tscn, so the building and its interior
## agree with each other by construction rather than by taste.
##
## NOTHING HERE ROLLS ANYTHING. See test_casino_paint.gd's last test.

const MenuStyleScript := preload("res://ui/menu_style.gd")
const SlotsScript := preload("res://systems/slots.gd")
const CourtArtScript := preload("res://ui/court_art.gd")

# --- the palette ----------------------------------------------------------------------------

const FELT := Color(0.09, 0.32, 0.20)
const FELT_DARK := Color(0.05, 0.20, 0.13)
const FELT_LINE := Color(1.00, 0.94, 0.72, 0.22)
const PLUM := Color(0.36, 0.16, 0.42)
const PLUM_DARK := Color(0.22, 0.09, 0.27)
const GOLD := Color(0.98, 0.86, 0.45)
const GOLD_DIM := Color(0.62, 0.53, 0.28)
const CARD_FACE := Color(0.97, 0.96, 0.93)
const CARD_RED := Color(0.78, 0.16, 0.20)
const CARD_INK := Color(0.11, 0.10, 0.14)

## The Cloudsdale pocket, which no bet may name. Pale enough that it reads as absent from the
## rainbow rather than as a seventh colour somebody forgot to let you back.
const HOUSE_SILVER := Color(0.80, 0.84, 0.90)

## ONE PER TableMenu.STAKES ENTRY, in ascending order, the way a real cage stacks them:
## white for the small one, green for the middle, black and gold for the big one.
const CHIP_COLORS: Array[Color] = [
	Color(0.90, 0.90, 0.92),
	Color(0.16, 0.52, 0.30),
	Color(0.13, 0.12, 0.16),
]

## SIX COLOURS, THREE PLACES, ONE RAINBOW. Indexed by Wheel.Colour, and the same six are the
## wheel's bands, the six race lanes and the slot machine's RAINBOW symbol, so the building
## reads as one building rather than as three screens that happened to be written together.
const BAND_COLORS: Array[Color] = [
	Color(0.85, 0.24, 0.26),
	Color(0.93, 0.55, 0.20),
	Color(0.95, 0.82, 0.28),
	Color(0.33, 0.68, 0.36),
	Color(0.27, 0.52, 0.86),
	Color(0.60, 0.38, 0.82),
]

## THE SIX RACING SILKS, by lane: the form guide, the gate, the ground under each runner and
## the finish card all read these (N59, 2026-12-21: the track wore the wheel's bands while the
## card wore silks of its own, so runner 2 was blue on paper and orange on the dirt).
const RACE_SILKS: Array[Color] = [Color(0.86, 0.20, 0.26), Color(0.22, 0.46, 0.90),
	Color(0.98, 0.78, 0.18), Color(0.22, 0.66, 0.40), Color(0.62, 0.30, 0.82),
	Color(0.96, 0.52, 0.18)]


static func race_silks(lane: int) -> Color:
	return RACE_SILKS[posmod(lane, RACE_SILKS.size())]


## THE BIG WHEEL'S FIVE TIER COLOURS, indexed by Wheel.Tier (1x, 3x, 5x, 17x, 23x), the way
## the Rust wheel colours its own: the common tier a warm gold, the jackpot a red you can see
## across the room. Here rather than on the wheel's felt so the lobby tile paints the same
## wheel the table does.
const TIER_COLOURS: Array[Color] = [
	Color(0.96, 0.78, 0.26),
	Color(0.30, 0.72, 0.42),
	Color(0.27, 0.55, 0.92),
	Color(0.63, 0.38, 0.88),
	Color(0.92, 0.24, 0.30),
]

## Hearts, diamonds, spades, clubs, in the order Blackjack's own card index implies:
## card / Blackjack.RANKS. See game/ui/blackjack_menu.gd on why that is presentation only.
const SUIT_COLORS: Array[Color] = [CARD_RED, CARD_RED, CARD_INK, CARD_INK]

## Rainboom's six bands, red at the top, for the tile and the game's own trail.
const RAINBOW_BANDS: Array[Color] = [Color(0.93, 0.25, 0.28), Color(0.97, 0.58, 0.20),
	Color(0.98, 0.86, 0.30), Color(0.36, 0.78, 0.40), Color(0.30, 0.58, 0.95),
	Color(0.62, 0.38, 0.86)]

## Segments in a drawn ellipse. 28 is smooth at a 34 px chip and still cheap at a stack of
## eight; a circle would be draw_circle's job, and Godot has no ellipse call at all.
const ELLIPSE_SEGMENTS := 28

## Segments per annular sector arc. The wheel has 25 of them, so this is 25 * 2 * 6 points.
const SECTOR_SEGMENTS := 6

## The one focus treatment in the whole casino, so "where am I" is answered identically on
## every screen. Alpha breathes between these two on the phase the stage advances.
const FOCUS_WIDTH := 3.0
const FOCUS_INSET := 2.0
const FOCUS_ALPHA_LOW := 0.72
const FOCUS_ALPHA_HIGH := 1.0


## A filled, bordered, rounded rectangle: the single most used call in the slice.
##
## BUILT ON A StyleBoxFlat RATHER THAN ON GENERATED POLYGONS, and drawn straight onto an
## arbitrary CanvasItem through StyleBox.draw(). A StyleBoxFlat already has per corner radii,
## a border and an anti aliased edge; hand rolling that as a polygon is fifty lines that draw
## a worse rectangle.
static func rounded(ci: CanvasItem, rect: Rect2, radius: float, fill: Color,
		border: Color, border_width: float) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(int(radius))
	box.set_border_width_all(int(border_width))
	box.border_color = border
	box.anti_aliasing = true
	box.draw(ci.get_canvas_item(), rect)


## The points of an ellipse centred at `centre`. Godot has draw_circle and no ellipse call,
## and a chip seen at a slight angle is an ellipse.
static func ellipse_points(centre: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in ELLIPSE_SEGMENTS:
		var a: float = TAU * float(i) / float(ELLIPSE_SEGMENTS)
		out.append(centre + Vector2(cos(a) * rx, sin(a) * ry))
	return out


static func ellipse(ci: CanvasItem, centre: Vector2, rx: float, ry: float,
		fill: Color, rim: Color) -> void:
	var points: PackedVector2Array = ellipse_points(centre, rx, ry)
	ci.draw_colored_polygon(points, fill)
	var closed: PackedVector2Array = points.duplicate()
	closed.append(points[0])
	ci.draw_polyline(closed, rim, 2.0, true)


## ONE POCKET OF THE WHEEL: the ring between `inner` and `outer` from `from_angle` to
## `to_angle`, as a closed polygon. Out along the near arc and back along the far one, so the
## winding is consistent and draw_colored_polygon fills it rather than bowtieing it.
static func sector_points(centre: Vector2, inner: float, outer: float,
		from_angle: float, to_angle: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in SECTOR_SEGMENTS + 1:
		var a: float = lerpf(from_angle, to_angle, float(i) / float(SECTOR_SEGMENTS))
		out.append(centre + Vector2(cos(a), sin(a)) * outer)
	for i: int in SECTOR_SEGMENTS + 1:
		var a: float = lerpf(to_angle, from_angle, float(i) / float(SECTOR_SEGMENTS))
		out.append(centre + Vector2(cos(a), sin(a)) * inner)
	return out


## A CASINO CHIP. A filled ellipse, an inset lighter ring at 0.68 of the radius, six white
## edge dashes and a gold rim. `edge_marks` off gives the flat token used at small sizes,
## where six dashes are three pixels of noise rather than a chip.
static func chip(ci: CanvasItem, centre: Vector2, radius: float, colour: Color,
		edge_marks: bool) -> void:
	var ry: float = radius * 0.82
	ellipse(ci, centre, radius, ry, colour, GOLD_DIM)
	ellipse(ci, centre, radius * 0.68, ry * 0.68, colour.lightened(0.18),
		Color(colour.lightened(0.35), 0.6))
	if not edge_marks:
		return
	for i: int in 6:
		var a: float = TAU * float(i) / 6.0
		var inner: Vector2 = centre + Vector2(cos(a) * radius * 0.80, sin(a) * ry * 0.80)
		var outer: Vector2 = centre + Vector2(cos(a) * radius * 0.97, sin(a) * ry * 0.97)
		ci.draw_line(inner, outer, Color(1.0, 1.0, 1.0, 0.85), 3.0, true)


## A STACK READS AS A STACK: `count` chips bottom up, the top one full and the rest showing
## only their rim. Caps at CHIP_STACK_MAX drawn chips with a small "x N" beside it, because a
## stack of forty chips is a column of mush and a number is what the player actually wants.
const CHIP_STACK_MAX := 8


static func chip_stack(ci: CanvasItem, base: Vector2, count: int, colour: Color,
		step: float) -> void:
	var drawn: int = mini(count, CHIP_STACK_MAX)
	for i: int in drawn:
		var at: Vector2 = base - Vector2(0.0, step * float(i))
		var top: bool = i == drawn - 1
		chip(ci, at, step * 2.6, colour, top)


## THE READING PLATE: a gold trimmed panel carrying a title and a body, so the two "reading
## matter" tabs in this building (the wheel's rules, blackjack's placard, the race card) stop
## being loose Labels in a column and start being a page.
static func plate(ci: CanvasItem, rect: Rect2, font: Font, title: String,
		body: Array[String]) -> void:
	rounded(ci, rect, 12.0, Color(FELT_DARK, 0.92), GOLD_DIM, 2.0)
	var y: float = rect.position.y + 34.0
	if not title.is_empty():
		text(ci, font, Vector2(rect.position.x + 22.0, y), title,
			MenuStyleScript.TITLE_SIZE, GOLD, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 44.0)
		y += 34.0
	for line: String in body:
		text(ci, font, Vector2(rect.position.x + 22.0, y), line,
			MenuStyleScript.ROW_SIZE, MenuStyleScript.COLOR_NAME,
			HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 44.0)
		y += 28.0


## OUTLINE PASS THEN COLOUR PASS, the same two pass discipline game/ui/hud.gd's _ring() uses
## and for the same reason: this game draws over a bright green field under a bright sky, and
## unoutlined text on that is genuinely unreadable. Every string the casino draws goes through
## here so no stage can forget it.
static func text(ci: CanvasItem, font: Font, at: Vector2, string: String, size: int,
		colour: Color, align: int, max_width: float) -> void:
	if font == null or string.is_empty():
		return
	ci.draw_string_outline(font, at, string, align, max_width, size,
		MenuStyleScript.OUTLINE_SIZE, MenuStyleScript.OUTLINE_COLOR)
	ci.draw_string(font, at, string, align, max_width, size, colour)


## THE TEXT SIZE SETTING REACHES THE FELT, AND NOTHING SPILLS (2026-11-05). The owner's
## playtest saw a rules box cut off on the right and a banner whose words ran out of their
## plate: draw_string() with a max width CLIPS, silently. So every drawn label on a casino
## stage now goes through fit_size(): the size the player asked for (Settings.text_size, via
## MenuStyle.font_px()), shrunk a pixel at a time until the string fits the width it was given.
## A label can get smaller to fit its box; it can never get out of it.
const MIN_FIT_PX := 9


static func fit_size(font: Font, string: String, size: int, max_width: float) -> int:
	var px: int = MenuStyleScript.font_px(size)
	if font == null or max_width <= 0.0:
		return px
	while px > MIN_FIT_PX and font.get_string_size(string, HORIZONTAL_ALIGNMENT_LEFT, -1,
			px).x > max_width:
		px -= 1
	return px


## The same, bounded in height too, for a label that has a box rather than a line.
static func fit_box_size(font: Font, string: String, size: int, box: Vector2) -> int:
	var px: int = fit_size(font, string, size, box.x)
	while px > MIN_FIT_PX and font.get_height(px) > box.y:
		px -= 1
	return px


## PRINTED ON THE FELT ALONG AN ARC (Fable AAA round 4: the 3 to 2 line was grey on green).
## `string` is laid glyph by glyph along the circle about `centre` at `radius`, centred on
## `mid` (radians, PI / 2 being straight below the centre), each glyph upright to the arc,
## reading left to right as a real table's print does. A dark copy two pixels down first.
static func arc_text(ci: CanvasItem, font: Font, centre: Vector2, radius: float, mid: float,
		string: String, size: int, colour: Color) -> void:
	if font == null or string.is_empty():
		return
	var px: int = MenuStyleScript.font_px(size)
	var total: float = font.get_string_size(string, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	# Left to right is decreasing angle below the centre.
	var angle: float = mid + total * 0.5 / radius
	for i in string.length():
		var ch := string.substr(i, 1)
		var w: float = font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var at_angle: float = angle - w * 0.5 / radius
		var at: Vector2 = centre + Vector2(cos(at_angle), sin(at_angle)) * radius
		ci.draw_set_transform(at, at_angle - PI * 0.5, Vector2.ONE)
		ci.draw_string(font, Vector2(-w * 0.5, 2.0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
			Color(0.0, 0.0, 0.0, 0.35))
		ci.draw_string(font, Vector2(-w * 0.5, 0.0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px, colour)
		angle -= w / radius
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## ONE LABEL, CENTRED IN ITS BOX VERTICALLY, aligned in it horizontally, fitted to it in both
## directions. The workhorse of every drawn screen in the Palace since the rebuild.
static func label(ci: CanvasItem, font: Font, box: Rect2, string: String, size: int,
		colour: Color, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	if font == null or string.is_empty():
		return
	var px: int = fit_box_size(font, string, size, box.size)
	var ascent: float = font.get_ascent(px)
	var height: float = ascent + font.get_descent(px)
	var baseline: float = box.position.y + (box.size.y - height) * 0.5 + ascent
	ci.draw_string(font, Vector2(box.position.x, baseline), string, align, box.size.x, px,
		colour)


## THE SIZE A WRAPPED BLOCK OF LINES IS DRAWN AT so that all of it fits `box`: each line
## wraps at the box's width, and the whole block shrinks until its height fits too. Pure, so
## test_casino_paint.gd can ask it at every text size the settings offer.
const PARAGRAPH_GAP := 0.45


static func paragraph_size(font: Font, lines: Array[String], size: int, box: Vector2) -> int:
	var px: int = MenuStyleScript.font_px(size)
	while px > MIN_FIT_PX and paragraph_height(font, lines, px, box.x) > box.y:
		px -= 1
	return px


static func paragraph_height(font: Font, lines: Array[String], px: int, width: float) -> float:
	var total := 0.0
	for i: int in lines.size():
		total += font.get_multiline_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, width,
			px).y
		if i < lines.size() - 1:
			total += float(px) * PARAGRAPH_GAP
	return total


## A wrapped block of lines, top left at `box.position`, never wider or taller than `box`.
## Returns the pixel size it settled on.
static func paragraph(ci: CanvasItem, font: Font, box: Rect2, lines: Array[String],
		size: int, colour: Color) -> int:
	if font == null or lines.is_empty():
		return 0
	var px: int = paragraph_size(font, lines, size, box.size)
	var y: float = box.position.y + font.get_ascent(px)
	for line: String in lines:
		ci.draw_multiline_string(font, Vector2(box.position.x, y), line,
			HORIZONTAL_ALIGNMENT_LEFT, box.size.x, px, -1, colour)
		y += font.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, box.size.x,
			px).y + float(px) * PARAGRAPH_GAP
	return px


## A PRESSABLE BUTTON ON THE FELT: a glossy pill with its caption fitted inside. `lit` is the
## hover or focus state, `enabled` false greys it out. The focus ring is drawn by the caller
## with focus_ring(), the one focus treatment, so this never draws a second one.
static func button(ci: CanvasItem, rect: Rect2, caption: String, fill: Color, enabled: bool,
		lit: bool, press: float = 0.0) -> void:
	var body: Rect2 = rect
	if press > 0.0:
		body = Rect2(rect.position + Vector2(0.0, 3.0 * press), rect.size)
	var colour: Color = fill if enabled else Color(0.32, 0.30, 0.34)
	if lit and enabled:
		colour = colour.lightened(0.12)
	var radius: float = minf(body.size.y * 0.5, 22.0)
	# A drop under the pill, then the pill, then a gloss band on its top half: three rects,
	# and it reads as a thing that goes down when pressed.
	rounded(ci, Rect2(body.position + Vector2(0.0, 5.0), body.size), radius,
		Color(0.0, 0.0, 0.0, 0.35), Color(0, 0, 0, 0), 0.0)
	rounded(ci, body, radius, colour, colour.darkened(0.35) if enabled else GOLD_DIM.darkened(0.4),
		2.0)
	rounded(ci, Rect2(body.position + Vector2(6.0, 4.0),
		Vector2(body.size.x - 12.0, body.size.y * 0.42)), radius * 0.8,
		Color(1.0, 1.0, 1.0, 0.16 if enabled else 0.05), Color(0, 0, 0, 0), 0.0)
	var ink: Color = CARD_INK if colour.get_luminance() > 0.55 else Color(1.0, 0.98, 0.92)
	if not enabled:
		ink = Color(1.0, 1.0, 1.0, 0.40)
	label(ci, MenuStyleScript.title_font(), body.grow_individual(-14.0, -6.0, -14.0, -6.0),
		caption, 28, ink)


## THE KIT'S TWO BUTTONS ON THE FELT (Fable AAA round 3, lower list: Hit, Stand, Double and
## Split were green, red, orange and blue, "mobile"). The one move a screen is about is the
## gold primary; every other is the plum secondary with a gold hairline, the Back button's
## language, so a row of them reads as one family.
const KIT_SECONDARY := Color(0.40, 0.20, 0.48)


static func kit_button(ci: CanvasItem, rect: Rect2, caption: String, primary: bool,
		enabled: bool, lit: bool) -> void:
	button(ci, rect, caption, GOLD if primary else KIT_SECONDARY, enabled, lit)
	if not primary and enabled:
		var radius: float = minf(rect.size.y * 0.5, 22.0)
		rounded(ci, rect.grow(-1.0), radius, Color(0, 0, 0, 0),
			Color(GOLD, 0.95 if lit else 0.6), 2.0)


## THE ONE FOCUS TREATMENT IN THE WHOLE CASINO. Every focusable thing on every screen gets
## this and nothing else does, so a player who has learned it once has learned it everywhere.
## `t` is a phase in seconds the stage advances; the alpha breathes so a still screenshot and
## a live screen say the same thing.
static func focus_ring(ci: CanvasItem, rect: Rect2, radius: float, t: float) -> void:
	var pulse: float = 0.5 + 0.5 * sin(t * 4.0)
	var alpha: float = lerpf(FOCUS_ALPHA_LOW, FOCUS_ALPHA_HIGH, pulse)
	rounded(ci, rect.grow(-FOCUS_INSET), radius, Color(0, 0, 0, 0.0),
		Color(GOLD, alpha), FOCUS_WIDTH)

# --- the glyphs -----------------------------------------------------------------------------
# Every one is authored against the normalised box it is handed, so any glyph can be swapped
# for any other and each works at 34 px on a paytable row, at 60 px on a lobby tile and at
# 300 px as a table's own headboard. `box` is always the whole tile; the shapes inset
# themselves rather than assuming a margin was already applied.


## `f` of the way across `box` and `g` of the way down it. The one place normalised glyph
## coordinates become pixels, so a glyph cannot half apply the box.
static func _at(box: Rect2, f: float, g: float) -> Vector2:
	return box.position + Vector2(box.size.x * f, box.size.y * g)


## Ten points: five outer at `outer` of the half diagonal and five inner at `inner`, starting
## at twelve o'clock so the star stands up rather than leaning.
static func star_points(box: Rect2) -> PackedVector2Array:
	var centre: Vector2 = box.position + box.size * 0.5
	var rx: float = box.size.x * 0.5
	var ry: float = box.size.y * 0.5
	var out := PackedVector2Array()
	for i: int in 10:
		var a: float = -PI * 0.5 + TAU * float(i) / 10.0
		var f: float = 1.0 if i % 2 == 0 else 0.42
		out.append(centre + Vector2(cos(a) * rx * f, sin(a) * ry * f))
	return out


## Radius held at 0.499 of the half box rather than 0.5: a hexagon's flat top and bottom
## vertices land exactly at TAU/4, which is exactly the far edge Rect2.has_point() excludes.
## A whisker under 0.5 keeps every vertex inside without a visible change of size.
static func hexagon_points(box: Rect2) -> PackedVector2Array:
	var centre: Vector2 = box.position + box.size * 0.5
	var out := PackedVector2Array()
	for i: int in 6:
		var a: float = -PI * 0.5 + TAU * float(i) / 6.0
		out.append(centre + Vector2(cos(a) * box.size.x * 0.499, sin(a) * box.size.y * 0.499))
	return out


## The four points sit a whisker inside 0.0 and 1.0 rather than exactly on them, for the same
## reason hexagon_points backs off 0.5: Rect2.has_point() excludes the box's own far edge, and
## a diamond authored to touch it exactly fails containment by one rounding step.
static func diamond_points(box: Rect2) -> PackedVector2Array:
	return PackedVector2Array([_at(box, 0.5, 0.002), _at(box, 0.998, 0.5),
		_at(box, 0.5, 0.998), _at(box, 0.002, 0.5)])


## A heart as a polygon rather than as two circles plus a triangle: circles cannot be asserted
## inside a box by the same test the other three suits use, and a suit that is tested a
## different way is a suit whose bug is found a different day.
##
## THE SCALE FACTORS ARE 0.499 AND 0.46, NOT 0.5 AND 0.52. This parametric curve's x reaches
## exactly +-1 (touching the box's far edge, which Rect2.has_point() excludes) and its y
## reaches 1.0625, not 1.0 (the curve's lower lobes overshoot a plain +-1 bound). 0.499 and
## 0.46 are the largest round numbers that keep every one of the 24 sampled points inside.
static func heart_points(box: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in 24:
		var t: float = TAU * float(i) / 24.0
		var x: float = pow(sin(t), 3.0)
		var y: float = -(0.8125 * cos(t) - 0.3125 * cos(2.0 * t)
			- 0.125 * cos(3.0 * t) - 0.0625 * cos(4.0 * t))
		out.append(_at(box, 0.5 + x * 0.499, 0.5 + y * 0.46))
	return out


## Same curve as heart_points, upside down, plus a stem. See heart_points on why the scale is
## 0.499 and not 0.5; the vertical offset and scale here are 0.44 and 0.39 rather than 0.44 and
## 0.44 for the matching reason: the curve's upper lobes reach 1.0625, and 0.44 + 1.0625 * 0.44
## clears the box's top edge going the other way.
static func spade_points(box: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in 24:
		var t: float = TAU * float(i) / 24.0
		var x: float = pow(sin(t), 3.0)
		var y: float = 0.8125 * cos(t) - 0.3125 * cos(2.0 * t) \
			- 0.125 * cos(3.0 * t) - 0.0625 * cos(4.0 * t)
		out.append(_at(box, 0.5 + x * 0.499, 0.44 + y * 0.39))
	out.append(_at(box, 0.42, 0.86))
	out.append(_at(box, 0.58, 0.86))
	return out


static func club_points(box: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for lobe: Array in [[0.5, 0.26, 0.24], [0.28, 0.54, 0.24], [0.72, 0.54, 0.24]]:
		for i: int in 10:
			var a: float = TAU * float(i) / 10.0
			out.append(_at(box, float(lobe[0]) + cos(a) * float(lobe[2]) * 0.5,
				float(lobe[1]) + sin(a) * float(lobe[2]) * 0.5))
	out.append(_at(box, 0.44, 0.94))
	out.append(_at(box, 0.56, 0.94))
	return out


## WHERE THE PIPS GO ON A CARD FACE, in the traditional arrangement. Rank 0 (an Ace) gets one
## centred pip; ranks 1 to 9 (Two through Ten) get their own layout; ranks 10 to 12 get none,
## because a court card is an illustrated royal (game/ui/court_art.gd) that draw_card() paints.
static func card_pip_points(rect: Rect2, rank: int) -> PackedVector2Array:
	# The field sits clear of both corner indices (Fable AAA round 1: a Four's top pip sat on
	# its index): columns a third in from each side, rows from just under the index down.
	var cols: Array[float] = [0.34, 0.50, 0.66]
	# Rows 5 to 8 are the Ten's own: its side columns are four even rows and its two centre
	# pips sit between the outer pairs, as a printed Ten's do, rather than bunching three wide.
	var rows: Array[float] = [0.23, 0.365, 0.50, 0.635, 0.77, 0.32, 0.68, 0.41, 0.59]
	var layout: Array = []
	match rank:
		0: layout = [[1, 2]]
		1: layout = [[1, 0], [1, 4]]
		2: layout = [[1, 0], [1, 2], [1, 4]]
		3: layout = [[0, 0], [2, 0], [0, 4], [2, 4]]
		4: layout = [[0, 0], [2, 0], [1, 2], [0, 4], [2, 4]]
		5: layout = [[0, 0], [2, 0], [0, 2], [2, 2], [0, 4], [2, 4]]
		6: layout = [[0, 0], [2, 0], [0, 2], [2, 2], [1, 1], [0, 4], [2, 4]]
		7: layout = [[0, 0], [2, 0], [0, 2], [2, 2], [1, 1], [1, 3], [0, 4], [2, 4]]
		8: layout = [[0, 0], [2, 0], [0, 1], [2, 1], [0, 3], [2, 3], [1, 2],
			[0, 4], [2, 4]]
		9: layout = [[0, 0], [2, 0], [0, 7], [2, 7], [1, 5], [0, 8], [2, 8], [1, 6],
			[0, 4], [2, 4]]
	var out := PackedVector2Array()
	for cell: Array in layout:
		out.append(_at(rect, cols[int(cell[0])], rows[int(cell[1])]))
	return out


## The icon set's picture per Slots.Symbol and per suit (hearts, diamonds, spades, clubs).
const SYMBOL_ICONS: Array[String] = ["reel_apple", "reel_horseshoe", "reel_cloud", "reel_gem",
	"reel_star", "reel_rainbow"]
const SUIT_ICONS: Array[String] = ["suit_hearts", "suit_diamonds", "suit_spades", "suit_clubs"]


## One per Slots.Symbol, in enum order: APPLE, HORSESHOE, CLOUD, GEM, STAR, RAINBOW.
static func draw_symbol(ci: CanvasItem, box: Rect2, symbol: int) -> void:
	# The icon set's reel pictures (P8 S8; playtest 2026-11-08 item 60: "flat clip-art").
	if IconSet.draw(ci, SYMBOL_ICONS[clampi(symbol, 0, SYMBOL_ICONS.size() - 1)], box):
		return
	match symbol:
		SlotsScript.Symbol.APPLE:
			ci.draw_circle(_at(box, 0.5, 0.60), box.size.y * 0.32, Color(0.85, 0.20, 0.22))
			ci.draw_colored_polygon(PackedVector2Array([_at(box, 0.52, 0.24),
				_at(box, 0.82, 0.16), _at(box, 0.58, 0.34)]), Color(0.32, 0.62, 0.28))
			ci.draw_line(_at(box, 0.50, 0.30), _at(box, 0.50, 0.12),
				Color(0.38, 0.26, 0.16), 3.0, true)
		SlotsScript.Symbol.HORSESHOE:
			# A lucky horseshoe, open side down: a thick arc over the top, the two heels as
			# blocks, and the nail holes along the arc so it cannot read as a smile.
			var centre: Vector2 = _at(box, 0.5, 0.56)
			var r: float = box.size.y * 0.30
			var w: float = box.size.y * 0.15
			ci.draw_arc(centre, r, PI * 0.82, PI * 2.18, 28, GOLD_DIM.darkened(0.2), w + 4.0, true)
			ci.draw_arc(centre, r, PI * 0.82, PI * 2.18, 28, GOLD, w, true)
			for end: float in [PI * 0.82, PI * 2.18]:
				var heel: Vector2 = centre + Vector2(cos(end), sin(end)) * r
				ci.draw_rect(Rect2(heel - Vector2(w * 0.6, 0.0), Vector2(w * 1.2, w * 0.8)),
					GOLD_DIM)
			for k: int in 6:
				var a: float = lerpf(PI * 0.98, PI * 2.02, float(k) / 5.0)
				ci.draw_circle(centre + Vector2(cos(a), sin(a)) * r, box.size.y * 0.025,
					PLUM_DARK)
		SlotsScript.Symbol.CLOUD:
			for puff: Vector3 in [Vector3(0.32, 0.56, 0.17), Vector3(0.52, 0.44, 0.22),
					Vector3(0.70, 0.56, 0.16)]:
				ci.draw_circle(_at(box, puff.x, puff.y), box.size.y * puff.z,
					Color(0.96, 0.95, 1.0))
		SlotsScript.Symbol.GEM:
			ci.draw_colored_polygon(hexagon_points(box), Color(0.42, 0.76, 0.86))
			ci.draw_colored_polygon(PackedVector2Array([_at(box, 0.5, 0.0),
				_at(box, 0.5, 0.5), _at(box, 0.06, 0.25)]), Color(0.66, 0.90, 0.96))
			ci.draw_colored_polygon(PackedVector2Array([_at(box, 0.5, 0.0),
				_at(box, 0.5, 0.5), _at(box, 0.94, 0.25)]), Color(0.30, 0.62, 0.76))
		SlotsScript.Symbol.STAR:
			ci.draw_colored_polygon(star_points(box), GOLD)
		SlotsScript.Symbol.RAINBOW:
			# Six bands inside the box: the outer radius is half the box's narrower side, so a
			# rainbow never spills into the next tile on a paytable row.
			var arc_centre: Vector2 = _at(box, 0.5, 0.80)
			var outer: float = minf(box.size.x * 0.48, box.size.y * 0.66)
			var band_w: float = outer * 0.11
			for band: int in BAND_COLORS.size():
				var r: float = outer - band_w * 0.5 - band_w * float(band)
				ci.draw_arc(arc_centre, r, PI, TAU, 24, BAND_COLORS[band], band_w + 0.5, true)


## THE CLUB IS FOUR POLYGONS, NOT ONE. club_points() is three disjoint circular lobes plus a
## stem, concatenated into a single array for the containment test; fed to draw_colored_polygon
## as one shape it is not a simple polygon (three separate loops in one boundary) and Godot's
## triangulator refuses it outright. Slicing the same points into their four independent loops
## draws the identical club without asking the triangulator to close a shape that never was one.
static func draw_suit(ci: CanvasItem, box: Rect2, suit: int) -> void:
	# The icon set's suits (P8 S8; item 59: the clubs drew as broken dots).
	if IconSet.draw(ci, SUIT_ICONS[clampi(suit, 0, 3)], box):
		return
	var colour: Color = SUIT_COLORS[clampi(suit, 0, SUIT_COLORS.size() - 1)]
	match clampi(suit, 0, 3):
		0: ci.draw_colored_polygon(heart_points(box), colour)
		1: ci.draw_colored_polygon(diamond_points(box), colour)
		2: ci.draw_colored_polygon(spade_points(box), colour)
		3:
			var pts: PackedVector2Array = club_points(box)
			ci.draw_colored_polygon(pts.slice(0, 10), colour)
			ci.draw_colored_polygon(pts.slice(10, 20), colour)
			ci.draw_colored_polygon(pts.slice(20, 30), colour)
			ci.draw_colored_polygon(PackedVector2Array([_at(box, 0.46, 0.60),
				_at(box, 0.54, 0.60), pts[31], pts[30]]), colour)


## ONE PLAYING CARD. `card` is Blackjack's own 0 to 51 index; the rank is card % RANKS and the
## suit is card / RANKS. See game/ui/blackjack_menu.gd for why deriving a suit here cannot
## touch a payout. An out of range card draws a back, which is what a stage handed a bad push
## should show rather than an error.
const CARD_RANK_LETTERS: Array[String] = ["A", "2", "3", "4", "5", "6", "7", "8", "9",
	"10", "J", "Q", "K"]


## `xform` places the card's own frame on the canvas, so a dealt card can lie turned on the
## felt (Fable AAA round 5: "cards dealt in an arc"); `rect` is then in that frame.
static func draw_card(ci: CanvasItem, rect: Rect2, font: Font, card: int,
		face_up: bool, xform: Transform2D = Transform2D.IDENTITY) -> void:
	ci.draw_set_transform_matrix(xform)
	if not face_up or card < 0 or card >= 52:
		rounded(ci, Rect2(rect.position + Vector2(1.5, 3.5), rect.size), 9.0,
			Color(0.0, 0.0, 0.0, 0.26), Color(0.0, 0.0, 0.0, 0.0), 0.0)
		rounded(ci, rect, 8.0, PLUM, GOLD, 2.0)
		# THE HATCH STAYS ON THE CARD (2026-11-05 render: it ran off both sides onto the felt).
		# Each 45 degree line is cut to the inset back's own left and right edges.
		var back: Rect2 = rect.grow(-5.0)
		var h: float = back.size.y
		var step: float = rect.size.x * 0.22
		var x: float = back.position.x - h
		while x < back.end.x:
			var t0: float = clampf((back.position.x - x) / h, 0.0, 1.0)
			var t1: float = clampf((back.end.x - x) / h, 0.0, 1.0)
			if t1 > t0:
				ci.draw_line(Vector2(x + h * t0, back.end.y - h * t0),
					Vector2(x + h * t1, back.end.y - h * t1), Color(GOLD_DIM, 0.55), 1.5, true)
			x += step
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	var rank: int = card % 13
	var suit: int = card / 13
	var colour: Color = SUIT_COLORS[suit]
	# THE CARD LIFTS OFF THE FELT (Fable AAA round 1): a soft shadow under it, then the face,
	# then a hairline gold rule inside the edge, as a printed card's border is.
	rounded(ci, Rect2(rect.position + Vector2(1.5, 3.5), rect.size), 9.0, Color(0.0, 0.0, 0.0, 0.26),
		Color(0.0, 0.0, 0.0, 0.0), 0.0)
	rounded(ci, rect, 8.0, CARD_FACE, CARD_INK, 1.0)
	rounded(ci, rect.grow(-3.5), 6.0, Color(0.0, 0.0, 0.0, 0.0), Color(GOLD_DIM, 0.45), 1.0)
	if CourtArtScript.is_court(rank):
		# AN ILLUSTRATED ROYAL, not a letter in a box (game/ui/court_art.gd): the panel sits
		# between the two corner indices, sized to the art's own shape so nothing stretches,
		# and rasterised at the pixels it covers on screen so it is crisp at any window size.
		var w: float = rect.size.x * 0.53
		var h: float = w / CourtArtScript.ASPECT
		var panel := Rect2(rect.get_center() - Vector2(w, h) * 0.5, Vector2(w, h))
		var px: int = int(ceil(w * _screen_scale(ci) / 16.0)) * 16
		ci.draw_texture_rect(CourtArtScript.texture(rank, suit, px), panel, false)
	elif rank == 0:
		# THE ACE IS THE DECK'S SHOWPIECE: one big pip inside a gold medallion of two rings and
		# twelve beads, so it reads as crafted rather than as a lonely icon.
		var c: Vector2 = rect.get_center()
		var r: float = rect.size.x * 0.30
		ci.draw_circle(c, r, Color(GOLD, 0.16))
		ci.draw_arc(c, r, 0.0, TAU, 48, GOLD_DIM, 2.0, true)
		ci.draw_arc(c, r - 4.0, 0.0, TAU, 48, Color(GOLD_DIM, 0.6), 1.0, true)
		for i: int in 12:
			var a: float = TAU * float(i) / 12.0
			ci.draw_circle(c + Vector2(cos(a), sin(a)) * (r + 4.5), 1.6, GOLD_DIM)
		var ace: float = rect.size.x * 0.40
		draw_suit(ci, Rect2(c - Vector2(ace, ace) * 0.5, Vector2(ace, ace)), suit)
	else:
		var pip_size: float = rect.size.x * 0.21
		for p: Vector2 in card_pip_points(rect, rank):
			draw_suit(ci, Rect2(p - Vector2(pip_size, pip_size) * 0.5,
				Vector2(pip_size, pip_size)), suit)
	# THE INDEX SITS IN FROM THE EDGE (item 59: "corner numbers touch the edge"): a tenth of
	# the card's width in, as a printed card's is, with its suit under it. The far corner is the
	# same index turned half a turn, the way a real card reads from either end.
	var letter: String = CARD_RANK_LETTERS[rank]
	var inset: float = maxf(8.0, rect.size.x * 0.1)
	for flip: bool in [false, true]:
		if flip:
			ci.draw_set_transform_matrix(xform * Transform2D(PI, rect.end))
		else:
			ci.draw_set_transform_matrix(xform * Transform2D(0.0, rect.position))
		text(ci, font, Vector2(inset - 1.0, inset + 16.0), letter, 19, colour,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0)
		draw_suit(ci, Rect2(Vector2(inset - 1.0, inset + 19.0), Vector2(13.0, 13.0)), suit)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## A FACE ON A DISC (Fable AAA round 5: the tables want "a dealer pony portrait/bust", the
## counter_face.gd pattern drawn rather than built): her baked portrait clipped to a disc of
## `backdrop`, framed a little closer than the bake as CounterFace frames it, in a gold ring
## with a soft drop under it.
static func portrait_disc(ci: CanvasItem, centre: Vector2, radius: float, tex: Texture2D,
		backdrop: Color) -> void:
	ci.draw_circle(centre + Vector2(0.0, 5.0), radius + 5.0, Color(0.0, 0.0, 0.0, 0.32))
	ci.draw_circle(centre, radius + 5.0, GOLD_DIM)
	ci.draw_circle(centre, radius, backdrop)
	if tex != null:
		var points := PackedVector2Array()
		var uvs := PackedVector2Array()
		for i: int in 56:
			var a: float = TAU * float(i) / 56.0
			var p: Vector2 = centre + Vector2(cos(a), sin(a)) * radius
			points.append(p)
			var local: Vector2 = (p - (centre - Vector2(radius, radius))) / (radius * 2.0)
			uvs.append(Vector2((local.x + 0.14) / 1.2, (local.y + 0.04) / 1.2))
		ci.draw_polygon(points, PackedColorArray([Color.WHITE]), uvs, tex)
	ci.draw_arc(centre, radius + 2.0, 0.0, TAU, 64, GOLD, 4.0, true)
	ci.draw_arc(centre, radius + 5.0, PI * 1.1, PI * 1.6, 24, Color(1.0, 1.0, 0.9, 0.5), 2.0, true)


## A BOW TIE, the house's uniform, `width` across: two plum wings and a gold knot.
static func bow_tie(ci: CanvasItem, centre: Vector2, width: float, colour: Color) -> void:
	var w: float = width * 0.5
	var h: float = width * 0.32
	for side: float in [-1.0, 1.0]:
		var wing := PackedVector2Array([centre, centre + Vector2(side * w, -h),
			centre + Vector2(side * w * 1.06, 0.0), centre + Vector2(side * w, h)])
		ci.draw_colored_polygon(wing, colour)
		ci.draw_polyline(PackedVector2Array([wing[0], wing[1], wing[2], wing[3], wing[0]]),
			GOLD_DIM, 1.5, true)
	ci.draw_circle(centre, h * 0.55, GOLD)


## A LIT BULB, the show's own light: a warm halo when lit, the glass, a white glint. `lit` in
## 0..1 dims it toward an unlit amber.
static func bulb(ci: CanvasItem, at: Vector2, radius: float, lit: float) -> void:
	if lit > 0.05:
		ci.draw_circle(at, radius * 2.4, Color(1.0, 0.85, 0.45, 0.16 * lit))
		ci.draw_circle(at, radius * 1.6, Color(1.0, 0.9, 0.6, 0.28 * lit))
	ci.draw_circle(at, radius + 1.5, Color(0.25, 0.12, 0.08, 0.8))
	ci.draw_circle(at, radius, Color(0.55, 0.38, 0.22).lerp(Color(1.0, 0.97, 0.78), lit))
	ci.draw_circle(at + Vector2(-radius * 0.3, -radius * 0.35), radius * 0.32,
		Color(1.0, 1.0, 1.0, 0.35 + 0.5 * lit))


## How many screen pixels one unit of `ci`'s canvas covers, so a rasterised picture can be
## made at the size it is actually seen rather than at its base size.
static func _screen_scale(ci: CanvasItem) -> float:
	if not ci.is_inside_tree():
		return 1.0
	var xf: Transform2D = ci.get_viewport().get_final_transform() * ci.get_global_transform_with_canvas()
	return maxf(1.0, xf.get_scale().x)


static var _marks := {}


## A cutie mark symbol in its own colours (systems/mark_art.gd), as a picture.
static func _mark_picture(shape: StringName) -> Texture2D:
	if not _marks.has(shape):
		var img := Image.create(96, 96, false, Image.FORMAT_RGBA8)
		var ink: Array = MarkComposer.palette(String(shape))
		MarkArt.lay(img, String(shape), Vector2(0.5, 0.5), 1.0, 0.0, ink[0], ink[1])
		_marks[shape] = ImageTexture.create_from_image(img)
	return _marks[shape]


## ONE PER CasinoMenu.Row: CAGE, SLOTS, WHEEL, BLACKJACK, RACING, RULES. Works at 60 px on a
## lobby tile and at 300 px as a table's own headboard, so the picker and the room agree with
## each other by construction rather than by somebody remembering to update both.
static func draw_room(ci: CanvasItem, box: Rect2, row: int) -> void:
	match row:
		0:
			ci.draw_arc(_at(box, 0.5, 0.72), box.size.y * 0.36, PI, TAU, 24, GOLD_DIM,
				6.0, true)
			chip_stack(ci, _at(box, 0.5, 0.80), 4, CHIP_COLORS[1], box.size.y * 0.06)
		1:
			rounded(ci, Rect2(_at(box, 0.14, 0.10),
				box.size * Vector2(0.72, 0.80)), 8.0, PLUM, GOLD, 2.0)
			for i: int in 3:
				var window := Rect2(_at(box, 0.20 + 0.20 * float(i), 0.30),
					box.size * Vector2(0.16, 0.28))
				rounded(ci, window, 4.0, Color(0.06, 0.05, 0.09), GOLD_DIM, 1.0)
				draw_symbol(ci, window.grow(-2.0), i + 1)
		2:
			# The big wheel in miniature: fifteen slices in the tier colours, a third of the
			# real wheel's forty five, in the same proportions near enough.
			var slices: Array[int] = [4, 0, 1, 0, 2, 0, 3, 0, 1, 0, 2, 0, 1, 0, 3]
			ci.draw_circle(_at(box, 0.5, 0.5), box.size.y * 0.47, GOLD_DIM)
			for i: int in slices.size():
				var from_angle: float = TAU * float(i) / float(slices.size()) - PI * 0.5
				var to_angle: float = TAU * float(i + 1) / float(slices.size()) - PI * 0.5
				ci.draw_colored_polygon(sector_points(_at(box, 0.5, 0.5),
					box.size.y * 0.14, box.size.y * 0.44, from_angle, to_angle),
					TIER_COLOURS[slices[i]])
			ci.draw_circle(_at(box, 0.5, 0.5), box.size.y * 0.14, GOLD)
			ci.draw_colored_polygon(PackedVector2Array([_at(box, 0.44, 0.0),
				_at(box, 0.56, 0.0), _at(box, 0.5, 0.14)]), GOLD)
		3:
			for i: int in 3:
				var card := Rect2(_at(box, 0.22 + 0.16 * float(i), 0.22),
					box.size * Vector2(0.26, 0.56))
				rounded(ci, card, 6.0, CARD_FACE, CARD_INK, 1.0)
				draw_suit(ci, card.grow(-card.size.x * 0.28), i)
		4:
			# RACING: three runners by their cutie marks, stretched out down a dirt track to the
			# checkered line (it was a red box on two legs).
			var track := Rect2(_at(box, 0.08, 0.08), box.size * Vector2(0.84, 0.84))
			rounded(ci, track, 8.0, Color(0.62, 0.38, 0.24), GOLD, 2.0)
			for i: int in 2:
				var y := track.position.y + track.size.y * float(i + 1) / 3.0
				ci.draw_line(Vector2(track.position.x + 3.0, y), Vector2(track.end.x - 3.0, y),
					Color(1.0, 0.96, 0.88, 0.75), 2.0, true)
			var sq := (track.size.y - 6.0) / 9.0
			for r: int in 9:
				for c: int in 2:
					ci.draw_rect(Rect2(track.end.x - 12.0 - sq * float(c + 1), track.position.y + 3.0 + sq * float(r),
						sq, sq), Color(0.98, 0.97, 0.94) if (r + c) % 2 == 0 else Color(0.14, 0.12, 0.18))
			var radius := track.size.y * 0.17
			for i: int in 3:
				var at := Vector2(track.position.x + track.size.x * [0.40, 0.62, 0.24][i],
					track.position.y + track.size.y * (float(i) + 0.5) / 3.0)
				for d: int in 3:
					ci.draw_line(at + Vector2(-radius - 5.0, (float(d) - 1.0) * radius * 0.6),
						at + Vector2(-radius * (1.9 + 0.5 * float(d % 2)), (float(d) - 1.0) * radius * 0.6),
						Color(1.0, 0.96, 0.88, 0.6), 2.0, true)
				ci.draw_circle(at, radius + 2.5, race_silks(i))
				ci.draw_circle(at, radius, Color(1.0, 0.97, 0.90))
				var big := radius * 1.7
				ci.draw_texture_rect(_mark_picture([&"apple", &"bolt", &"balloons"][i]),
					Rect2(at - Vector2(big, big) * 0.5, Vector2(big, big)), false)
		5:
			rounded(ci, Rect2(_at(box, 0.16, 0.14), box.size * Vector2(0.68, 0.72)),
				6.0, FELT_DARK, GOLD, 2.0)
			for i: int in 4:
				ci.draw_line(_at(box, 0.24, 0.30 + 0.14 * float(i)),
					_at(box, 0.76, 0.30 + 0.14 * float(i)), Color(GOLD_DIM, 0.8), 2.0, true)
		6:
			# RAINBOOM: a night sky, a rainbow trail climbing it, and the boom at its tip.
			var sky := Rect2(_at(box, 0.12, 0.06), box.size * Vector2(0.76, 0.88))
			rounded(ci, sky, 8.0, Color(0.10, 0.09, 0.26), GOLD, 2.0)
			for s: int in 7:
				ci.draw_circle(_at(sky, fposmod(0.13 + 0.37 * float(s), 0.9) + 0.05,
					fposmod(0.21 + 0.53 * float(s), 0.6) + 0.06), 1.6, Color(1, 1, 1, 0.7))
			for k: int in RAINBOW_BANDS.size():
				var pts := PackedVector2Array()
				for i: int in 13:
					var f: float = float(i) / 12.0
					pts.append(_at(sky, 0.08 + 0.66 * f, 0.88 - 0.62 * f * f) \
						+ Vector2(0.0, -10.0 + 3.4 * float(k)))
				ci.draw_polyline(pts, RAINBOW_BANDS[k], 3.6, true)
			var tip: Vector2 = _at(sky, 0.76, 0.24)
			for r: int in 3:
				ci.draw_arc(tip, sky.size.y * (0.12 + 0.07 * float(r)), 0.0, TAU, 28,
					Color(RAINBOW_BANDS[r * 2], 0.85 - 0.22 * float(r)), 3.0, true)
			ci.draw_colored_polygon(star_points(Rect2(tip - Vector2(11, 11), Vector2(22, 22))),
				Color(1.0, 0.98, 0.86))
		7:
			# CLOUD DROP: a dusk board, rows of little cloud pegs, a gold bit falling through
			# them and the buckets along the foot, hot at the edges.
			var board := Rect2(_at(box, 0.12, 0.04), box.size * Vector2(0.76, 0.92))
			rounded(ci, board, 8.0, Color(0.24, 0.13, 0.40), GOLD, 2.0)
			var pitch: float = board.size.x / 8.0
			for r: int in 4:
				for j: int in r + 3:
					var p := Vector2(board.position.x + board.size.x * 0.5
						+ (float(j) - float(r + 2) * 0.5) * pitch,
						board.position.y + board.size.y * (0.16 + 0.15 * float(r)))
					var pr: float = pitch * 0.2
					ci.draw_circle(p + Vector2(-pr * 0.6, 0.0), pr * 0.7, Color(1, 0.98, 1))
					ci.draw_circle(p + Vector2(pr * 0.6, 0.0), pr * 0.7, Color(1, 0.98, 1))
					ci.draw_circle(p + Vector2(0.0, -pr * 0.2), pr * 0.85, Color(1, 0.98, 1))
			var heat: Array[Color] = [Color(0.96, 0.22, 0.42), Color(0.98, 0.62, 0.22),
				Color(0.55, 0.78, 0.30), Color(0.30, 0.50, 0.86), Color(0.36, 0.30, 0.62),
				Color(0.30, 0.50, 0.86), Color(0.55, 0.78, 0.30), Color(0.98, 0.62, 0.22),
				Color(0.96, 0.22, 0.42)]
			var bw: float = (board.size.x - 8.0) / float(heat.size())
			for k: int in heat.size():
				rounded(ci, Rect2(Vector2(board.position.x + 4.0 + bw * float(k) + 1.0,
					board.end.y - board.size.y * 0.17), Vector2(bw - 2.0, board.size.y * 0.13)),
					3.0, heat[k], heat[k].darkened(0.3), 1.0)
			var coin: Vector2 = Vector2(board.position.x + board.size.x * 0.5 + pitch * 0.5,
				board.position.y + board.size.y * 0.38)
			for k: int in 3:
				ci.draw_circle(coin + Vector2(-pitch * 0.12 * float(k + 1), -pitch * 0.3 * float(k + 1)),
					pitch * (0.24 - 0.05 * float(k)), Color(1.0, 0.88, 0.46, 0.3 - 0.08 * float(k)))
			draw_bit(ci, Rect2(coin - Vector2(pitch * 0.32, pitch * 0.32), Vector2(pitch, pitch) * 0.64))
		8:
			# GEM DIG: a patch of raked beds, two of them open on gems and a parasprite over one.
			var garden := Rect2(_at(box, 0.10, 0.04), box.size * Vector2(0.80, 0.92))
			rounded(ci, garden, 10.0, Color(0.24, 0.46, 0.36), GOLD, 2.0)
			var bed := Vector2((garden.size.x - 16.0) / 4.0, (garden.size.y - 12.0) / 2.0)
			for i: int in 8:
				var r := Rect2(garden.position + Vector2(8.0, 6.0) + bed * Vector2(float(i % 4), float(i / 4)), bed).grow(-3.0)
				var open: bool = i in [1, 4, 6]
				rounded(ci, r, 9.0, Color(0.20, 0.11, 0.17) if open else Color(0.45, 0.28, 0.27), Color(0.28, 0.16, 0.18), 2.0)
				if not open:
					for f: int in 2:
						var y: float = r.position.y + r.size.y * (0.38 + 0.28 * float(f))
						ci.draw_line(Vector2(r.position.x + 7.0, y), Vector2(r.end.x - 7.0, y), Color(0.62, 0.42, 0.38), 3.0, true)
			for g: Array in [[1, 4], [4, 0]]:
				var at := garden.position + Vector2(8.0, 6.0) + bed * (Vector2(float(int(g[0]) % 4), float(int(g[0]) / 4)) + Vector2(0.5, 0.5))
				ci.draw_circle(at, bed.y * 0.42, Color(RAINBOW_BANDS[int(g[1])], 0.25))
				gem(ci, at, bed.y * 0.34, RAINBOW_BANDS[int(g[1])])
			parasprite(ci, garden.position + Vector2(8.0, 6.0) + bed * Vector2(2.5, 1.42), bed.y * 0.34, Color(0.98, 0.66, 0.36))


## A cut gem: a crown, a girdle and a point, each facet its own light.
static func gem(ci: CanvasItem, c: Vector2, s: float, colour: Color) -> void:
	if s < 1.0:
		return
	var a := colour.a
	var top: Array[Vector2] = [Vector2(-0.52, -0.72), Vector2(0.0, -0.80), Vector2(0.52, -0.72)]
	var mid: Array[Vector2] = [Vector2(-0.98, -0.16), Vector2(-0.38, -0.10), Vector2(0.38, -0.10), Vector2(0.98, -0.16)]
	var tip := Vector2(0.0, 0.98)
	var facets: Array = [
		[[top[0], mid[0], mid[1]], 0.22], [[top[0], mid[1], top[1]], 0.42], [[top[1], mid[1], mid[2]], 0.62],
		[[top[1], mid[2], top[2]], 0.30], [[top[2], mid[2], mid[3]], 0.10],
		[[mid[0], tip, mid[1]], 0.02], [[mid[1], tip, mid[2]], 0.16], [[mid[2], tip, mid[3]], -0.20]]
	var rim := PackedVector2Array()
	for p: Vector2 in [top[0], top[1], top[2], mid[3], tip, mid[0], top[0]]:
		rim.append(c + p * s)
	for f: Array in facets:
		var pts := PackedVector2Array()
		for p: Vector2 in f[0]:
			pts.append(c + p * s)
		var tone: float = f[1]
		var shade := colour.lightened(tone) if tone >= 0.0 else colour.darkened(-tone)
		ci.draw_colored_polygon(pts, Color(shade, a))
	ci.draw_polyline(rim, Color(colour.darkened(0.55), a), maxf(2.0, s * 0.09), true)


## A parasprite's face, small: the ball, the wings, the big eyes (the Gem Dig tile).
static func parasprite(ci: CanvasItem, c: Vector2, s: float, coat: Color, flap := 1.0) -> void:
	# As the show draws them (shaders/parasprite_look.gdshaderinc has the same face): a smooth ball, two great green eyes with
	# no pupils and a few glints, cheeks up over them, a small smile, thin black legs, four veined wings.
	for side: float in [-1.0, 1.0]:
		for w: int in 2:
			var root := c + Vector2(side * s * 0.62, -s * 0.52)
			var tip := root + Vector2(side * s * (1.15 - 0.25 * w), s * (-0.62 + 0.72 * w) * flap)
			var along := (tip - root).normalized()
			var wide := along.orthogonal() * s * 0.27
			var pts := PackedVector2Array([root, root.lerp(tip, 0.55) + wide, tip + wide * 0.45, tip + along * s * 0.12, tip - wide * 0.45, root.lerp(tip, 0.55) - wide])
			ci.draw_colored_polygon(pts, Color(0.88, 0.98, 1.0, 0.72))
			ci.draw_line(root, tip, Color(0.42, 0.74, 0.80, 0.9), maxf(s * 0.05, 1.0), true)
	for x: float in [-0.42, -0.16, 0.16, 0.42]:
		ci.draw_line(c + Vector2(x * s, s * 0.8), c + Vector2(x * s * 1.15, s * 1.28), Color(0.07, 0.06, 0.08), maxf(s * 0.07, 1.0), true)
	ci.draw_circle(c, s, coat.darkened(0.22), true, -1.0, true)
	ci.draw_circle(c + Vector2(0.0, s * 0.09), s * 0.9, coat, true, -1.0, true)
	for side: float in [-1.0, 1.0]:
		var e := c + Vector2(side * s * 0.43, -s * 0.22)
		ellipse(ci, e, s * 0.41, s * 0.46, Color(0.10, 0.76, 0.22), Color(0, 0, 0, 0))
		ellipse(ci, e + Vector2(0.0, s * 0.13), s * 0.28, s * 0.27, Color(0.24, 0.90, 0.44), Color(0, 0, 0, 0))
		for g: Vector3 in [Vector3(0.15, -0.12, 0.13), Vector3(-0.06, -0.24, 0.07), Vector3(-0.15, -0.09, 0.06)]:
			ci.draw_circle(e + Vector2(g.x, g.y) * s, g.z * s, Color(0.82, 1.0, 0.90), true, -1.0, true)
		# The cheek, up over the bottom of it.
		ellipse(ci, c + Vector2(side * s * 0.40, s * 0.46), s * 0.42, s * 0.30, coat, Color(0, 0, 0, 0))
	ci.draw_arc(c + Vector2(0.0, s * 0.34), s * 0.16, 0.3, PI - 0.3, 10, coat.darkened(0.75), maxf(s * 0.06, 1.0), true)


## The wallet icons: a bit is a gold coin with a notch cut out of its rim, a chip is a chip.
static func draw_bit(ci: CanvasItem, box: Rect2) -> void:
	var centre: Vector2 = box.position + box.size * 0.5
	var r: float = minf(box.size.x, box.size.y) * 0.5
	ci.draw_circle(centre, r, GOLD)
	ci.draw_circle(centre, r * 0.72, GOLD_DIM)
	ci.draw_line(centre + Vector2(r * 0.30, -r * 0.30), centre + Vector2(r, -r),
		Color(0, 0, 0, 0.0), 1.0, true)


static func draw_chip_icon(ci: CanvasItem, box: Rect2) -> void:
	var centre: Vector2 = box.position + box.size * 0.5
	chip(ci, centre, minf(box.size.x, box.size.y) * 0.5, CHIP_COLORS[1], true)
