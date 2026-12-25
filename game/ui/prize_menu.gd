extends "res://ui/casino_table.gd"
## THE PRIZE COUNTER (plan 2026-12-08 C2), at the cashier's window where the chip cage was. A
## shelf of Palace-only prizes, each the real thing on a little turntable (game/ui/prize_thumb.gd)
## with its name and its price in bits, and the big one, Trixie's contract, on a lit plinth.
##
## TWO PRESSES TO BUY. The first press on a prize lifts it (its price tag turns into a glowing
## Buy); the second buys. A slip of the mouse never spends 20,000 bits. An owned piece to wear
## toggles on and off instead; anything else owned is marked with a ribbon and does nothing.
##
## NOTHING HERE SPENDS. The menu emits buy_requested / wear_requested; ranch.gd hands them to
## world/prize_desk.gd, which moves the bits and grants the prize, and tells the menu back with
## show_bought() or show_refused(). The rows come from `rows_provider` (PrizeDesk.rows()).

const PrizeCounterScript := preload("res://systems/prize_counter.gd")
const PrizeThumbScript := preload("res://ui/prize_thumb.gd")

const TITLE := "Prize Counter"

# --- the stage, in stage local pixels ---------------------------------------------------------
const STAGE_HEIGHT := 620.0
const LOBBY := Rect2(0.0, 0.0, 190.0, 54.0)
const PURSE := Rect2(800.0, 0.0, 320.0, 54.0)
const PLINTH := Rect2(0.0, 70.0, 360.0, 550.0)
const SHELF_ORIGIN := Vector2(380.0, 70.0)
const TILE := Vector2(236.0, 267.0)
const TILE_GAP := 16.0
const SHELF_COLS := 3
## The turntable's picture inside a tile, and inside the plinth.
const THUMB_PX := Vector2i(256, 256)
const PLINTH_THUMB_PX := Vector2i(360, 420)
## How long the "Yours!" burst and the refusal shake last, seconds.
const BURST_SECONDS := 1.4
const SHAKE_SECONDS := 0.45

signal buy_requested(id: StringName)
signal wear_requested(id: StringName)
signal lobby_requested()

## Returns PrizeDesk.rows(): one Dictionary per prize, with owned / worn / waiting / why.
var rows_provider := Callable()

var _thumbs: Dictionary = {}
var _armed: StringName = &""
var _burst_id: StringName = &""
var _burst_t := -1.0
var _shake_id: StringName = &""
var _shake_t := -1.0


func title_text() -> String:
	return TITLE


func stage_size() -> Vector2:
	return Vector2(STAGE_WIDTH, STAGE_HEIGHT)


func initial_focus() -> StringName:
	return StringName("prize:%s" % String(PrizeCounterScript.PRIZES[0].id))


func open() -> bool:
	if not super.open():
		return false
	_armed = &""
	_burst_t = -1.0
	_shake_t = -1.0
	_ensure_thumbs()
	return true


func _process(delta: float) -> void:
	super(delta)
	for id: StringName in _thumbs:
		(_thumbs[id] as SubViewport).call("turn", delta)


# --- the rows -----------------------------------------------------------------------------------

func rows() -> Array[Dictionary]:
	if rows_provider.is_valid():
		var got: Array = rows_provider.call()
		var out: Array[Dictionary] = []
		for r: Dictionary in got:
			out.append(r)
		return out
	var plain: Array[Dictionary] = []
	for p: Dictionary in PrizeCounterScript.PRIZES:
		var r := p.duplicate()
		r["owned"] = false
		r["worn"] = false
		r["waiting"] = false
		r["why"] = PrizeCounterScript.SHORT if _purse() < int(p.cost) else ""
		plain.append(r)
	return plain


func row(id: StringName) -> Dictionary:
	for r: Dictionary in rows():
		if r.id == id:
			return r
	return {}


func _purse() -> int:
	return int(chips_provider.call()) if chips_provider.is_valid() else 0


func armed() -> StringName:
	return _armed


# --- the controls -------------------------------------------------------------------------------

## Where prize `id`'s tile is: the plinth for the plinth prize, else its cell on the shelf.
func tile_rect(id: StringName) -> Rect2:
	var p: Dictionary = PrizeCounterScript.find(id)
	if bool(p.get("plinth", false)):
		return PLINTH
	var k := 0
	for q: Dictionary in PrizeCounterScript.PRIZES:
		if bool(q.get("plinth", false)):
			continue
		if q.id == id:
			break
		k += 1
	var col: int = k % SHELF_COLS
	var line: int = k / SHELF_COLS
	return Rect2(SHELF_ORIGIN + Vector2(float(col) * (TILE.x + TILE_GAP),
		float(line) * (TILE.y + TILE_GAP)), TILE)


## The price tag (or Buy, or Wear) at the foot of a tile.
func tag_rect(id: StringName) -> Rect2:
	var t := tile_rect(id)
	var w: float = minf(t.size.x - 36.0, 200.0)
	return Rect2(t.position.x + (t.size.x - w) * 0.5, t.end.y - 58.0, w, 44.0)


func stage_buttons() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Dictionary in rows():
		out.append({"id": StringName("prize:%s" % String(r.id)), "rect": tile_rect(r.id),
			"enabled": true})
	out.append({"id": &"lobby", "rect": LOBBY, "enabled": true})
	return out


func activate(id: StringName) -> bool:
	if id == &"lobby":
		MenuStyleScript.tick_confirm()
		lobby_requested.emit()
		return true
	var name: String = String(id)
	if not name.begins_with("prize:"):
		return false
	return press_prize(StringName(name.substr(6)))


## ONE PRESS ON PRIZE `id`: wear or take off what she owns, lift what she can buy, buy what is
## lifted. Returns whether anything happened.
func press_prize(id: StringName) -> bool:
	var r: Dictionary = row(id)
	if r.is_empty():
		return false
	if bool(r.owned):
		if r.has("wear"):
			MenuStyleScript.tick_confirm()
			wear_requested.emit(id)
			return true
		_refuse(id)
		return false
	if String(r.why) != "":
		_refuse(id)
		return false
	if _armed != id:
		_armed = id
		MenuStyleScript.tick_move()
		_sound_call(&"play", [&"chip_clink"])
		if _stage != null:
			_stage.queue_redraw()
		return true
	_armed = &""
	MenuStyleScript.tick_confirm()
	buy_requested.emit(id)
	return true


func _refuse(id: StringName) -> void:
	_shake_id = id
	_shake_t = anim_time()
	_lively = LIVELY
	MenuStyleScript.tick_denied()


## TOLD: the desk sold her `id`. The tile bursts and the shelf refreshes.
func show_bought(id: StringName) -> void:
	_burst_id = id
	_burst_t = anim_time()
	_sound_call(&"play", [&"slots_win"])
	refresh()


## TOLD: the desk refused `id` (`why` is PrizeCounter's or PrizeDesk's reason).
func show_refused(id: StringName, _why: String) -> void:
	_armed = &""
	_refuse(id)
	refresh()


## Moving the cursor off a lifted prize puts it back down.
func move_selection(step: int) -> void:
	super.move_selection(step)
	_drop_if_left()


func point_at_row(index: int) -> void:
	super.point_at_row(index)
	_drop_if_left()


func _drop_if_left() -> void:
	if _armed != &"" and focused_id() != StringName("prize:%s" % String(_armed)):
		_armed = &""


## Every word this screen draws, for the dash sweep.
func drawn_lines() -> Array[String]:
	var out: Array[String] = [title_text(), "Lobby", "Buy", "Wear", "Worn", "Yours!", "Tomorrow"]
	for p: Dictionary in PrizeCounterScript.PRIZES:
		out.append(String(p.name))
	return out


# --- the turntables ----------------------------------------------------------------------------

func _ensure_thumbs() -> void:
	if not _thumbs.is_empty():
		return
	for p: Dictionary in PrizeCounterScript.PRIZES:
		var vp: SubViewport = PrizeThumbScript.new()
		vp.name = "Thumb_%s" % String(p.id)
		add_child(vp)
		vp.call("setup", p, PLINTH_THUMB_PX if bool(p.get("plinth", false)) else THUMB_PX)
		vp.call("set_angle", 0.5 + 0.9 * float(_thumbs.size()))
		_thumbs[p.id] = vp


func thumb(id: StringName) -> SubViewport:
	return _thumbs.get(id)


# --- painting -----------------------------------------------------------------------------------

func paint(ci: Control) -> void:
	var t: float = anim_time()
	var title_font: Font = MenuStyleScript.title_font()
	var numeral_font: Font = MenuStyleScript.numeral_font()
	# The lobby, top left: back to every game and the house rules.
	PaintScript.kit_button(ci, LOBBY, "Lobby", false, true, is_lit(&"lobby"))
	# The purse, top right.
	PaintScript.rounded(ci, PURSE, 20.0, Color(0.0, 0.0, 0.0, 0.35), Color(PaintScript.GOLD, 0.5), 2.0)
	PaintScript.draw_bit(ci, Rect2(PURSE.position + Vector2(14.0, 11.0), Vector2(32.0, 32.0)))
	PaintScript.label(ci, numeral_font, Rect2(PURSE.position + Vector2(56.0, 4.0),
		PURSE.size - Vector2(70.0, 8.0)), _thousands(_purse()), 30, PaintScript.GOLD,
		HORIZONTAL_ALIGNMENT_LEFT)
	# A string of bulbs across the top, between the two.
	for i: int in 15:
		var x: float = LOBBY.end.x + 30.0 + float(i) * ((PURSE.position.x - LOBBY.end.x - 60.0) / 14.0)
		PaintScript.bulb(ci, Vector2(x, 27.0), 7.0, 0.55 + 0.45 * absf(sin(t * 2.2 + float(i) * 0.7)))
	for r: Dictionary in rows():
		if bool(r.get("plinth", false)):
			_paint_plinth(ci, r, t, title_font, numeral_font)
		else:
			_paint_tile(ci, r, t, title_font, numeral_font)
	paint_focus(ci)


static func _thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func _shake(id: StringName) -> float:
	if _shake_id != id or _shake_t < 0.0:
		return 0.0
	var k: float = (anim_time() - _shake_t) / SHAKE_SECONDS
	if k >= 1.0:
		return 0.0
	return sin(k * TAU * 4.0) * 9.0 * (1.0 - k)


func _burst(id: StringName) -> float:
	if _burst_id != id or _burst_t < 0.0:
		return -1.0
	var k: float = (anim_time() - _burst_t) / BURST_SECONDS
	return k if k < 1.0 else -1.0


func _paint_tile(ci: Control, r: Dictionary, t: float, title_font: Font, numeral_font: Font) -> void:
	var id: StringName = r.id
	var rect: Rect2 = tile_rect(id)
	rect.position.x += _shake(id)
	var lit: bool = is_lit(StringName("prize:%s" % String(id)))
	var lifted: bool = _armed == id
	if lifted:
		rect.position.y -= 6.0
	var owned: bool = bool(r.owned)
	# Velvet, deeper at the foot; a gold hairline; lit when the cursor is on it.
	PaintScript.rounded(ci, Rect2(rect.position + Vector2(0, 6), rect.size), 18.0,
		Color(0, 0, 0, 0.35), Color(0, 0, 0, 0), 0.0)
	PaintScript.rounded(ci, rect, 18.0, Color(0.30, 0.10, 0.34), PaintScript.GOLD if lit or lifted
		else PaintScript.GOLD_DIM, 3.0 if lit or lifted else 2.0)
	PaintScript.rounded(ci, Rect2(rect.position + Vector2(4, rect.size.y * 0.42),
		Vector2(rect.size.x - 8, rect.size.y * 0.58 - 4)), 15.0, Color(0.20, 0.06, 0.24), Color(0, 0, 0, 0), 0.0)
	# The little stage it turns on: a lit ellipse.
	var floor_c := rect.position + Vector2(rect.size.x * 0.5, 150.0)
	PaintScript.ellipse(ci, floor_c, 78.0, 16.0, Color(1.0, 0.55, 0.85, 0.20 + (0.12 if lit else 0.0)),
		Color(1.0, 0.75, 0.95, 0.35))
	var vp: SubViewport = _thumbs.get(id)
	# Square, and clear of the name under it.
	var pic := Rect2(rect.position + Vector2((rect.size.x - 160.0) * 0.5, 8.0), Vector2(160.0, 160.0))
	if vp != null:
		ci.draw_texture_rect(vp.get_texture(), pic, false)
	# The name.
	PaintScript.label(ci, title_font, Rect2(rect.position.x + 10.0, rect.position.y + 172.0,
		rect.size.x - 20.0, 32.0), String(r.name), 24, MenuStyleScript.COLOR_TITLE)
	var tag: Rect2 = tag_rect(id)
	tag.position += Vector2(_shake(id), -6.0 if lifted else 0.0)
	_paint_tag(ci, r, tag, t, numeral_font)
	if owned and not r.has("wear"):
		_paint_ribbon(ci, rect, t)
	var k := _burst(id)
	if k >= 0.0:
		_paint_burst(ci, rect.get_center() + Vector2(0, -30), k, title_font)


## The price tag, or what stands in for it: Buy (lifted), Wear / Worn (owned, to wear), a check
## (owned), Tomorrow (a charm waiting).
func _paint_tag(ci: Control, r: Dictionary, tag: Rect2, t: float, numeral_font: Font) -> void:
	var id: StringName = r.id
	var owned: bool = bool(r.owned)
	if owned and r.has("wear"):
		var worn: bool = bool(r.worn)
		PaintScript.button(ci, tag, "Worn" if worn else "Wear",
			Color(0.36, 0.72, 0.42) if worn else Color(0.55, 0.30, 0.62), true, false)
		return
	if owned:
		PaintScript.rounded(ci, tag, 22.0, Color(0.20, 0.50, 0.28), Color(0.55, 0.95, 0.55), 2.0)
		_check(ci, tag.get_center(), 13.0, Color.WHITE)
		return
	if bool(r.get("waiting", false)):
		PaintScript.rounded(ci, tag, 22.0, Color(0.18, 0.30, 0.52), Color(0.55, 0.80, 1.0), 2.0)
		PaintScript.label(ci, MenuStyleScript.title_font(), tag.grow(-6.0), "Tomorrow", 22, Color.WHITE)
		return
	if _armed == id:
		var glow: float = 0.5 + 0.5 * sin(t * 7.0)
		PaintScript.button(ci, tag, "Buy", Color(0.98, 0.78, 0.25).lerp(Color(1.0, 0.92, 0.55), glow * 0.4),
			true, true)
		return
	var short: bool = String(r.why) == PrizeCounterScript.SHORT
	var fill: Color = Color(0.0, 0.0, 0.0, 0.45) if short else Color(0.98, 0.86, 0.45)
	PaintScript.rounded(ci, tag, 22.0, fill, PaintScript.GOLD_DIM if short else Color(0.62, 0.40, 0.10), 2.0)
	PaintScript.draw_bit(ci, Rect2(tag.position + Vector2(12.0, 8.0), Vector2(28.0, 28.0)))
	PaintScript.label(ci, numeral_font, Rect2(tag.position + Vector2(46.0, 2.0), tag.size - Vector2(56.0, 4.0)),
		_thousands(int(r.cost)), 26, Color(1.0, 0.55, 0.55) if short else PaintScript.CARD_INK)


static func _check(ci: CanvasItem, c: Vector2, s: float, colour: Color) -> void:
	ci.draw_polyline(PackedVector2Array([c + Vector2(-s, 0.0), c + Vector2(-s * 0.35, s * 0.7),
		c + Vector2(s, -s * 0.7)]), colour, 4.0, true)


## OWNED: a gold sash across the tile's corner with a check on it.
func _paint_ribbon(ci: Control, rect: Rect2, _t: float) -> void:
	var a := rect.position + Vector2(rect.size.x - 92.0, 0.0)
	var pts := PackedVector2Array([a, a + Vector2(40.0, 0.0), rect.position + Vector2(rect.size.x, 52.0),
		rect.position + Vector2(rect.size.x, 92.0)])
	ci.draw_colored_polygon(pts, Color(0.36, 0.74, 0.42))
	_check(ci, rect.position + Vector2(rect.size.x - 30.0, 26.0), 9.0, Color.WHITE)


## "Yours!": a ring of gold rays and coins thrown out of the tile, and the word on a gold seal.
func _paint_burst(ci: Control, at: Vector2, k: float, title_font: Font) -> void:
	var grow: float = 1.0 - pow(1.0 - k, 3.0)
	for s: int in 16:
		var a: float = TAU * float(s) / 16.0 + k * 0.6
		var inner: float = 20.0 + 70.0 * grow
		var outer: float = inner + 30.0 + 18.0 * float(s % 3)
		ci.draw_line(at + Vector2(cos(a), sin(a)) * inner, at + Vector2(cos(a), sin(a)) * outer,
			Color(1.0, 0.88, 0.45, 0.9 * (1.0 - k)), 4.0, true)
	for c: int in 9:
		var a2: float = TAU * float(c) / 9.0 + 0.3
		var p: Vector2 = at + Vector2(cos(a2), sin(a2) * 0.8) * (40.0 + 120.0 * grow) + Vector2(0, 60.0 * k * k)
		PaintScript.draw_bit(ci, Rect2(p - Vector2(10, 10), Vector2(20, 20)))
	var seal := Rect2(at - Vector2(78.0, 26.0), Vector2(156.0, 52.0))
	var pop: float = minf(1.0, k * 6.0)
	seal = Rect2(seal.get_center() - seal.size * 0.5 * pop, seal.size * pop)
	if pop > 0.1:
		PaintScript.rounded(ci, seal, 26.0, Color(0.98, 0.78, 0.25, 1.0 - k * k), Color(1, 1, 1, 1.0 - k * k), 3.0)
		PaintScript.label(ci, title_font, seal.grow(-6.0), "Yours!", 30, Color(0.30, 0.08, 0.30, 1.0 - k * k))


## THE PLINTH: a spotlit velvet alcove, a marble-and-gold column, the prize stood on it, its name
## on a brass plate and its price on the step.
func _paint_plinth(ci: Control, r: Dictionary, t: float, title_font: Font, numeral_font: Font) -> void:
	var id: StringName = r.id
	var rect: Rect2 = PLINTH
	rect.position.x += _shake(id)
	var lit: bool = is_lit(StringName("prize:%s" % String(id)))
	PaintScript.rounded(ci, Rect2(rect.position + Vector2(0, 6), rect.size), 22.0, Color(0, 0, 0, 0.4),
		Color(0, 0, 0, 0), 0.0)
	PaintScript.rounded(ci, rect, 22.0, Color(0.16, 0.04, 0.20), PaintScript.GOLD if lit or _armed == id
		else PaintScript.GOLD_DIM, 3.0)
	# Curtains, in folds, either side.
	for side: int in 2:
		for f: int in 4:
			var w := 22.0
			var x: float = rect.position.x + 8.0 + float(f) * 16.0 if side == 0 \
				else rect.end.x - 8.0 - w - float(f) * 16.0
			PaintScript.rounded(ci, Rect2(x, rect.position.y + 8.0, w, rect.size.y - 16.0), 11.0,
				Color(0.55, 0.06, 0.20).darkened(0.12 * float(f % 2)), Color(0, 0, 0, 0), 0.0)
	# The spotlight cone from the top.
	var top := Vector2(rect.get_center().x, rect.position.y + 4.0)
	var base_y: float = rect.position.y + 400.0
	var spread: float = 120.0 + 6.0 * sin(t * 1.3)
	ci.draw_colored_polygon(PackedVector2Array([top + Vector2(-18, 0), top + Vector2(18, 0),
		Vector2(top.x + spread, base_y), Vector2(top.x - spread, base_y)]), Color(1.0, 0.95, 0.75, 0.13))
	PaintScript.ellipse(ci, Vector2(top.x, base_y), spread, 22.0, Color(1.0, 0.92, 0.7, 0.18),
		Color(0, 0, 0, 0))
	# The column: gold cap, marble shaft, gold foot.
	var col := Rect2(top.x - 92.0, base_y - 6.0, 184.0, 112.0)
	PaintScript.rounded(ci, Rect2(col.position.x - 12.0, col.position.y, col.size.x + 24.0, 18.0), 6.0,
		PaintScript.GOLD, PaintScript.GOLD_DIM, 2.0)
	PaintScript.rounded(ci, Rect2(col.position.x, col.position.y + 18.0, col.size.x, col.size.y - 36.0), 4.0,
		Color(0.93, 0.88, 0.94), Color(0.70, 0.62, 0.72), 2.0)
	for f: int in 5:
		var fx: float = col.position.x + 22.0 + float(f) * 35.0
		ci.draw_line(Vector2(fx, col.position.y + 24.0), Vector2(fx, col.end.y - 24.0), Color(0.76, 0.68, 0.80), 3.0)
	PaintScript.rounded(ci, Rect2(col.position.x - 16.0, col.end.y - 18.0, col.size.x + 32.0, 18.0), 6.0,
		PaintScript.GOLD, PaintScript.GOLD_DIM, 2.0)
	# Her, on it.
	var vp: SubViewport = _thumbs.get(id)
	if vp != null:
		var pic := Rect2(Vector2(top.x - 180.0, base_y - 330.0), Vector2(360.0, 420.0))
		ci.draw_texture_rect(vp.get_texture(), pic, false)
	# A crown of sparkles round her, the jackpot's.
	for s: int in 7:
		var a: float = TAU * float(s) / 7.0 + t * 0.4
		var p := Vector2(top.x, base_y - 170.0) + Vector2(cos(a) * 140.0, sin(a) * 120.0)
		var tw: float = 0.4 + 0.6 * absf(sin(t * 2.0 + float(s)))
		ci.draw_circle(p, 3.0 + 2.0 * tw, Color(1.0, 0.95, 0.7, 0.7 * tw))
	# The name plate on the column.
	var plate := Rect2(col.position.x + 10.0, col.position.y + 30.0, col.size.x - 20.0, 40.0)
	PaintScript.rounded(ci, plate, 8.0, Color(0.62, 0.44, 0.16), PaintScript.GOLD, 2.0)
	PaintScript.label(ci, title_font, plate.grow(-5.0), String(r.name), 22, Color(1.0, 0.96, 0.84))
	# The price on the step.
	var tag: Rect2 = plinth_tag_rect()
	tag.position.x += _shake(id)
	_paint_tag(ci, r, tag, t, numeral_font)
	if bool(r.owned):
		_paint_ribbon(ci, rect, t)
	var k := _burst(id)
	if k >= 0.0:
		_paint_burst(ci, Vector2(top.x, base_y - 160.0), k, title_font)


## The plinth tag uses this rect (the shelf's tag_rect() is for shelf tiles).
func plinth_tag_rect() -> Rect2:
	return Rect2(PLINTH.position.x + 60.0, PLINTH.end.y - 60.0, PLINTH.size.x - 120.0, 46.0)
