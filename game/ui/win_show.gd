extends Control
## A WIN WORTH A MOMENT (owner 2026-12-26, Q32: "Jackpot in casino looks bad and we need to add more throughout"). What
## the slots had was one word of flat yellow type over the reels with no board behind it, sixteen coins that fell off
## and went nowhere, and the bits already in her purse before any of it. Now one show, in four sizes, at every table:
##
##   COINS   coins from the table's own banner to her purse, which counts up as they land
##   SMALL   the same, from a lit plaque over the table
##   BIG     a marquee board, rays, a fountain of coins
##   POT     the lights go up with nothing on the board, JACKPOT letter by letter, a rainbow behind it, and the whole pot
##           counted into her purse
##
## The look is the Palace's, and the resort's in "Viva Las Pegasus": plum and gold, and round cream bulbs along every
## edge. The reels, the cards and the wheel have come to rest first; the next bet cuts it short.
##
## WHAT IT COSTS. Everything on it is drawn once when it starts, or was drawn at load (warm()); a frame only moves nodes
## there already are, and the coins of the fountain are the engine's. One for the whole Palace, lent to the table that is
## open.

const PaintScript := preload("res://ui/casino_paint.gd")
const MenuStyleScript := preload("res://ui/menu_style.gd")

enum Kind { COINS, SMALL, BIG, POT }

## Per kind: the board, the letters' size, the figure's, bulbs (in threes), the fountain's coins.
const BOARD: Array[Vector2] = [Vector2.ZERO, Vector2(500, 150), Vector2(800, 320), Vector2(1000, 400)]
const WORD_PX: Array[int] = [0, 42, 104, 156]
const FIGURE_PX: Array[int] = [0, 50, 92, 118]
const BULBS: Array[int] = [0, 24, 42, 54]
const FOUNTAIN: Array[int] = [0, 0, 34, 80]
const VEIL: Array[float] = [0.0, 0.0, 0.45, 0.78]
## Per kind, in seconds: when the word starts, how far apart its letters come, when the count starts, how long it runs,
## and when it is all over.
const WORD_AT: Array[float] = [0.0, 0.05, 0.12, 0.55]
const LETTER_GAP: Array[float] = [0.0, 0.0, 0.045, 0.12]
const COUNT_AT: Array[float] = [0.1, 0.2, 0.75, 1.75]
const COUNT_FOR: Array[float] = [0.7, 0.7, 1.1, 2.2]
const END_AT: Array[float] = [1.4, 1.9, 3.2, 6.0]
const FADE := 0.3
## Under the pot's figure, one or the other.
const LINES: Array[String] = ["The house is thrilled for you.", "Viva Las Pegasus."]
## Everything the tables say on it, for warm().
const WORDS: Array[Array] = [[Kind.POT, "JACKPOT"], [Kind.BIG, "BIG WIN"], [Kind.BIG, "THREE GEMS"], [Kind.BIG, "THREE STARS"],
	[Kind.BIG, "TOP OF THE WHEEL"], [Kind.BIG, "OFF THE EDGE"], [Kind.BIG, "SKY HIGH"], [Kind.BIG, "GEM RUSH"],
	[Kind.BIG, "LONG SHOT"], [Kind.BIG, "SEVENTEEN!"], [Kind.SMALL, "NATURAL"], [Kind.SMALL, "SILVER LINING"], [Kind.SMALL, "WELL TIMED"]]
const FLYERS := 14
const LETTERS := 20

static var _one: Control = null

var _kind := Kind.SMALL
var _t := 0.0
var _won := 0
var _counted := 0
var _live := false
var _fading := -1.0
var _purse := Vector2.ZERO
var _from := Vector2.ZERO
var _mid := Vector2.ZERO
var _burst := false
var _heard := 0

var _veil: TextureRect
var _rig: Node2D
var _rays: MeshInstance2D
var _arch: Node2D
var _fountain: CPUParticles2D
var _board: Node2D
var _dark: Node2D
var _lit: Array[Node2D] = []
var _letters: Array[Node2D] = []
var _figure: Label
var _line: Label
var _fliers: Array[Sprite2D] = []


## The Palace's one show, over `menu` (a CanvasLayer).
static func over(menu: Node) -> Control:
	if _one == null or not is_instance_valid(_one) or _one.is_queued_for_deletion():
		_one = (load("res://ui/win_show.gd") as GDScript).new()
		_one.name = "WinShow"
		menu.add_child(_one)
	elif _one.get_parent() != menu:
		if _one.get_parent() == null:
			menu.add_child(_one)
		else:
			_one.call("cut")
			_one.reparent(menu, false)
	menu.move_child(_one, -1)
	return _one


## Every letter and figure it can show, drawn once behind the loading screen (shader_warmup.gd's tour): the first big
## type of a night is cut and carried to the card in the frame that wants it, otherwise.
static func warm(host: Node) -> void:
	var layer := CanvasLayer.new()
	host.add_child(layer)
	var show := over(layer)
	for pair: Array in WORDS:
		show.call("start", pair[0], pair[1], 1234567890, layer.get_viewport().get_visible_rect().get_center(), Rect2())
		show.call("_pose_for_warmth")
		await RenderingServer.frame_post_draw
	show.call("cut")
	# (Kept, out of the tree, for the first table that opens.)
	layer.remove_child(show)
	layer.queue_free()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	z_index = 5  # over anything a table has put a step forward
	set_process(false)
	_veil = TextureRect.new()
	_veil.texture = _soft(Color(0.09, 0.02, 0.12, 0.72), Color(0.05, 0.01, 0.07, 1.0))
	_veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)
	_rig = Node2D.new()
	add_child(_rig)
	_rays = MeshInstance2D.new()
	_rays.mesh = _ray_mesh()
	_rig.add_child(_rays)
	_arch = Node2D.new()
	_arch.draw.connect(_draw_arch)
	_rig.add_child(_arch)
	_fountain = CPUParticles2D.new()
	_fountain.emitting = false
	_fountain.texture = _coins()
	_fountain.material = _turning()
	_fountain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_fountain.direction = Vector2.UP
	_fountain.spread = 32.0
	_fountain.gravity = Vector2(0, 1500)
	_fountain.initial_velocity_min = 760.0
	_fountain.initial_velocity_max = 1280.0
	_fountain.lifetime = 2.0
	_fountain.scale_amount_min = 0.55
	_fountain.scale_amount_max = 1.0
	_fountain.angle_min = -40.0
	_fountain.angle_max = 40.0
	_fountain.anim_speed_min = 2.0
	_fountain.anim_speed_max = 4.0
	_fountain.anim_offset_max = 1.0
	_rig.add_child(_fountain)
	_board = Node2D.new()
	_board.draw.connect(_draw_board)
	_rig.add_child(_board)
	_dark = Node2D.new()
	_dark.draw.connect(func() -> void: _draw_bulbs(_dark, -1))
	_board.add_child(_dark)
	for i in 3:
		var some := Node2D.new()
		some.draw.connect(func() -> void: _draw_bulbs(some, i))
		_board.add_child(some)
		_lit.append(some)
	for i in LETTERS:
		var one := Letter.new()
		one.visible = false
		_board.add_child(one)
		_letters.append(one)
	_figure = _label(MenuStyleScript.numeral_font(), PaintScript.GOLD)
	_line = _label(MenuStyleScript.title_font(), Color(1.0, 0.94, 0.82))
	for i in FLYERS:
		var coin := Sprite2D.new()
		coin.texture = _coins()
		coin.hframes = TURN
		coin.visible = false
		add_child(coin)
		_fliers.append(coin)


## `won` bits, `word` on the board, coins to `purse` (a rect on the screen; an empty one: they have nowhere to go).
## `mid` is where the board stands, or where the coins of a COINS come from.
func start(kind: int, word: String, won: int, mid: Vector2, purse: Rect2) -> void:
	cut()
	_kind = kind as Kind
	_won = won
	_counted = 0
	_t = 0.0
	_heard = 0
	_burst = false
	_fading = -1.0
	_live = true
	_mid = mid
	_purse = purse.get_center() if purse.has_area() else Vector2.INF
	modulate.a = 1.0
	var k := maxf(0.4, get_viewport_rect().size.y / 1080.0)
	_rig.scale = Vector2(k, k)
	_rig.position = mid
	_rig.visible = kind != Kind.COINS
	# (Beside the race's card there is no table to put out.)
	_veil.visible = VEIL[kind] > 0.0 and purse.has_area()
	_veil.modulate.a = 0.0
	_rays.visible = kind >= Kind.BIG
	_rays.modulate.a = 0.0
	_arch.visible = kind == Kind.POT
	_arch.scale = Vector2(1.0, 0.0)
	_line.visible = false
	_figure.visible = false
	_fountain.visible = false  # (what the last win threw up is still in the air in there)
	_board.scale = Vector2.ZERO
	_from = mid
	if kind != Kind.COINS:
		_spell(word)
		var size := BOARD[kind]
		# Off the edge of the board that is nearer her purse: from its middle they flew across the figure.
		_from = mid + Vector2(0, size.y * (0.5 if purse.get_center().y > mid.y else -0.5)) * k
		_figure.add_theme_font_size_override(&"font_size", FIGURE_PX[kind])
		_figure.size = Vector2(size.x - 100.0, FIGURE_PX[kind] * 1.3)
		_figure.position = Vector2(-_figure.size.x * 0.5, size.y * (0.24 if kind != Kind.SMALL else 0.17) - _figure.size.y * 0.5)
		_figure.pivot_offset = _figure.size * 0.5
		_line.text = LINES[won % LINES.size()]
		_line.add_theme_font_size_override(&"font_size", 34)
		_line.size = Vector2(size.x, 48)
		_line.position = Vector2(-size.x * 0.5, size.y * 0.5 + 34.0)
		if FOUNTAIN[kind] > 0:
			_fountain.amount = FOUNTAIN[kind]
			_fountain.emission_rect_extents = Vector2(size.x * 0.42, 8.0)
			_fountain.position = Vector2(0, -size.y * 0.3)
		_board.queue_redraw()
		_dark.queue_redraw()
		for some in _lit:
			some.queue_redraw()
	visible = true
	set_process(true)
	advance(0.0)


## Bits of the win that have not landed in her purse yet: a table shows her purse without them.
func still_out() -> int:
	return _won - _counted if _live else 0


func is_live() -> bool:
	return _live


## A big one still being counted.
func holds() -> bool:
	return _live and _kind >= Kind.BIG and _t < COUNT_AT[_kind] + COUNT_FOR[_kind]


## All of it at once, and the board goes on standing.
func hurry() -> void:
	if holds():
		advance(COUNT_AT[_kind] + COUNT_FOR[_kind] - _t)


func kind() -> int:
	return _kind


## The next bet is down, or the table has shut: all of it is hers, and the stage is clear.
func cut() -> void:
	_live = false
	_counted = _won
	visible = false
	set_process(false)
	_fountain.emitting = false
	for coin in _fliers:
		coin.visible = false


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if not _live:
		return
	_t += delta
	if _t >= END_AT[_kind]:
		cut()
		return
	modulate.a = clampf((END_AT[_kind] - _t) / FADE, 0.0, 1.0)
	_count()
	_fly()
	if _kind == Kind.COINS:
		return
	_veil.modulate.a = VEIL[_kind] * smoothstep(0.0, 0.3, _t)
	_board.scale = Vector2.ONE * _pop(_t / 0.32)
	_place_letters()
	_chase()
	var up := _t - COUNT_AT[_kind]
	if up >= 0.0 and not _burst:
		_burst = true
		_figure.visible = true
		if _fountain.amount > 0 and _kind >= Kind.BIG:
			_fountain.restart()
			_fountain.visible = true
			_fountain.emitting = true
		if _kind == Kind.POT:
			_sound(&"slots_win")
	if _burst and _fountain.emitting and up > COUNT_FOR[_kind] * 0.9:
		_fountain.emitting = false
	if _rays.visible:
		_rays.modulate.a = smoothstep(0.0, 0.25, up)
		_rays.rotation = _t * 0.22
	if _arch.visible:
		_arch.scale = Vector2(1.0, _pop(up / 0.5))
	if _burst:
		# The figure lands, swells a touch with every tenth of the way, and sits still when it is all there.
		var done := clampf(up / COUNT_FOR[_kind], 0.0, 1.0)
		var beat := absf(sin(done * PI * 10.0)) * 0.05 * (1.0 - done)
		_figure.scale = Vector2.ONE * (_pop(up / 0.22) + beat + 0.16 * maxf(0.0, 1.0 - absf(up - COUNT_FOR[_kind]) / 0.14))
	if _kind == Kind.POT and up > COUNT_FOR[_kind] + 0.35:
		_line.visible = true
		_line.modulate.a = clampf((up - COUNT_FOR[_kind] - 0.35) / 0.25, 0.0, 1.0)


func _count() -> void:
	var f := clampf((_t - COUNT_AT[_kind]) / COUNT_FOR[_kind], 0.0, 1.0)
	var now := roundi(float(_won) * (1.0 - pow(1.0 - f, 2.0)))
	if now != _counted or _t == 0.0:
		_counted = now
		_figure.text = "+" + commas(now)
	# A clink for every flying coin that lands, and never more than ten a second.
	var clinks := int(f * COUNT_FOR[_kind] * 9.0)
	if clinks > _heard:
		_heard = clinks
		_sound(&"chip_clink")


func _fly() -> void:
	var up := _t - COUNT_AT[_kind]
	var each := 0.55
	for i in FLYERS:
		var coin := _fliers[i]
		var since := up - float(i) * each / float(FLYERS) * 1.4
		# (One that would still be on its way when the count is over never sets off.)
		var round_no := floorf(since / (each * 1.4))
		var f := fposmod(since, each * 1.4) / each
		coin.visible = _purse != Vector2.INF and since >= 0.0 and f < 1.0 \
			and (round_no * 1.4 + float(i) * 1.4 / float(FLYERS) + 1.0) * each <= COUNT_FOR[_kind] + 0.2
		if not coin.visible:
			continue
		var e := f * f * (3.0 - 2.0 * f)
		var side := sin(float(i) * 2.4) * 150.0
		coin.position = _from.lerp(_purse, e) + Vector2(side * sin(f * PI), (-120.0 if _kind == Kind.COINS else 40.0) * sin(f * PI))
		coin.scale = Vector2.ONE * (0.62 + 0.3 * sin(f * PI))
		coin.frame = int(_t * 16.0 + float(i) * 3.0) % TURN


func _place_letters() -> void:
	var said := _t - WORD_AT[_kind]
	for i in _letters.size():
		var one: Letter = _letters[i]
		if one.text.is_empty():
			break
		var since := said - LETTER_GAP[_kind] * float(i)
		var was := one.visible
		one.visible = since >= 0.0
		if not one.visible:
			continue
		if not was and _kind == Kind.POT:
			_sound(&"reel_bell" if one.last else &"reel_stop")
		var lift := 0.0
		if _burst:
			# A wave along the word, now and then.
			lift = maxf(0.0, sin((_t - COUNT_AT[_kind]) * 5.0 - float(i) * 0.45)) * 0.07
		one.scale = Vector2.ONE * (_drop(since / 0.2) if _kind != Kind.SMALL else 1.0)
		one.position.y = one.home.y - one.px * lift


## The bulbs: slow, then quicker as the word is spelled; turn about on the drop; then round and round.
func _chase() -> void:
	var up := _t - COUNT_AT[_kind]
	var step := int(_t * lerpf(5.0, 12.0, clampf(_t / COUNT_AT[_kind], 0.0, 1.0)))
	for i in 3:
		var on := (step + i) % 3 == 0
		if up >= 0.0 and up < 0.9:
			on = (int(up * 7.0) + i) % 3 != 0
		_lit[i].modulate.a = 1.0 if on else 0.0


func _pose_for_warmth() -> void:
	modulate.a = 0.012
	_board.scale = Vector2.ONE
	_arch.scale = Vector2.ONE
	_rays.modulate.a = 1.0
	_veil.modulate.a = 0.5
	_figure.visible = true
	_figure.scale = Vector2.ONE
	_line.visible = true
	_line.text = " ".join(LINES)
	for some in _lit:
		some.modulate.a = 1.0
	for one: Letter in _letters:
		one.visible = not one.text.is_empty()
		one.scale = Vector2.ONE
	_fountain.visible = true
	_fountain.emitting = true
	for coin in _fliers:
		coin.visible = true
	set_process(false)


# --- what it is made of ------------------------------------------------------------------------

func _label(font: Font, ink: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", font)
	l.add_theme_color_override(&"font_color", ink)
	l.add_theme_color_override(&"font_outline_color", PaintScript.PLUM_DARK)
	l.add_theme_constant_override(&"outline_size", 10)
	_board.add_child(l)
	return l


func _spell(word: String) -> void:
	var font := MenuStyleScript.title_font()
	var size := BOARD[_kind]
	var px := WORD_PX[_kind]
	var wide := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var room := size.x - (70.0 if _kind == Kind.SMALL else 120.0)
	if wide > room:
		px = int(float(px) * room / wide)
		wide = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var base := -size.y * (0.19 if _kind != Kind.SMALL else 0.23) + font.get_ascent(px) * 0.36
	var at := 0
	for i in word.length():
		if word[i] == " " or at >= _letters.size():
			continue
		var one: Letter = _letters[at]
		at += 1
		var left := font.get_string_size(word.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		one.wide = font.get_string_size(word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		one.home = Vector2(-wide * 0.5 + left + one.wide * 0.5, base - px * 0.36)
		one.position = one.home
		one.last = i == word.length() - 1
		one.visible = false
		if one.text != word[i] or one.px != px:
			one.text = word[i]
			one.px = px
			one.queue_redraw()
	for i in range(at, _letters.size()):
		(_letters[i] as Letter).text = ""
		_letters[i].visible = false


## One letter off the front of the building: plum round it, a side to it, gold, and a lit edge at the top left.
class Letter extends Node2D:
	var text := ""
	var px := 0
	var wide := 0.0
	var home := Vector2.ZERO
	var last := false

	func _draw() -> void:
		if text.is_empty():
			return
		var font := MenuStyleScript.title_font()
		var at := Vector2(-wide * 0.5, px * 0.36)
		var deep := px * 0.07
		var left := HORIZONTAL_ALIGNMENT_LEFT
		draw_string_outline(font, at + Vector2(0, deep * 1.7), text, left, -1, px, int(px * 0.2), Color(0.03, 0.0, 0.05, 0.5))
		draw_string_outline(font, at + Vector2(0, deep), text, left, -1, px, int(px * 0.18), PaintScript.PLUM_DARK)
		draw_string_outline(font, at, text, left, -1, px, int(px * 0.18), PaintScript.PLUM_DARK)
		for i in range(5, 0, -1):
			draw_string(font, at + Vector2(0, deep * i / 5.0), text, left, -1, px, Color(0.70, 0.36, 0.12).darkened(0.05 * i))
		draw_string(font, at, text, left, -1, px, Color(1.0, 0.98, 0.84))
		draw_string(font, at + Vector2(px * 0.012, px * 0.022), text, left, -1, px, Color(1.0, 0.80, 0.30))


func _draw_board() -> void:
	if _kind == Kind.COINS:
		return
	var size := BOARD[_kind]
	var box := Rect2(-size * 0.5, size)
	var r := 34.0 if _kind != Kind.SMALL else 26.0
	var rim := 30.0 if _kind != Kind.SMALL else 20.0
	PaintScript.rounded(_board, Rect2(box.position + Vector2(0, 14), size), r + 4.0, Color(0, 0, 0, 0.4), Color(0, 0, 0, 0), 0.0)
	PaintScript.rounded(_board, box, r, Color(0.46, 0.10, 0.20), PaintScript.GOLD, 6.0)
	PaintScript.rounded(_board, box.grow(-rim), r * 0.62, PaintScript.PLUM_DARK, PaintScript.GOLD_DIM, 4.0)
	# The figure's own window, let into the foot of the board.
	if _kind != Kind.SMALL:
		var tall := FIGURE_PX[_kind] * 1.12
		var pane := Rect2(-size.x * 0.5 + 84.0, size.y * 0.24 - tall * 0.5, size.x - 168.0, tall)
		PaintScript.rounded(_board, pane, 20.0, Color(0.10, 0.03, 0.13), PaintScript.GOLD_DIM, 3.0)
		for side: float in [-1.0, 1.0]:
			var star := Vector2(side * (pane.size.x * 0.5 - 54.0), pane.get_center().y)
			_board.draw_colored_polygon(PaintScript.star_points(Rect2(star - Vector2(28, 28), Vector2(56, 56))), PaintScript.GOLD)


## Bulbs round the rim, every third one `which` (-1: all of them, out).
func _draw_bulbs(on: Node2D, which: int) -> void:
	if _kind == Kind.COINS:
		return
	var size := BOARD[_kind]
	var inset := 15.0 if _kind != Kind.SMALL else 11.0
	var box := Rect2(-size * 0.5, size).grow(-inset)
	var round_r := 24.0
	var n := BULBS[_kind]
	var walk := Curve2D.new()
	for c: Array in [[box.position + Vector2(round_r, round_r), PI], [Vector2(box.end.x - round_r, box.position.y + round_r), PI * 1.5],
			[box.end - Vector2(round_r, round_r), 0.0], [Vector2(box.position.x + round_r, box.end.y - round_r), PI * 0.5]]:
		for i in 5:
			walk.add_point((c[0] as Vector2) + Vector2.from_angle(float(c[1]) + PI * 0.125 * i) * round_r)
	walk.add_point(walk.get_point_position(0))
	var long := walk.get_baked_length()
	for i in n:
		if which >= 0 and i % 3 != which:
			continue
		PaintScript.bulb(on, walk.sample_baked(long * float(i) / float(n)), 8.0 if _kind != Kind.SMALL else 5.5, 0.0 if which < 0 else 1.0)


## The three Rainbows' own, standing up behind the board, with a cloud to cover where it comes out.
func _draw_arch() -> void:
	var bands := PaintScript.RAINBOW_BANDS
	var wide := 26.0
	for i in bands.size():
		_arch.draw_arc(Vector2.ZERO, 452.0 - wide * float(i), PI, TAU, 72, bands[i], wide + 1.0, true)
	_arch.draw_arc(Vector2.ZERO, 452.0 + wide * 0.5, PI, TAU, 72, Color(1, 1, 1, 0.55), 4.0, true)


static func _ray_mesh() -> ArrayMesh:
	var points := PackedVector3Array()
	var inks := PackedColorArray()
	const RAYS := 18
	for i in RAYS:
		var a := TAU * float(i) / RAYS
		var half := TAU / RAYS * 0.25
		points.append_array([Vector3.ZERO, Vector3(cos(a - half), sin(a - half), 0) * 1100.0, Vector3(cos(a + half), sin(a + half), 0) * 1100.0])
		inks.append_array([Color(1.0, 0.86, 0.45, 0.62), Color(1.0, 0.75, 0.4, 0.0), Color(1.0, 0.75, 0.4, 0.0)])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = inks
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _soft(middle: Color, edge: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, middle)
	g.set_color(1, edge)
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 128
	tex.height = 128
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.45)
	tex.fill_to = Vector2(1.05, 1.0)
	return tex


## THE BIT, TURNING: the coin of every purse in the game, in eight pictures side by side.
const TURN := 8
const COIN_PX := 64
static var _strip: ImageTexture = null
static var _spin: CanvasItemMaterial = null


static func _coins() -> ImageTexture:
	if _strip != null:
		return _strip
	var face := IconSet.picture(PlaceSign.ICON_NAMES.get(PlaceSign.Icon.COIN, "star"), 128, true)
	face.clear_mipmaps()
	face.convert(Image.FORMAT_RGBA8)
	var out := Image.create(COIN_PX * TURN, COIN_PX, false, Image.FORMAT_RGBA8)
	for i in TURN:
		var w := maxi(8, int(COIN_PX * absf(cos(PI * i / TURN))))
		var one := face.duplicate() as Image
		one.resize(w, COIN_PX, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(one, Rect2i(0, 0, w, COIN_PX), Vector2i(COIN_PX * i + (COIN_PX - w) / 2, 0))
	_strip = ImageTexture.create_from_image(out)
	return _strip


static func _turning() -> CanvasItemMaterial:
	if _spin == null:
		_spin = CanvasItemMaterial.new()
		_spin.particles_animation = true
		_spin.particles_anim_h_frames = TURN
		_spin.particles_anim_v_frames = 1
		_spin.particles_anim_loop = true
	return _spin


## 0 to 1 with a little over on the way.
static func _pop(f: float) -> float:
	f = clampf(f, 0.0, 1.0)
	var b := f - 1.0
	return b * b * (2.6 * b + 1.6) + 1.0


## A letter comes down on the board from in front of it.
static func _drop(f: float) -> float:
	f = clampf(f, 0.0, 1.0)
	return lerpf(1.9, 1.0, _pop(f))


static func commas(n: int) -> String:
	var digits := str(n)
	var out := ""
	while digits.length() > 3:
		out = "," + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return digits + out


func _sound(what: StringName) -> void:
	var node: Node = get_node_or_null(^"/root/Sound") if is_inside_tree() else null
	if node != null:
		node.call("play", what)
