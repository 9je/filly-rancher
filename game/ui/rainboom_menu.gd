class_name RainboomMenu
extends "res://ui/casino_table.gd"
## RAINBOOM, the Palace's crash game (plan 2026-12-08 C3). A pegasus climbs a night sky on a
## rainbow trail while the multiplier in the middle of the screen rises from 1.00x; at a point
## the house drew before she left the ground she breaks the sound barrier in a Sonic Rainboom,
## and the round is over. Cash Out before that and the stake comes back times the multiplier.
##
## ONE BIG BUTTON. Launch when she is on the ground, Cash Out while she climbs (with what it
## pays on it), nothing while the boom clears. The stake chips sit above it, the purse and the
## last few booms at the top of the column. The sky shows the rest: the curve she flew, the
## multiplier lines she passed, the boom.
##
## NOTHING HERE ROLLS AND NOTHING HERE SETTLES. ranch.gd's play_rainboom() takes the stake and
## draws the crash point (systems/rainboom.gd), then TELLS this menu with show_launch() where
## she booms, so the climb can stop there. Cash Out sends the multiplier on the board to
## ranch.gd, whose cash_out_rainboom() checks it against the crash itself and pays; the menu
## only draws what it is told back (show_cash_out()). test_casino_paint.gd forbids a generator
## anywhere under game/ui/; the stars and feathers here are functions of their index.

const RainboomScript := preload("res://systems/rainboom.gd")

const TITLE := "Rainboom"

enum Phase { IDLE, LIFTOFF, FLYING, BOOM }

## Seconds on the pad before the climb starts (the countdown hop), and how long the boom
## holds the screen before Launch is offered again.
const LIFTOFF_SECONDS := 0.9
const BOOM_SECONDS := 2.4
const HISTORY_MAX := 8

# --- the stage, in stage local pixels ---------------------------------------------------------
const STAGE_HEIGHT := 640.0
const SKY := Rect2(0.0, 0.0, 760.0, 640.0)
## Where the flight is plotted inside the sky; the left margin carries the multiplier lines'
## labels.
const PLOT := Rect2(78.0, 196.0, 620.0, 380.0)
const COLUMN_X := 780.0
const COLUMN_W := 340.0
const PURSE := Rect2(780.0, 0.0, 340.0, 56.0)
const HISTORY := Rect2(780.0, 70.0, 340.0, 84.0)
const STAKE_Y := 232.0
const CHIP_RADIUS := 36.0
const CHIP_PITCH := 112.0
const PAYS := Rect2(780.0, 296.0, 340.0, 150.0)
const GO := Rect2(780.0, 500.0, 340.0, 120.0)
## The multiplier, big, in the middle of the sky.
const BIG := Rect2(80.0, 26.0, 600.0, 118.0)

signal launch_requested(stake: int)
signal cash_out_requested(at: float)
## She boomed with the stake still on board (the ranch settles the round as lost).
signal crash_seen()
## The menu closed while she was still on the pad (the ranch hands the stake back).
signal round_abandoned()

var _chip := 1
var _phase: int = Phase.IDLE
var _crash := 0.0
var _round_stake := 0
var _flight_t := 0.0
var _pad_t := 0.0
var _boom_t := 0.0
var _m := 1.0
var _cashed_at := 0.0
var _won := 0
var _history: Array[float] = []
## Set while a round has been flown at least once, so the sky keeps the last curve on show.
var _has_flown := false


## THE SKY IS ITS OWN CLIPPED LAYER on the stage, so the boom's rings and the clouds stop at
## its frame instead of spilling over the column.
var _sky: Control = null


func _ready() -> void:
	super._ready()
	if _stage != null:
		_sky = Control.new()
		_sky.name = "Sky"
		_sky.clip_contents = true
		_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sky.position = SKY.position
		_sky.size = SKY.size
		_sky.draw.connect(func() -> void: _paint_sky_layer(_sky))
		_stage.add_child(_sky)


## Redraw the stage and the sky now (the renders call it with the clock stopped).
func redraw() -> void:
	if _stage != null:
		_stage.queue_redraw()
	if _sky != null:
		_sky.queue_redraw()


func title_text() -> String:
	return TITLE


func stage_size() -> Vector2:
	return Vector2(STAGE_WIDTH, STAGE_HEIGHT)


func initial_focus() -> StringName:
	return &"go"


func animating() -> bool:
	return _phase == Phase.LIFTOFF or _phase == Phase.FLYING


func _purse() -> int:
	return int(chips_provider.call()) if chips_provider.is_valid() else 0


func phase() -> int:
	return _phase


func multiplier() -> float:
	return _m


## The multiplier the board shows, to the cent, rounded down: what a cash out asks for.
func board_multiplier() -> float:
	return floorf(_m * 100.0 + 1e-6) / 100.0


func cashed_at() -> float:
	return _cashed_at


func history() -> Array[float]:
	return _history.duplicate()


func chip_value() -> int:
	return STAKES[clampi(_chip, 0, STAKES.size() - 1)]


func set_chip(index: int) -> bool:
	if animating() or index < 0 or index >= STAKES.size() or STAKES[index] > _purse():
		return false
	_chip = index
	if _stage != null:
		_stage.queue_redraw()
	return true


func open() -> bool:
	if not super.open():
		return false
	if chip_value() > _purse():
		_chip = 0
	return true


## LEAVING MID ROUND NEVER COSTS HER MORE THAN STAYING. Still on the pad: the round is called
## off and the ranch hands the stake back. Climbing: she cashes out at the board's multiplier
## on the way out, exactly as if she had pressed the button.
func close() -> void:
	if _open:
		if _phase == Phase.LIFTOFF:
			round_abandoned.emit()
			_phase = Phase.IDLE
		elif _phase == Phase.FLYING and _cashed_at <= 0.0:
			if not cash_out():
				round_abandoned.emit()
			_phase = Phase.IDLE
	super.close()


# --- the round ---------------------------------------------------------------------------------

func can_launch() -> bool:
	return (_phase == Phase.IDLE or (_phase == Phase.BOOM and _boom_t >= BOOM_SECONDS * 0.5)) \
		and chip_value() <= _purse() and _purse() > 0


func can_cash_out() -> bool:
	return _phase == Phase.FLYING and _cashed_at <= 0.0 and board_multiplier() > RainboomScript.START


func launch() -> bool:
	if not can_launch():
		return false
	MenuStyleScript.tick_confirm()
	_sound_call(&"play", [&"chip_clink"])
	launch_requested.emit(chip_value())
	return true


func cash_out() -> bool:
	if not can_cash_out():
		return false
	MenuStyleScript.tick_confirm()
	cash_out_requested.emit(board_multiplier())
	return true


## TOLD, NEVER ASKED: the ranch has taken `stake` and drawn `crash`. She hops on the pad, then
## climbs until the board reaches it.
func show_launch(crash: float, stake: int) -> void:
	_crash = maxf(RainboomScript.START, crash)
	_round_stake = stake
	_flight_t = 0.0
	_pad_t = 0.0
	_boom_t = 0.0
	_m = 1.0
	_cashed_at = 0.0
	_won = 0
	_phase = Phase.LIFTOFF
	_has_flown = true
	_sound_call(&"play", [&"wheel_ratchet"])
	refresh()


## The ranch paid a cash out: she keeps flying (and the crowd finds out where she would have
## boomed), the button says what it paid.
func show_cash_out(at: float, won: int) -> void:
	_cashed_at = at
	_won = won
	_sound_call(&"play", [&"slots_win"])
	refresh()


func _process(delta: float) -> void:
	super(delta)
	advance(delta)
	if _sky != null:
		_sky.queue_redraw()


## Run the round's clock forward `dt` seconds. _process() calls it every frame; renders and
## tests call it to put the climb exactly where they want it.
func advance(dt: float) -> void:
	match _phase:
		Phase.LIFTOFF:
			_pad_t += dt
			if _pad_t >= LIFTOFF_SECONDS:
				_phase = Phase.FLYING
				if _crash <= RainboomScript.START:
					_boom()
		Phase.FLYING:
			_flight_t += dt
			_m = RainboomScript.multiplier_at(_flight_t)
			if _m >= _crash:
				_m = _crash
				_boom()
		Phase.BOOM:
			_boom_t += dt
			if _boom_t >= BOOM_SECONDS:
				_phase = Phase.IDLE
				refresh()


func _boom() -> void:
	_phase = Phase.BOOM
	_boom_t = 0.0
	_history.push_front(_crash)
	while _history.size() > HISTORY_MAX:
		_history.pop_back()
	_sound_call(&"play", [&"race_cheer"] if _cashed_at > 0.0 else [&"wheel_settle"])
	if _cashed_at <= 0.0:
		crash_seen.emit()
	refresh()


## What a cash out right now would pay, stake included.
func live_payout() -> int:
	var stake: int = _round_stake if animating() or _phase == Phase.BOOM else chip_value()
	return roundi(float(stake) * board_multiplier())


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
			"enabled": not animating() and STAKES[i] <= _purse()})
	out.append({"id": &"go", "rect": GO, "enabled": can_launch() or can_cash_out()})
	return out


func activate(id: StringName) -> bool:
	var name: String = String(id)
	if name.begins_with("chip:"):
		var ok: bool = set_chip(int(name.substr(5)))
		if ok:
			MenuStyleScript.tick_confirm()
		return ok
	if id == &"go":
		return cash_out() if _phase == Phase.FLYING else launch()
	return false


func go_caption() -> String:
	match _phase:
		Phase.LIFTOFF:
			return "Hold on..."
		Phase.FLYING:
			if _cashed_at > 0.0:
				return "Cashed out +%d" % _won
			return "Cash out %d" % live_payout()
	return "Launch %d" % chip_value()


func headline() -> String:
	match _phase:
		Phase.FLYING:
			if _cashed_at > 0.0:
				return "Safe at %.2fx" % _cashed_at
			return "Cash out before she booms!"
		Phase.LIFTOFF:
			return "Three, two, one..."
		Phase.BOOM:
			if _cashed_at > 0.0:
				return "You got out at %.2fx!" % _cashed_at
			return "SONIC RAINBOOM!"
	return "Cash out before she booms"


## Every word this screen draws, for the dash sweep.
func drawn_lines() -> Array[String]:
	return [title_text(), headline(), go_caption(), "Stake", "Last booms", "Cash out pays",
		"You won", "Lost in the boom",
		_edge_text(), "%.2fx" % _m]


func _edge_text() -> String:
	return "the house keeps %.1f of every 100" % (RainboomScript.house_edge() * 100.0)


# --- the sky -------------------------------------------------------------------------------------

## The span the plot shows: at least eight seconds and 2x, growing ahead of her.
func _view_t() -> float:
	return maxf(8.0, _flight_t * 1.18)


## The top of the plot, as a multiplier: at least 2x, kept ahead of her. LINEAR in the
## multiplier, so the climb bends upward the way a crash curve does (a log axis would draw the
## exponential as a straight ramp).
func _view_m() -> float:
	return maxf(2.0, _m * 1.25)


func plot_point(t: float, m: float) -> Vector2:
	var x: float = PLOT.position.x + PLOT.size.x * clampf(t / _view_t(), 0.0, 1.0)
	var y: float = PLOT.end.y - PLOT.size.y * clampf((maxf(1.0, m) - 1.0) / (_view_m() - 1.0),
		0.0, 1.0)
	return Vector2(x, y)


## Where she is on the screen right now.
func pony_point() -> Vector2:
	if _phase == Phase.LIFTOFF or (_phase == Phase.IDLE and not _has_flown):
		var hop: float = absf(sin(_pad_t * 9.0)) * 10.0 if _phase == Phase.LIFTOFF else 0.0
		return plot_point(0.0, 1.0) + Vector2(0.0, -hop)
	return plot_point(_flight_t, _m)


func paint(ci: Control) -> void:
	var t: float = anim_time()
	var title_font: Font = MenuStyleScript.title_font()
	var numeral_font: Font = MenuStyleScript.numeral_font()
	# The sky's frame and fill sit on the stage; everything inside it is the clipped layer.
	PaintScript.rounded(ci, SKY.grow(3.0), 6.0, Color(0, 0, 0, 0), PaintScript.GOLD_DIM, 3.0)
	if _sky == null:
		_paint_sky_layer(ci)
	_paint_column(ci, t, title_font, numeral_font)
	paint_focus(ci)


func _paint_sky_layer(ci: Control) -> void:
	var t: float = anim_time()
	_paint_sky(ci, t)
	_paint_flight(ci, t)
	_paint_big(ci, t, MenuStyleScript.title_font(), MenuStyleScript.numeral_font())


func _paint_sky(ci: Control, t: float) -> void:
	# Night at the top to dusk plum at the foot, in bands.
	ci.draw_rect(SKY, Color(0.07, 0.06, 0.20))
	var bands := 10
	for i: int in bands:
		var f: float = float(i) / float(bands)
		var band := Rect2(SKY.position.x, SKY.position.y + SKY.size.y * f,
			SKY.size.x, SKY.size.y / float(bands) + 1.0)
		ci.draw_rect(band, Color(0.07, 0.06, 0.20).lerp(Color(0.34, 0.12, 0.36), f * f))
	# Stars, twinkling; the higher she is, the more of them.
	var climb: float = log(maxf(1.0, _m))
	for s: int in 46:
		var sx: float = SKY.position.x + 20.0 + fposmod(float(s) * 151.7, SKY.size.x - 40.0)
		var sy: float = SKY.position.y + 24.0 + fposmod(float(s) * 97.3 + climb * 60.0 * float(s % 3),
			SKY.size.y * 0.8)
		var tw: float = 0.45 + 0.55 * absf(sin(t * (1.0 + float(s % 5) * 0.4) + float(s)))
		ci.draw_circle(Vector2(sx, sy), 1.2 + float(s % 3) * 0.6, Color(1.0, 1.0, 0.95, 0.75 * tw))
	# Clouds along the foot, sinking out of the frame as she climbs.
	var sink: float = minf(climb * 70.0, 120.0)
	for c: int in 7:
		var cx: float = SKY.position.x + 40.0 + float(c) * 115.0 + sin(t * 0.3 + float(c)) * 8.0
		var cy: float = SKY.end.y - 18.0 + sink + float(c % 2) * 10.0
		for puff: int in 3:
			ci.draw_circle(Vector2(cx + float(puff) * 26.0 - 26.0, cy - float(puff % 2) * 12.0),
				30.0 - float(puff % 2) * 6.0, Color(0.96, 0.90, 1.0, 0.16))
	# The multiplier lines she passes, labelled on the left.
	var font: Font = MenuStyleScript.numeral_font()
	var last_y := INF
	for line: float in [1.5, 2.0, 3.0, 5.0, 10.0, 20.0, 50.0, 100.0]:
		if line > _view_m():
			break
		var y: float = plot_point(0.0, line).y
		if last_y - y < 34.0:
			continue
		last_y = y
		var x := PLOT.position.x
		while x < PLOT.end.x:
			ci.draw_line(Vector2(x, y), Vector2(minf(x + 12.0, PLOT.end.x), y),
				Color(1.0, 1.0, 1.0, 0.16), 2.0)
			x += 22.0
		PaintScript.label(ci, font, Rect2(SKY.position.x + 8.0, y - 14.0, 64.0, 28.0),
			("%dx" % int(line)) if line >= 2.0 else "%.1fx" % line, 20, Color(1.0, 1.0, 1.0, 0.55),
			HORIZONTAL_ALIGNMENT_RIGHT)
	# The launch pad: a gold cloud stand at the foot of the plot.
	var pad: Vector2 = plot_point(0.0, 1.0)
	PaintScript.ellipse(ci, pad + Vector2(0.0, 26.0), 46.0, 12.0, Color(0.98, 0.86, 0.45, 0.85),
		PaintScript.GOLD_DIM)
	PaintScript.label(ci, MenuStyleScript.numeral_font(), Rect2(SKY.position.x + 8.0,
		SKY.end.y - 34.0, SKY.size.x - 24.0, 28.0), _edge_text(), 16, Color(1, 1, 1, 0.45),
		HORIZONTAL_ALIGNMENT_RIGHT)


func _paint_flight(ci: Control, t: float) -> void:
	var flown: bool = _phase == Phase.FLYING or _phase == Phase.BOOM \
		or (_phase == Phase.IDLE and _has_flown)
	var tip: Vector2 = pony_point()
	if flown and _flight_t > 0.0:
		# THE RAINBOW TRAIL along the curve she flew, six bands, the newest end brightest.
		var samples := 48
		for k: int in PaintScript.RAINBOW_BANDS.size():
			var pts := PackedVector2Array()
			for i: int in samples + 1:
				var ft: float = _flight_t * float(i) / float(samples)
				var p: Vector2 = plot_point(ft, minf(_m, RainboomScript.multiplier_at(ft)))
				pts.append(p + Vector2(0.0, (float(k) - 2.5) * 5.2))
			var fade: float = 1.0 if _phase != Phase.IDLE else 0.35
			ci.draw_polyline(pts, Color(PaintScript.RAINBOW_BANDS[k], 0.92 * fade), 5.6, true)
	# WHERE SHE GOT OFF: a gold pin on the trail at the cash out, with its multiplier.
	if _cashed_at > 0.0 and flown:
		var pin: Vector2 = plot_point(RainboomScript.time_to(_cashed_at), _cashed_at)
		ci.draw_circle(pin, 11.0, Color(0.0, 0.0, 0.0, 0.35))
		ci.draw_circle(pin, 9.0, PaintScript.GOLD)
		ci.draw_arc(pin, 9.0, 0.0, TAU, 24, Color.WHITE, 2.0, true)
		var tag := Rect2(pin + Vector2(-44.0, 14.0), Vector2(88.0, 30.0))
		PaintScript.rounded(ci, tag, 15.0, Color(0.32, 0.72, 0.40), Color.WHITE, 2.0)
		PaintScript.label(ci, MenuStyleScript.numeral_font(), tag.grow(-3.0), "%.2fx" % _cashed_at,
			18, Color.WHITE)
	var dir := Vector2(1.0, 0.0)
	if flown and _flight_t > 0.2:
		var behind: Vector2 = plot_point(maxf(0.0, _flight_t - 0.4),
			RainboomScript.multiplier_at(maxf(0.0, _flight_t - 0.4)))
		if tip.distance_to(behind) > 1.0:
			dir = (tip - behind).normalized()
	if _phase == Phase.BOOM:
		_paint_boom(ci, tip, t)
		return
	var flap: float = sin(t * (14.0 if _phase == Phase.FLYING else 5.0))
	_paint_pony(ci, tip + Vector2(0.0, -8.0), dir.angle(), 1.6, flap, t)


## THE SONIC RAINBOOM: a white flash, six rainbow rings racing out from where she was, light
## streaks, and her feathers drifting down. She is not on the screen any more.
func _paint_boom(ci: Control, at: Vector2, t: float) -> void:
	var k: float = clampf(_boom_t / BOOM_SECONDS, 0.0, 1.0)
	var grow: float = 1.0 - pow(1.0 - k, 3.0)
	for g: int in 4:
		ci.draw_circle(at, (30.0 + 90.0 * grow) * (1.0 - 0.2 * float(g)),
			Color(1.0, 0.98, 0.9, 0.28 * (1.0 - k) * (1.0 - k)))
	for r: int in PaintScript.RAINBOW_BANDS.size():
		var radius: float = 40.0 + 380.0 * grow - float(r) * 16.0
		if radius <= 4.0:
			continue
		ci.draw_arc(at, radius, 0.0, TAU, 72, Color(PaintScript.RAINBOW_BANDS[r], 0.95 * (1.0 - k)),
			14.0, true)
	for s: int in 18:
		var a: float = TAU * float(s) / 18.0 + 0.2
		var inner: float = 30.0 + 160.0 * grow
		var outer: float = inner + 60.0 + 40.0 * float(s % 3)
		ci.draw_line(at + Vector2(cos(a), sin(a)) * inner, at + Vector2(cos(a), sin(a)) * outer,
			Color(1.0, 0.97, 0.85, 0.8 * (1.0 - k)), 3.0, true)
	for f: int in 7:
		var drift := Vector2(sin(t * 2.0 + float(f)) * 16.0 + float(f - 3) * 34.0 * (0.4 + grow),
			_boom_t * (50.0 + float(f % 3) * 24.0) + absf(float(f - 3)) * 10.0)
		var feather: Vector2 = at + drift
		var spin: float = t * 3.0 + float(f) * 0.9
		var along := Vector2(cos(spin), sin(spin) * 0.5) * 12.0
		ci.draw_line(feather - along, feather + along, Color(0.56, 0.84, 0.97, 1.0 - k), 7.0, true)
		ci.draw_line(feather - along, feather + along, Color(0.85, 0.95, 1.0, 1.0 - k), 2.0, true)


## HER: a sky blue pegasus in a flying pose, rainbow mane and tail streaming, her wing beating,
## facing +x in her own frame and turned to fly along `angle`.
func _paint_pony(ci: Control, at: Vector2, angle: float, scale: float, flap: float,
		t: float) -> void:
	ci.draw_set_transform(at, angle, Vector2(scale, scale))
	var coat := Color(0.56, 0.84, 0.97)
	var coat_dark := Color(0.38, 0.66, 0.84)
	var coat_light := Color(0.74, 0.92, 1.0)
	var wave: float = sin(t * 10.0)
	# A soft shadow under her, so she reads against the trail.
	ci.draw_colored_polygon(PaintScript.ellipse_points(Vector2(2.0, 5.0), 30.0, 15.0),
		Color(0.0, 0.0, 0.1, 0.25))
	# Her tail: six bands of rainbow streaming back in a wave.
	for k: int in PaintScript.RAINBOW_BANDS.size():
		var y0: float = -7.0 + float(k) * 2.8
		ci.draw_polyline(_bezier(Vector2(-22.0, y0 * 0.5), Vector2(-44.0, y0 - 6.0 + wave * 3.0),
			Vector2(-66.0, y0 * 1.4 + 4.0 - wave * 4.0), 10), PaintScript.RAINBOW_BANDS[k], 3.6, true)
	# The far legs, a shade darker, tucked behind.
	_limb(ci, Vector2(-14.0, 6.0), Vector2(-32.0, 13.0), 6.0, coat_dark)
	_limb(ci, Vector2(14.0, 5.0), Vector2(34.0, 1.0), 6.0, coat_dark)
	# Body and neck.
	ci.draw_colored_polygon(PaintScript.ellipse_points(Vector2.ZERO, 26.0, 12.5), coat)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(12.0, -9.0), Vector2(22.0, -20.0),
		Vector2(32.0, -8.0), Vector2(22.0, 4.0)]), coat)
	# Belly light.
	ci.draw_colored_polygon(PaintScript.ellipse_points(Vector2(-2.0, 4.0), 18.0, 5.0), coat_light)
	# The near legs, reaching forward and trailing back.
	_limb(ci, Vector2(-8.0, 8.0), Vector2(-28.0, 18.0), 6.5, coat)
	_limb(ci, Vector2(16.0, 8.0), Vector2(36.0, 10.0), 6.5, coat)
	# Her mane, streaming off the back of her head in four bands.
	for k: int in 4:
		var c: Color = PaintScript.RAINBOW_BANDS[[0, 2, 3, 4][k]]
		var y1: float = -27.0 + float(k) * 3.4
		ci.draw_polyline(_bezier(Vector2(30.0, y1), Vector2(14.0, y1 - 2.0 + wave * 1.5),
			Vector2(0.0, y1 + 9.0 - wave * 2.5), 8), c, 4.4, true)
	# Head, muzzle, ear.
	ci.draw_circle(Vector2(32.0, -14.0), 13.5, coat)
	ci.draw_colored_polygon(PaintScript.ellipse_points(Vector2(43.0, -9.0), 8.5, 6.5), coat_light)
	ci.draw_circle(Vector2(47.0, -9.5), 1.3, coat_dark)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(23.0, -23.0), Vector2(25.0, -33.0),
		Vector2(32.0, -25.0)]), coat)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(25.0, -25.0), Vector2(25.8, -30.0),
		Vector2(29.0, -25.5)]), Color(0.95, 0.70, 0.80))
	# Her bangs, a rainbow flick over the brow.
	for k: int in 3:
		ci.draw_polyline(_bezier(Vector2(28.0 + float(k) * 2.0, -27.0), Vector2(36.0, -30.0 + float(k) * 2.0),
			Vector2(40.0, -22.0 + float(k) * 1.5), 6), PaintScript.RAINBOW_BANDS[k * 2], 3.0, true)
	# The eye: big, magenta, with a glint.
	ci.draw_colored_polygon(PaintScript.ellipse_points(Vector2(36.0, -15.0), 4.6, 6.0), Color.WHITE)
	ci.draw_circle(Vector2(37.4, -14.4), 3.4, Color(0.80, 0.16, 0.50))
	ci.draw_circle(Vector2(37.8, -14.2), 1.6, Color(0.20, 0.04, 0.14))
	ci.draw_circle(Vector2(38.6, -16.4), 1.3, Color.WHITE)
	# The wing, beating: a curved leading edge and three rounded flight feathers.
	var s: float = 1.0 + 0.28 * flap
	var root := Vector2(6.0, -8.0)
	var pts := PackedVector2Array()
	for q: Vector2 in [Vector2(6.0, -8.0), Vector2(12.0, -20.0), Vector2(8.0, -33.0),
			Vector2(-2.0, -42.0), Vector2(-7.0, -39.0), Vector2(-8.0, -33.0),
			Vector2(-14.0, -34.0), Vector2(-17.0, -29.0), Vector2(-16.0, -24.0),
			Vector2(-22.0, -23.0), Vector2(-23.0, -17.0), Vector2(-16.0, -10.0)]:
		pts.append(root + Vector2(q.x - root.x, (q.y - root.y) * s))
	ci.draw_colored_polygon(pts, coat_light)
	var rim: PackedVector2Array = pts.duplicate()
	rim.append(pts[0])
	ci.draw_polyline(rim, coat_dark, 1.6, true)
	ci.draw_polyline(PackedVector2Array([root + Vector2(0.0, -2.0), root + Vector2(-8.0, -16.0 * s)]),
		coat_dark, 1.4, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A leg: a rounded stroke from `a` to `b`, a hoof at the foot.
static func _limb(ci: CanvasItem, a: Vector2, b: Vector2, width: float, colour: Color) -> void:
	ci.draw_line(a, b, colour, width, true)
	ci.draw_circle(a, width * 0.5, colour)
	ci.draw_circle(b, width * 0.55, colour.darkened(0.25))


## A quadratic curve through three points, as `n` + 1 points.
static func _bezier(p0: Vector2, p1: Vector2, p2: Vector2, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in n + 1:
		var u: float = float(i) / float(n)
		out.append(p0.lerp(p1, u).lerp(p1.lerp(p2, u), u))
	return out


func _paint_big(ci: Control, t: float, title_font: Font, numeral_font: Font) -> void:
	var colour: Color = Color(1.0, 0.98, 0.92)
	if _phase == Phase.BOOM and _cashed_at <= 0.0:
		colour = Color(1.0, 0.36, 0.38)
	elif _cashed_at > 0.0:
		colour = Color(0.55, 0.95, 0.55)
	var pulse: float = 1.0
	if _phase == Phase.FLYING:
		pulse = 1.0 + 0.03 * sin(t * 10.0)
	var box := Rect2(BIG.get_center() - BIG.size * 0.5 * pulse, BIG.size * pulse)
	PaintScript.label(ci, numeral_font, Rect2(box.position + Vector2(3.0, 5.0), box.size),
		"%.2fx" % _m, 104, Color(0.0, 0.0, 0.0, 0.45))
	PaintScript.label(ci, numeral_font, box, "%.2fx" % _m, 104, colour)
	var head: String = headline()
	var head_box := Rect2(BIG.position.x, BIG.end.y - 4.0, BIG.size.x, 40.0)
	var head_colour: Color = PaintScript.GOLD
	if _phase == Phase.BOOM and _cashed_at <= 0.0:
		head_colour = Color(1.0, 0.55, 0.55)
	PaintScript.label(ci, title_font, head_box.grow(1.0), head, 30, Color(0, 0, 0, 0.5))
	PaintScript.label(ci, title_font, head_box, head, 30, head_colour)


func _paint_column(ci: Control, t: float, title_font: Font, numeral_font: Font) -> void:
	# The purse.
	PaintScript.rounded(ci, PURSE, 20.0, Color(0.0, 0.0, 0.0, 0.35), Color(PaintScript.GOLD, 0.5), 2.0)
	PaintScript.draw_bit(ci, Rect2(PURSE.position + Vector2(14.0, 12.0), Vector2(32.0, 32.0)))
	PaintScript.label(ci, numeral_font, Rect2(PURSE.position + Vector2(56.0, 4.0),
		PURSE.size - Vector2(70.0, 8.0)), "%d" % _purse(), 30, PaintScript.GOLD,
		HORIZONTAL_ALIGNMENT_LEFT)
	# The last booms, newest first: red under 2x, gold under 10x, green past it.
	PaintScript.label(ci, MenuStyleScript.title_font(), Rect2(HISTORY.position, Vector2(COLUMN_W, 22.0)),
		"Last booms", 18, MenuStyleScript.COLOR_DIM, HORIZONTAL_ALIGNMENT_LEFT)
	for i: int in HISTORY_MAX:
		var pill := Rect2(HISTORY.position + Vector2(float(i % 4) * 86.0, 26.0 + float(i / 4) * 30.0),
			Vector2(80.0, 26.0))
		if i >= _history.size():
			PaintScript.rounded(ci, pill, 13.0, Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.12), 1.0)
			continue
		var c: float = _history[i]
		var tint: Color = Color(0.85, 0.30, 0.32) if c < 2.0 else (
			Color(0.88, 0.66, 0.22) if c < 10.0 else Color(0.32, 0.72, 0.40))
		PaintScript.rounded(ci, pill, 13.0, tint, PaintScript.GOLD if i == 0 else tint.darkened(0.3),
			2.0 if i == 0 else 1.0)
		PaintScript.label(ci, numeral_font, pill.grow(-3.0), "%.2fx" % c, 17, Color.WHITE)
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
	# What a cash out pays right now.
	var live: bool = _phase == Phase.FLYING and _cashed_at <= 0.0
	PaintScript.rounded(ci, PAYS, 18.0, Color(0.0, 0.0, 0.0, 0.32),
		PaintScript.GOLD if live else PaintScript.GOLD_DIM, 3.0 if live else 2.0)
	var lost: bool = _phase == Phase.BOOM and _cashed_at <= 0.0
	var caption: String = "Cash out pays"
	var amount_text: String = "%d" % live_payout()
	var amount_colour: Color = PaintScript.GOLD
	if _cashed_at > 0.0:
		caption = "You won"
		amount_text = "%d" % _won
		amount_colour = Color(0.55, 0.95, 0.55)
	elif lost:
		caption = "Lost in the boom"
		amount_text = "-%d" % _round_stake
		amount_colour = Color(1.0, 0.45, 0.45)
	PaintScript.label(ci, title_font, Rect2(PAYS.position + Vector2(18.0, 10.0), Vector2(COLUMN_W - 36.0, 28.0)),
		caption, 20, MenuStyleScript.COLOR_DIM, HORIZONTAL_ALIGNMENT_LEFT)
	PaintScript.draw_bit(ci, Rect2(PAYS.position + Vector2(22.0, 62.0), Vector2(44.0, 44.0)))
	PaintScript.label(ci, numeral_font, Rect2(PAYS.position + Vector2(78.0, 44.0),
		Vector2(COLUMN_W - 96.0, 84.0)), amount_text, 68, amount_colour, HORIZONTAL_ALIGNMENT_LEFT)
	# The one button.
	var fill: Color = Color(0.36, 0.78, 0.40) if _phase == Phase.FLYING else Color(0.95, 0.62, 0.18)
	var enabled: bool = can_launch() or can_cash_out()
	var press: float = 0.0
	if can_cash_out():
		fill = fill.lerp(Color(0.6, 1.0, 0.6), 0.15 + 0.15 * sin(t * 8.0))
	PaintScript.button(ci, GO, go_caption(), fill, enabled, is_lit(&"go"), press)
