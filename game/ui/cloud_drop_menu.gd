extends "res://ui/casino_table.gd"
## CLOUD DROP, the Palace's plinko board (plan 2026-12-08 C4). A bit-coin drops from a gold
## chute at the top, bounces down twelve rows of soft cloud pegs and lands in one of thirteen
## buckets along the foot: 0.2x in the middle, 25x at either edge, the hot colours outside.
##
## ONE BIG BUTTON, Drop, and the stake chips over it. Press it again while a coin is still
## falling and another one follows it (up to MAX_IN_FLIGHT at once), each with its own stake.
##
## NOTHING HERE ROLLS AND NOTHING HERE SETTLES. ranch.gd's play_cloud_drop() takes the stake,
## draws the whole fall off the casino's seeded generator (systems/cloud_drop.gd) and TELLS
## this menu with show_drop(); the coin only follows the path it was given. When it lands the
## menu says so (ball_landed) and the ranch pays what the drawn bucket pays (show_paid()).
## Closing mid fall lands every coin at once: the fall was decided when the stake went down,
## so walking away neither costs her nor saves her anything. test_casino_paint.gd forbids a
## generator anywhere under game/ui/; every sparkle here is a function of its index.

const CloudDropScript := preload("res://systems/cloud_drop.gd")

const TITLE := "Cloud Drop"
const MAX_IN_FLIGHT := CloudDropScript.MAX_IN_FLIGHT
const HISTORY_MAX := 8

## THE FALL'S CLOCK: out of the chute onto the first peg, then one hop per row, then a short
## settle into the bucket. 0.34 + 12 * 0.17 + 0.2 = 2.58 s a coin.
const CHUTE_SECONDS := 0.34
const HOP_SECONDS := 0.17
const SETTLE_SECONDS := 0.2
## How long a landed coin, its bucket's flash and its pop stay on the board.
const AFTER_SECONDS := 1.6

# --- the stage, in stage local pixels ---------------------------------------------------------
const STAGE_HEIGHT := 640.0
const BOARD := Rect2(0.0, 0.0, 760.0, 640.0)
const MID_X := 380.0
const PEG_DX := 52.0
const ROW0_Y := 120.0
const ROW_DY := 34.0
const PEG_R := 12.0
const BALL_R := 14.0
const CHUTE_Y := 56.0
const BUCKET_TOP := 534.0
const BUCKET_H := 60.0
const COLUMN_X := 780.0
const COLUMN_W := 340.0
const PURSE := Rect2(780.0, 0.0, 340.0, 56.0)
const HISTORY := Rect2(780.0, 70.0, 340.0, 84.0)
const STAKE_Y := 232.0
const CHIP_RADIUS := 36.0
const CHIP_PITCH := 112.0
const PAYS := Rect2(780.0, 296.0, 340.0, 150.0)
const GO := Rect2(780.0, 500.0, 340.0, 120.0)

## Each bucket's colour by how far out it is (0 the middle, 6 the edge): cool plum and blue in
## the middle where it loses, warming through gold to a hot pink red at the edges.
const HEAT: Array[Color] = [Color(0.36, 0.30, 0.62), Color(0.30, 0.50, 0.86),
	Color(0.28, 0.70, 0.62), Color(0.55, 0.78, 0.30), Color(0.98, 0.76, 0.24),
	Color(0.98, 0.48, 0.20), Color(0.96, 0.22, 0.42)]

## The ranch has taken the stake and drawn the fall: a coin is on its way.
signal drop_requested(stake: int)
## Coin `id` reached its bucket (the ranch pays it).
signal ball_landed(id: int)

var _chip := 1
## The coins on the board: {"id", "path", "bucket", "stake", "t", "landed", "won", "paid"}.
var _balls: Array[Dictionary] = []
var _history: Array[int] = []
## Bucket index -> seconds since a coin last landed in it, for the flash.
var _flash: Dictionary = {}
var _last_won := -1
var _last_stake := 0
var _last_bucket := -1
## The last row each peg was touched at, "r:j" -> seconds since, for the peg's little bounce.
var _touched: Dictionary = {}

## THE BOARD IS ITS OWN CLIPPED LAYER, so a coin's sparkle and a win's rays stop at the frame.
var _board: Control = null
## THE STILL BOARD (lag pass, playtest 2026-12-21 N49: opening Plinko took the dev PC from 122
## to 46 fps). The sky, the pegs at rest, the chute and the buckets are painted once into this
## layer under _board and repainted only when asked (open, redraw()); _board paints only what
## moves each frame: stars, drifting clouds, a peg being hit, a lit bucket, coins, wins.
var _board_still: Control = null


func _ready() -> void:
	super._ready()
	if _stage != null:
		_board = Control.new()
		_board.name = "Board"
		_board.clip_contents = true
		_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_board.position = BOARD.position
		_board.size = BOARD.size
		_board.draw.connect(func() -> void: _paint_board_layer(_board))
		_board_still = Control.new()
		_board_still.name = "BoardStill"
		_board_still.clip_contents = true
		_board_still.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_board_still.position = BOARD.position
		_board_still.size = BOARD.size
		_board_still.draw.connect(func() -> void: _paint_still_layer(_board_still))
		_stage.add_child(_board_still)
		_stage.add_child(_board)


func redraw() -> void:
	if _stage != null:
		_stage.queue_redraw()
	if _board != null:
		_board.queue_redraw()
	if _board_still != null:
		_board_still.queue_redraw()


func title_text() -> String:
	return TITLE


func stage_size() -> Vector2:
	return Vector2(STAGE_WIDTH, STAGE_HEIGHT)


func initial_focus() -> StringName:
	return &"go"


func animating() -> bool:
	for b: Dictionary in _balls:
		if not bool(b["landed"]):
			return true
	return false


func in_flight() -> int:
	var n := 0
	for b: Dictionary in _balls:
		if not bool(b["landed"]):
			n += 1
	return n


func balls() -> Array[Dictionary]:
	return _balls.duplicate()


func history() -> Array[int]:
	return _history.duplicate()


func last_won() -> int:
	return _last_won


func _purse() -> int:
	return int(chips_provider.call()) if chips_provider.is_valid() else 0


func chip_value() -> int:
	return STAKES[clampi(_chip, 0, STAKES.size() - 1)]


func set_chip(index: int) -> bool:
	if index < 0 or index >= STAKES.size() or STAKES[index] > _purse():
		return false
	_chip = index
	redraw()
	return true


func open() -> bool:
	if not super.open():
		return false
	if chip_value() > _purse():
		_chip = 0
	return true


## LEAVING MID FALL: every coin still falling lands now, where it was always going to.
func close() -> void:
	if _open:
		land_all()
	super.close()


func land_all() -> void:
	for b: Dictionary in _balls.duplicate():
		if not bool(b["landed"]):
			b["t"] = total_seconds()
			_land(b)
	_balls.clear()


# --- the fall ----------------------------------------------------------------------------------

func can_drop() -> bool:
	return in_flight() < MAX_IN_FLIGHT and chip_value() <= _purse() and _purse() > 0


func drop() -> bool:
	if not can_drop():
		return false
	MenuStyleScript.tick_confirm()
	drop_requested.emit(chip_value())
	return true


## TOLD, NEVER ASKED: the ranch took `stake` and drew `path`, which ends in `bucket`.
func show_drop(id: int, path: Array, bucket: int, stake: int) -> void:
	var steps: Array[int] = []
	for s: Variant in path:
		steps.append(int(s))
	_balls.append({"id": id, "path": steps, "bucket": bucket, "stake": stake, "t": 0.0,
		"landed": false, "won": -1, "paid": false})
	_sound_call(&"play", [&"chip_clink"])
	refresh()


## The ranch paid coin `id`: `won` bits, stake included.
func show_paid(id: int, won: int) -> void:
	var paid := {}
	for b: Dictionary in _balls:
		if int(b["id"]) == id:
			b["won"] = won
			b["paid"] = true
			paid = b
	_last_won = won
	refresh()
	if not paid.is_empty() and CloudDropScript.multiplier(int(paid["bucket"])) >= 8.0:
		show_win("OFF THE EDGE" if int(paid["bucket"]) in [0, CloudDropScript.ROWS] else "SILVER LINING", won, int(paid["stake"]))


static func total_seconds() -> float:
	return CHUTE_SECONDS + HOP_SECONDS * float(CloudDropScript.ROWS) + SETTLE_SECONDS


func _process(delta: float) -> void:
	super(delta)
	advance(delta)
	if _board != null:
		_board.queue_redraw()


## Run every coin's clock on `dt` seconds. _process() calls it each frame; renders and tests
## call it to put a coin exactly where they want it.
func advance(dt: float) -> void:
	for key: Variant in _flash.keys():
		_flash[key] = float(_flash[key]) + dt
	for key: Variant in _touched.keys():
		_touched[key] = float(_touched[key]) + dt
	var gone: Array[Dictionary] = []
	for b: Dictionary in _balls:
		var before: float = float(b["t"])
		b["t"] = before + dt
		if not bool(b["landed"]):
			_touch_pegs(b, before, float(b["t"]))
			if float(b["t"]) >= total_seconds():
				_land(b)
		elif float(b["t"]) >= total_seconds() + AFTER_SECONDS:
			gone.append(b)
	for b: Dictionary in gone:
		_balls.erase(b)


func _touch_pegs(b: Dictionary, from_t: float, to_t: float) -> void:
	var path: Array[int] = b["path"]
	var rights := 0
	for r: int in CloudDropScript.ROWS:
		var hit_t: float = CHUTE_SECONDS + HOP_SECONDS * float(r)
		if hit_t > from_t and hit_t <= to_t:
			_touched["%d:%d" % [r, rights]] = 0.0
		rights += path[r] if r < path.size() else 0


func _land(b: Dictionary) -> void:
	b["landed"] = true
	var k: int = int(b["bucket"])
	_flash[k] = 0.0
	_last_bucket = k
	_last_stake = int(b["stake"])
	_history.push_front(k)
	while _history.size() > HISTORY_MAX:
		_history.pop_back()
	var m: float = CloudDropScript.multiplier(k)
	_sound_call(&"play", [&"cloud_big" if m >= 5.0 else (&"cloud_win" if m >= 1.0
		else &"cloud_soft")])
	ball_landed.emit(int(b["id"]))
	refresh()


# --- where things are on the board -------------------------------------------------------------

static func peg_point(row: int, j: float) -> Vector2:
	return Vector2(MID_X + (j - float(row) * 0.5) * PEG_DX, ROW0_Y + ROW_DY * float(row))


static func bucket_rect(k: int) -> Rect2:
	var x: float = MID_X + (float(k) - float(CloudDropScript.ROWS) * 0.5) * PEG_DX
	return Rect2(Vector2(x - PEG_DX * 0.5 + 2.0, BUCKET_TOP), Vector2(PEG_DX - 4.0, BUCKET_H))


## Where a coin on `path` is `t` seconds into its fall: out of the chute, then on top of the
## peg of each row it reaches (the peg it is over is its count of rights so far), hopping up a
## little off each one and falling into the next, then down into its bucket.
static func ball_point(path: Array, t: float) -> Vector2:
	var sit: float = PEG_R + BALL_R - 3.0
	if t <= CHUTE_SECONDS:
		var u: float = clampf(t / CHUTE_SECONDS, 0.0, 1.0)
		return Vector2(MID_X, lerpf(CHUTE_Y, ROW0_Y - sit, u * u))
	var rows: int = CloudDropScript.ROWS
	var s: float = (t - CHUTE_SECONDS) / HOP_SECONDS
	var r: int = clampi(int(floorf(s)), 0, rows)
	var u: float = clampf(s - float(r), 0.0, 1.0)
	var rights := 0
	for i: int in mini(r, path.size()):
		rights += int(path[i])
	if r >= rows:
		var from_top := Vector2(bucket_rect(rights).get_center().x, BUCKET_TOP - BALL_R + 4.0)
		var in_bucket: Vector2 = bucket_rect(rights).get_center() + Vector2(0.0, 6.0)
		var v: float = clampf((t - CHUTE_SECONDS - HOP_SECONDS * float(rows)) / SETTLE_SECONDS,
			0.0, 1.0)
		return from_top.lerp(in_bucket, v * v) if v < 1.0 else in_bucket
	var from: Vector2 = peg_point(r, float(rights)) - Vector2(0.0, sit)
	var step: int = int(path[r]) if r < path.size() else 0
	var to: Vector2
	if r + 1 >= rows:
		to = Vector2(bucket_rect(rights + step).get_center().x, BUCKET_TOP - BALL_R + 4.0)
	else:
		to = peg_point(r + 1, float(rights + step)) - Vector2(0.0, sit)
	var x: float = lerpf(from.x, to.x, 1.0 - (1.0 - u) * (1.0 - u))
	var y: float = lerpf(from.y, to.y, u * u) - 16.0 * sin(PI * u) * (1.0 - u)
	return Vector2(x, y)


# --- the controls ------------------------------------------------------------------------------

func chip_rect(index: int) -> Rect2:
	var centre := Vector2(COLUMN_X + CHIP_RADIUS + 18.0 + CHIP_PITCH * float(index), STAKE_Y)
	return Rect2(centre - Vector2(CHIP_RADIUS, CHIP_RADIUS) * 1.15,
		Vector2(CHIP_RADIUS, CHIP_RADIUS) * 2.3)


func go_rect() -> Rect2:
	return GO


func stage_buttons() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in STAKES.size():
		out.append({"id": StringName("chip:%d" % i), "rect": chip_rect(i),
			"enabled": STAKES[i] <= _purse()})
	out.append({"id": &"go", "rect": GO, "enabled": can_drop()})
	return out


func activate(id: StringName) -> bool:
	var name: String = String(id)
	if name.begins_with("chip:"):
		var ok: bool = set_chip(int(name.substr(5)))
		if ok:
			MenuStyleScript.tick_confirm()
		return ok
	if id == &"go":
		return drop()
	return false


func go_caption() -> String:
	if in_flight() >= MAX_IN_FLIGHT:
		return "Board is full"
	if in_flight() > 0:
		return "Drop another %d" % chip_value()
	return "Drop %d" % chip_value()


func headline() -> String:
	if _last_bucket >= 0 and _flash.has(_last_bucket) and float(_flash[_last_bucket]) < AFTER_SECONDS:
		var m: float = CloudDropScript.multiplier(_last_bucket)
		if m >= 8.0:
			return "%s! What a drop!" % _mult_text(m)
		if m >= 1.0:
			return "%s, you win!" % _mult_text(m)
		return "%s, so close..." % _mult_text(m)
	if animating():
		return "Down it goes..."
	return "Drop a bit, aim for the edges"


## Every word this screen draws, for the dash sweep.
func drawn_lines() -> Array[String]:
	var out: Array[String] = [title_text(), headline(), go_caption(), "Stake", "Last drops",
		"Edges pay", "You won", "Drop another 50", "Board is full", _edge_text()]
	for m: float in CloudDropScript.MULTIPLIERS:
		out.append(_mult_text(m))
	return out


func _edge_text() -> String:
	return "the house keeps %.1f of every 100" % (CloudDropScript.house_edge() * 100.0)


static func _mult_text(m: float) -> String:
	return ("%dx" % int(m)) if is_equal_approx(m, roundf(m)) else ("%.1fx" % m)


static func heat(k: int) -> Color:
	var out_by: int = absi(k - CloudDropScript.ROWS / 2)
	return HEAT[clampi(out_by, 0, HEAT.size() - 1)]


# --- the paint ---------------------------------------------------------------------------------

func paint(ci: Control) -> void:
	PaintScript.rounded(ci, BOARD.grow(3.0), 6.0, Color(0, 0, 0, 0), PaintScript.GOLD_DIM, 3.0)
	if _board == null:
		_paint_board_layer(ci)
	_paint_column(ci, anim_time(), MenuStyleScript.title_font(), MenuStyleScript.numeral_font())
	paint_focus(ci)


func _paint_still_layer(ci: Control) -> void:
	_paint_sky_bands(ci)
	_paint_buckets(ci, 0.0, false)
	_paint_pegs(ci, 0.0, false)
	_paint_chute(ci, 0.0, false)


func _paint_board_layer(ci: Control) -> void:
	var t: float = anim_time()
	_paint_sky(ci, t)
	_paint_buckets(ci, t, true)
	_paint_pegs(ci, t, true)
	_paint_chute(ci, t, true)
	for b: Dictionary in _balls:
		_paint_ball(ci, b, t)
	_paint_wins(ci, t)
	_paint_headline(ci)


func _paint_sky_bands(ci: Control) -> void:
	# Dusk over Cloudsdale: violet at the top to a warm rose at the foot, in soft bands.
	var bands := 12
	for i: int in bands:
		var f: float = float(i) / float(bands)
		ci.draw_rect(Rect2(0.0, BOARD.size.y * f, BOARD.size.x, BOARD.size.y / float(bands) + 1.0),
			Color(0.16, 0.10, 0.34).lerp(Color(0.46, 0.20, 0.44), f))


## The moving sky over the still bands: twinkling stars and drifting clouds.
func _paint_sky(ci: Control, t: float) -> void:
	# Faint stars and far clouds drifting behind the pegs.
	for s: int in 30:
		var sx: float = 16.0 + fposmod(float(s) * 173.3, BOARD.size.x - 32.0)
		var sy: float = 14.0 + fposmod(float(s) * 89.7, 300.0)
		var tw: float = 0.4 + 0.6 * absf(sin(t * (0.8 + float(s % 4) * 0.3) + float(s)))
		ci.draw_circle(Vector2(sx, sy), 1.0 + float(s % 3) * 0.5, Color(1, 1, 0.95, 0.5 * tw))
	for c: int in 5:
		var cx: float = fposmod(float(c) * 190.0 + t * (6.0 + float(c)), BOARD.size.x + 200.0) - 100.0
		var cy: float = 70.0 + float(c) * 92.0
		_cloud(ci, Vector2(cx, cy), 34.0, Color(1.0, 0.92, 1.0, 0.06))


## A soft cloud: a fat middle puff, two side puffs, a flat underside.
static func _cloud(ci: CanvasItem, at: Vector2, r: float, colour: Color) -> void:
	ci.draw_circle(at + Vector2(-r * 0.7, r * 0.15), r * 0.62, colour)
	ci.draw_circle(at + Vector2(r * 0.7, r * 0.15), r * 0.62, colour)
	ci.draw_circle(at, r * 0.82, colour)
	ci.draw_rect(Rect2(at + Vector2(-r * 0.7, 0.0), Vector2(r * 1.4, r * 0.76)), colour)


func _paint_pegs(ci: Control, t: float, moving: bool) -> void:
	if not moving:
		for r: int in CloudDropScript.ROWS:
			for j: int in range(-1, r + 2):
				var q: Vector2 = peg_point(r, float(j))
				if q.x >= 18.0 and q.x <= BOARD.size.x - 18.0:
					_peg(ci, q, 0.0, 0.0)
		return
	for key: Variant in _touched.keys():
		var since: float = float(_touched[key])
		if since >= 0.35:
			continue
		var rj := String(key).split(":")
		var q: Vector2 = peg_point(int(rj[0]), float(rj[1]))
		_peg(ci, q, sin(PI * since / 0.35) * 0.18, 1.0 - since / 0.35)


## ONE CLOUD PEG: a little puff with a lilac shadow under it and a white top, squashed for a
## moment when a coin bounces off it and lit gold while it remembers the touch.
static func _peg(ci: CanvasItem, at: Vector2, squash: float, glow: float) -> void:
	var sx: float = 1.0 + squash
	var sy: float = 1.0 - squash
	if glow > 0.0:
		ci.draw_circle(at, PEG_R * 2.0, Color(1.0, 0.86, 0.45, 0.35 * glow))
	ci.draw_colored_polygon(PaintScript.ellipse_points(at + Vector2(0.0, 3.0), PEG_R * 1.25 * sx,
		PEG_R * 0.7 * sy), Color(0.52, 0.42, 0.78, 0.9))
	var white := Color(1.0, 0.98, 1.0).lerp(Color(1.0, 0.92, 0.62), glow * 0.6)
	ci.draw_circle(at + Vector2(-PEG_R * 0.62 * sx, 1.5), PEG_R * 0.55, white)
	ci.draw_circle(at + Vector2(PEG_R * 0.62 * sx, 1.5), PEG_R * 0.55, white)
	ci.draw_circle(at + Vector2(-PEG_R * 0.22 * sx, -PEG_R * 0.25 * sy), PEG_R * 0.6, white)
	ci.draw_circle(at + Vector2(PEG_R * 0.3 * sx, -PEG_R * 0.12 * sy), PEG_R * 0.52, white)
	ci.draw_colored_polygon(PaintScript.ellipse_points(at + Vector2(0.0, 2.0), PEG_R * 0.9 * sx,
		PEG_R * 0.45 * sy), white)
	ci.draw_circle(at + Vector2(-PEG_R * 0.3, -PEG_R * 0.35), PEG_R * 0.22, Color(1, 1, 1, 0.9))


func _paint_chute(ci: Control, t: float, moving: bool) -> void:
	var top := Vector2(MID_X, CHUTE_Y)
	if moving:
		if can_drop() and in_flight() == 0:
			var w: Vector2 = top + Vector2(0.0, -24.0 + sin(t * 3.0) * 2.0)
			PaintScript.draw_bit(ci, Rect2(w - Vector2(BALL_R, BALL_R), Vector2(BALL_R, BALL_R) * 2.0))
		return
	ci.draw_colored_polygon(PackedVector2Array([top + Vector2(-40.0, -40.0),
		top + Vector2(40.0, -40.0), top + Vector2(16.0, 4.0), top + Vector2(-16.0, 4.0)]),
		PaintScript.GOLD_DIM)
	ci.draw_colored_polygon(PackedVector2Array([top + Vector2(-34.0, -40.0),
		top + Vector2(34.0, -40.0), top + Vector2(12.0, 0.0), top + Vector2(-12.0, 0.0)]),
		PaintScript.GOLD)
	ci.draw_rect(Rect2(top + Vector2(-46.0, -48.0), Vector2(92.0, 10.0)), PaintScript.GOLD_DIM)


func _paint_buckets(ci: Control, t: float, moving: bool) -> void:
	var font: Font = MenuStyleScript.numeral_font()
	for k: int in CloudDropScript.bucket_count():
		var box: Rect2 = bucket_rect(k)
		var colour: Color = heat(k)
		var lit := 0.0
		if _flash.has(k):
			var since: float = float(_flash[k])
			if since < AFTER_SECONDS:
				lit = (1.0 - since / AFTER_SECONDS) * (0.6 + 0.4 * absf(sin(since * 14.0)))
		# The still layer holds every bucket at rest; the moving one only a lit bucket, over it.
		if moving == (lit <= 0.0):
			continue
		if moving:
			# Cover the resting bucket under the dropped, lit one.
			ci.draw_rect(Rect2(box.position - Vector2(2, 2), box.size + Vector2(4, 12)),
				Color(0.42, 0.19, 0.43))
		var drop_y: float = 6.0 * lit
		var body := Rect2(box.position + Vector2(0.0, drop_y), box.size)
		PaintScript.rounded(ci, Rect2(body.position + Vector2(0.0, 4.0), body.size), 8.0,
			Color(0, 0, 0, 0.35), Color(0, 0, 0, 0), 0.0)
		PaintScript.rounded(ci, body, 8.0, colour.lerp(Color.WHITE, 0.45 * lit),
			colour.darkened(0.35).lerp(PaintScript.GOLD, lit), 2.0 + 2.0 * lit)
		PaintScript.rounded(ci, Rect2(body.position + Vector2(4.0, 3.0), Vector2(body.size.x - 8.0,
			body.size.y * 0.34)), 6.0, Color(1, 1, 1, 0.18), Color(0, 0, 0, 0), 0.0)
		var m: float = CloudDropScript.multiplier(k)
		var ink := Color.WHITE if colour.get_luminance() < 0.6 else PaintScript.CARD_INK
		PaintScript.label(ci, font, body.grow(-3.0), _mult_text(m), 22 if m < 10.0 else 24, ink)
	if moving:
		if pot > 0:
			paint_pot(ci, Rect2(BOARD.end.x - 184.0, 12.0, 168.0, 56.0))
		return
	# The edge, printed small along the foot of the board.
	PaintScript.label(ci, font, Rect2(16.0, BOARD.size.y - 34.0, BOARD.size.x - 32.0, 26.0),
		_edge_text(), 16, Color(1, 1, 1, 0.5), HORIZONTAL_ALIGNMENT_RIGHT)
	# The odds under the buckets, as a row of dots: how many drops in 4096 land there.
	PaintScript.label(ci, font, Rect2(16.0, BOARD.size.y - 34.0, 420.0, 26.0),
		"edges: the jackpot too, 1 drop in 2048", 16, Color(1, 1, 1, 0.5), HORIZONTAL_ALIGNMENT_LEFT)


func _paint_ball(ci: Control, b: Dictionary, t: float) -> void:
	var bt: float = minf(float(b["t"]), total_seconds())
	var p: Vector2 = ball_point(b["path"], bt)
	if not bool(b["landed"]):
		# A short sparkle trail behind the coin.
		for k: int in 5:
			var back: float = maxf(0.0, bt - 0.03 * float(k + 1))
			var q: Vector2 = ball_point(b["path"], back)
			ci.draw_circle(q, BALL_R * (0.7 - 0.11 * float(k)), Color(1.0, 0.88, 0.46, 0.22 - 0.04 * float(k)))
	ci.draw_circle(p + Vector2(2.0, 4.0), BALL_R, Color(0, 0, 0, 0.3))
	ci.draw_circle(p, BALL_R + 2.0, Color(0.55, 0.32, 0.08))
	PaintScript.draw_bit(ci, Rect2(p - Vector2(BALL_R, BALL_R), Vector2(BALL_R, BALL_R) * 2.0))
	ci.draw_circle(p + Vector2(-BALL_R * 0.35, -BALL_R * 0.4), BALL_R * 0.22, Color(1, 1, 1, 0.8))
	# Once paid, what it won floats up out of its bucket.
	if bool(b["landed"]) and int(b["won"]) >= 0:
		var since: float = float(b["t"]) - total_seconds()
		var k: float = clampf(since / AFTER_SECONDS, 0.0, 1.0)
		var at: Vector2 = bucket_rect(int(b["bucket"])).get_center() + Vector2(0.0, -46.0 - 60.0 * k)
		at.x = clampf(at.x, 74.0, BOARD.size.x - 74.0)
		var won: int = int(b["won"])
		var colour: Color = PaintScript.GOLD if won >= int(b["stake"]) else Color(0.9, 0.85, 1.0)
		var box := Rect2(at - Vector2(60.0, 18.0), Vector2(120.0, 36.0))
		PaintScript.label(ci, MenuStyleScript.numeral_font(), box.grow(1.5), "+%d" % won, 30,
			Color(0, 0, 0, 0.6 * (1.0 - k)))
		PaintScript.label(ci, MenuStyleScript.numeral_font(), box, "+%d" % won, 30,
			Color(colour, 1.0 - k * k))


## A BIG WIN LIGHTS THE BOARD: gold rays out of the bucket and rainbow confetti falling.
func purse_rect() -> Rect2:
	return PURSE


func _paint_wins(ci: Control, t: float) -> void:
	for k: Variant in _flash.keys():
		var since: float = float(_flash[k])
		if since >= AFTER_SECONDS or CloudDropScript.multiplier(int(k)) < 8.0:
			continue
		var f: float = since / AFTER_SECONDS
		for c: int in 36:
			var x0: float = fposmod(float(c) * 97.0 + float(int(k)) * 13.0, BOARD.size.x)
			var y: float = -20.0 + since * (260.0 + float(c % 5) * 40.0) - fposmod(float(c) * 53.0, 120.0)
			var x: float = x0 + sin(since * 4.0 + float(c)) * 14.0
			var spin: float = since * 6.0 + float(c)
			var d := Vector2(cos(spin), sin(spin)) * 5.0
			ci.draw_line(Vector2(x, y) - d, Vector2(x, y) + d,
				Color(PaintScript.RAINBOW_BANDS[c % PaintScript.RAINBOW_BANDS.size()], 1.0 - f * f), 4.0, true)


func _paint_headline(ci: Control) -> void:
	var head: String = headline()
	var colour: Color = PaintScript.GOLD
	if _last_bucket >= 0 and head.begins_with(_mult_text(CloudDropScript.multiplier(_last_bucket))):
		colour = heat(_last_bucket).lightened(0.35)
	# Top left, clear of the chute in the middle.
	var box := Rect2(18.0, 8.0, 300.0, 40.0)
	PaintScript.label(ci, MenuStyleScript.title_font(), Rect2(box.position + Vector2(2.0, 3.0), box.size),
		head, 26, Color(0, 0, 0, 0.5), HORIZONTAL_ALIGNMENT_LEFT)
	PaintScript.label(ci, MenuStyleScript.title_font(), box, head, 26, colour, HORIZONTAL_ALIGNMENT_LEFT)


func _paint_column(ci: Control, t: float, title_font: Font, numeral_font: Font) -> void:
	# The purse.
	PaintScript.rounded(ci, PURSE, 20.0, Color(0.0, 0.0, 0.0, 0.35), Color(PaintScript.GOLD, 0.5), 2.0)
	PaintScript.draw_bit(ci, Rect2(PURSE.position + Vector2(14.0, 12.0), Vector2(32.0, 32.0)))
	PaintScript.label(ci, numeral_font, Rect2(PURSE.position + Vector2(56.0, 4.0),
		PURSE.size - Vector2(70.0, 8.0)), "%d" % (_purse() - held_back()), 30, PaintScript.GOLD,
		HORIZONTAL_ALIGNMENT_LEFT)
	# The last drops, newest first, each in its bucket's colour.
	PaintScript.label(ci, title_font, Rect2(HISTORY.position, Vector2(COLUMN_W, 22.0)),
		"Last drops", 18, MenuStyleScript.COLOR_DIM, HORIZONTAL_ALIGNMENT_LEFT)
	for i: int in HISTORY_MAX:
		var pill := Rect2(HISTORY.position + Vector2(float(i % 4) * 86.0, 26.0 + float(i / 4) * 30.0),
			Vector2(80.0, 26.0))
		if i >= _history.size():
			PaintScript.rounded(ci, pill, 13.0, Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.12), 1.0)
			continue
		var tint: Color = heat(_history[i])
		PaintScript.rounded(ci, pill, 13.0, tint, PaintScript.GOLD if i == 0 else tint.darkened(0.3),
			2.0 if i == 0 else 1.0)
		PaintScript.label(ci, numeral_font, pill.grow(-3.0),
			_mult_text(CloudDropScript.multiplier(_history[i])), 17,
			Color.WHITE if tint.get_luminance() < 0.6 else PaintScript.CARD_INK)
	# The stake.
	PaintScript.label(ci, title_font, Rect2(COLUMN_X, STAKE_Y - CHIP_RADIUS - 40.0, COLUMN_W, 28.0),
		"Stake", 22, MenuStyleScript.COLOR_TITLE, HORIZONTAL_ALIGNMENT_LEFT)
	for i: int in STAKES.size():
		var box: Rect2 = chip_rect(i)
		var usable: bool = STAKES[i] <= _purse()
		var chosen: bool = i == _chip
		var centre: Vector2 = box.get_center() - Vector2(0.0, 6.0 if chosen else 0.0)
		var colour: Color = PaintScript.CHIP_COLORS[i] if usable else Color(0.30, 0.28, 0.32)
		if chosen:
			ci.draw_arc(centre, CHIP_RADIUS + 7.0, 0.0, TAU, 48,
				Color(PaintScript.GOLD, 0.75 + 0.25 * sin(t * 4.0)), 4.0, true)
		PaintScript.chip(ci, centre, CHIP_RADIUS, colour, true)
		PaintScript.label(ci, numeral_font, Rect2(centre - Vector2(CHIP_RADIUS * 0.66, 14.0),
			Vector2(CHIP_RADIUS * 1.32, 28.0)), str(STAKES[i]), 22,
			Color.WHITE if i == 2 or not usable else PaintScript.CARD_INK)
	# What the edges pay at this stake, or what the last coin won.
	var won_now: bool = _last_won >= 0
	PaintScript.rounded(ci, PAYS, 18.0, Color(0.0, 0.0, 0.0, 0.32),
		PaintScript.GOLD if won_now else PaintScript.GOLD_DIM, 3.0 if won_now else 2.0)
	var caption: String = "Edges pay"
	var amount_text: String = "%d" % CloudDropScript.payout(chip_value(), 0)
	var amount_colour: Color = PaintScript.GOLD
	if won_now:
		caption = "You won"
		amount_text = "%d" % maxi(0, _last_won - held_back())
		amount_colour = Color(0.55, 0.95, 0.55) if _last_won >= _last_stake else Color(0.85, 0.80, 0.95)
	PaintScript.label(ci, title_font, Rect2(PAYS.position + Vector2(18.0, 10.0), Vector2(COLUMN_W - 36.0, 28.0)),
		caption, 20, MenuStyleScript.COLOR_DIM, HORIZONTAL_ALIGNMENT_LEFT)
	PaintScript.draw_bit(ci, Rect2(PAYS.position + Vector2(22.0, 62.0), Vector2(44.0, 44.0)))
	PaintScript.label(ci, numeral_font, Rect2(PAYS.position + Vector2(78.0, 44.0),
		Vector2(COLUMN_W - 96.0, 84.0)), amount_text, 68, amount_colour, HORIZONTAL_ALIGNMENT_LEFT)
	# The one button.
	var enabled: bool = can_drop()
	var fill := Color(0.95, 0.62, 0.18)
	if enabled:
		fill = fill.lerp(Color(1.0, 0.78, 0.36), 0.12 + 0.12 * sin(t * 4.0))
	PaintScript.button(ci, GO, go_caption(), fill, enabled, is_lit(&"go"))
