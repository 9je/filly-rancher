class_name SlotsMenu
extends "res://ui/casino_table.gd"
## THE SLOT MACHINE. A cabinet with a lit marquee, three reel windows, a lever, a Spin button,
## the three stake chips and a paytable that fits, and it spins nothing: ranch.gd rolls the
## seeded generator, settles the chips and pushes the three symbols back through show_spin().
##
## WHAT THE OWNER'S PLAYTEST (2026-11-05) SAW, AND WHERE EACH WENT:
##   - "text spoils the roll": a log under the reels ("Gem Apple Bell", "Nothing this time.",
##     rows of "= = ="). Gone: the reels tell the result, a win flashes the payline and pops a
##     banner, and the chip counter holds its old figure until the last reel stops.
##   - "its clipping": symbols poked out of the reel windows and the rainbow crossed the
##     SPECTRA SLOTS sign. Each window is now its own Control with clip_contents on, so a
##     symbol physically cannot be drawn outside it.
##   - "all 3 the same": one sorted strip showed three apples in a window. Each reel has its
##     own real strip now (Slots.REEL_STRIPS), and the window shows the true neighbours of the
##     landed position, three different symbols every time.
##   - "it wont let me change bet size": the drawn 50 and 200 chips were never click targets;
##     an invisible row column under the stage was. The chips are the buttons now.
##   - a paytable line cut off: the table is icons and a number per row, fitted to its column.
##
## THE LEVER IS REAL. Press it and drag it down past half way (or just click it) and the
## machine spins; let go early and it springs back. Spin, Enter and a click do the same thing.
##
## NOTHING HERE ROLLS. Which of a symbol's places on a strip a reel stops at walks with the
## spin count; the symbol itself is ranch.gd's roll.

const SlotsScript := preload("res://systems/slots.gd")
const SlotsRushScript := preload("res://systems/slots_rush.gd")
## WHICH MACHINE (owner 2026-11-11: "i wanted 2 slot machines"): 0 the classic row along the
## wall, 1 Rainbow Rush on the island. Everything the menu draws or settles reads `rules`.
var machine := 0
var rules: GDScript = SlotsScript


func open_machine(m: int) -> bool:
	machine = m
	rules = SlotsRushScript if m == 1 else SlotsScript
	return open()

const TITLE := "Slots"

# --- the cabinet, in stage local pixels ------------------------------------------------------
const STAGE_HEIGHT := 580.0
const MARQUEE := Rect2(20.0, 0.0, 700.0, 86.0)
const HOUSING := Rect2(20.0, 100.0, 700.0, 340.0)
const REEL_TOP := 120.0
const REEL_LEFT := 50.0
const REEL_PITCH := 220.0
const REEL_SIZE_PX := Vector2(200.0, 300.0)
const CELL_HEIGHT := 100.0
const LEVER_PIVOT := Vector2(758.0, 300.0)
const LEVER_LENGTH := 210.0
const LEVER_HIT := Rect2(728.0, 60.0, 60.0, 270.0)
const CHIP_ROW_Y := 512.0
## Half a reel wide (PS5 item 46: "bigger chips"; they were 72 beside a 200 reel).
const CHIP_RADIUS := 48.0
const CHIP_PITCH := 114.0
const COUNTER := Rect2(386.0, 484.0, 136.0, 56.0)
const SPIN := Rect2(530.0, 466.0, 250.0, 92.0)
const PAYTABLE := Rect2(808.0, 0.0, 312.0, 580.0)
## THE WIN LIGHTS UP THE MARQUEE (Fable AAA round 4: the banner sat over the third row of
## the reels): it covers the SPECTRA SLOTS sign, above the windows, never a symbol.
const BANNER := Rect2(32.0, 7.0, 676.0, 72.0)
const BULBS := 14
const BULB_CHASE_SECONDS := 1.2

## How far down the pointer must drag the knob, in stage pixels, for a full pull.
const LEVER_DRAG_PX := 150.0

# --- the spin, and every one of these is a CONSTANT ------------------------------------------
const LEVER_DROP_SECONDS := 0.12
const LEVER_RISE_SECONDS := 0.35
const LAND_FIRST := 0.75
const LAND_STAGGER := 0.40
const LAND_SECONDS := 0.45
const WIN_FLASH_SECONDS := 1.6
const SPIN_TURNS := 3
const REEL_LANDED_SPEED := 1.2
## THE SPIN READS AS A SPIN (Fable AAA round 1: "slot reels show no blur"). A reel faster than
## BLUR_FROM symbols a second smears: each symbol is drawn as a streak of BLUR_SAMPLES fading
## copies along the distance it covers in BLUR_EXPOSURE seconds, capped at BLUR_MAX_PX.
const BLUR_FROM := 3.0
const BLUR_FULL := 30.0
const BLUR_EXPOSURE := 1.0 / 30.0
const BLUR_MAX_PX := 150.0
const BLUR_SAMPLES := 7
## THE STOP SNAPS AND BOUNCES: each reel brakes hard past its symbol by LAND_OVERSHOOT of a
## cell in LAND_BRAKE seconds, then springs back onto the line in the rest of LAND_SECONDS,
## and the symbol it lands on pops once.
const LAND_OVERSHOOT := 0.24
const LAND_BRAKE := 0.20
const LAND_POP_SECONDS := 0.30

signal spin_requested(stake: int)

## Free spins banked by the Star bonus, pushed in by ranch.gd (P9 item 50), and how many the
## last spin won (0 for none).
var free_spins := 0
var bonus_won := 0

## Each reel's position: the strip index sitting on the payline, as a float while it rolls.
var _reel_pos: Array[float] = [0.0, 0.0, 0.0]
var _lever := 0.0
var _flash := 0.0
var _spinning := false
var _won := 0
var _held_chips := -1
var _spins := 0
var _stake := 0
var _dragging := false
var _drag_from := 0.0
var _drag_moved := 0.0
var _tween: Tween = null
var _reels: Array[Control] = []
var _overlay: Control = null

var _reel_step: Array[int] = [-1, -1, -1]
var _reel_prev: Array[float] = [0.0, 0.0, 0.0]
var _reel_landed: Array[bool] = [true, true, true]
## Each reel's speed in symbols a second, measured as it is painted, and the last position
## that was measured from (the sound's own _reel_prev is read before the paint runs).
var _reel_speed: Array[float] = [0.0, 0.0, 0.0]
var _reel_seen: Array[float] = [0.0, 0.0, 0.0]
## The landing pop per reel, 1.0 the moment the reel stops and down to 0.0 after.
var _pop: Array[float] = [0.0, 0.0, 0.0]


func _ready() -> void:
	super._ready()
	if _stage == null:
		return
	# THE WINDOWS CLIP. One Control per reel with clip_contents on, drawn after the stage, so a
	# symbol rolling past the top or bottom edge is cut off by the engine, not by arithmetic.
	for reel: int in rules.REELS:
		var window := Control.new()
		window.name = "Reel%d" % reel
		window.clip_contents = true
		window.mouse_filter = Control.MOUSE_FILTER_IGNORE
		window.position = reel_rect(reel).position
		window.size = reel_rect(reel).size
		window.draw.connect(_paint_reel.bind(reel, window))
		_stage.add_child(window)
		_reels.append(window)
	_streaks_ahead()
	_overlay = Control.new()
	_overlay.name = "Overlay"
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.size = stage_size()
	_overlay.draw.connect(_paint_overlay)
	_stage.add_child(_overlay)
	# Every reel opens on a different place on its strip, so the first look is three columns
	# of different symbols rather than three copies of one.
	_reel_pos = [3.0, 7.0, 11.0]


func title_text() -> String:
	return "Rainbow Rush" if machine == 1 else TITLE


func stage_size() -> Vector2:
	return Vector2(STAGE_WIDTH, STAGE_HEIGHT)


func initial_focus() -> StringName:
	return &"spin"


func animating() -> bool:
	return _spinning


func open() -> bool:
	if not super.open():
		return false
	_held_chips = -1
	_fit_stake()
	return true


func _purse() -> int:
	return int(chips_provider.call()) if chips_provider.is_valid() else 0


# --- the stake ---------------------------------------------------------------------------------

## The stakes she can cover, in order. Kept for the callers that ask (the trailer, the gate).
func stakes() -> Array[int]:
	var out: Array[int] = []
	for stake: int in STAKES:
		if stake <= _purse():
			out.append(stake)
	return out


func stake_index() -> int:
	return _stake


## The chip that is up, or 0 when she cannot cover even the smallest.
func selected_stake() -> int:
	if STAKES[_stake] <= _purse():
		return STAKES[_stake]
	return 0


func set_stake_index(index: int) -> void:
	if index < 0 or index >= STAKES.size() or STAKES[index] > _purse():
		MenuStyleScript.tick_denied()
		return
	_stake = index
	if _stage != null:
		_stage.queue_redraw()


## A chip she can no longer cover drops to the biggest one she can.
func _fit_stake() -> void:
	while _stake > 0 and STAKES[_stake] > _purse():
		_stake -= 1


func can_spin() -> bool:
	return not _spinning and not show_holds() and (selected_stake() > 0 or free_spins > 0)


## PULL. The one place a spin is asked for, whether by the lever, the button or a key.
func pull() -> bool:
	if not can_spin():
		MenuStyleScript.tick_denied()
		return false
	MenuStyleScript.tick_confirm()
	_sound_call(&"play", [&"chip_clink"])
	spin_requested.emit(selected_stake())
	return true


# --- the controls -------------------------------------------------------------------------------

func reel_rect(index: int) -> Rect2:
	return Rect2(Vector2(REEL_LEFT + REEL_PITCH * float(index), REEL_TOP), REEL_SIZE_PX)


func payline_y() -> float:
	return REEL_TOP + REEL_SIZE_PX.y * 0.5


func stake_chip_rect(index: int) -> Rect2:
	var centre := Vector2(REEL_LEFT + CHIP_RADIUS + CHIP_PITCH * float(index), CHIP_ROW_Y)
	return Rect2(centre - Vector2(CHIP_RADIUS, CHIP_RADIUS) * 1.15,
		Vector2(CHIP_RADIUS, CHIP_RADIUS) * 2.3)


func lever_rect() -> Rect2:
	return LEVER_HIT


func spin_rect() -> Rect2:
	return SPIN


func paytable_rect() -> Rect2:
	return PAYTABLE


func marquee_rect() -> Rect2:
	return MARQUEE


func stage_buttons() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in STAKES.size():
		out.append({"id": StringName("stake:%d" % i), "rect": stake_chip_rect(i),
			"enabled": not _spinning and STAKES[i] <= _purse()})
	out.append({"id": &"spin", "rect": SPIN, "enabled": can_spin()})
	out.append({"id": &"lever", "rect": LEVER_HIT, "enabled": can_spin()})
	return out


func activate(id: StringName) -> bool:
	var name: String = String(id)
	if name.begins_with("stake:"):
		var index: int = int(name.substr(6))
		if STAKES[index] > _purse() or _spinning:
			return false
		_stake = index
		MenuStyleScript.tick_confirm()
		if _stage != null:
			_stage.queue_redraw()
		return true
	if id == &"spin" or id == &"lever":
		return pull()
	return false


## THE LEVER'S DRAG. A press on the knob's column takes the pointer; dragging pulls the arm;
## letting go past half way (or after barely moving, which is a click) spins, and anything
## else springs it back.
func stage_pointer(event: InputEvent) -> bool:
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed and LEVER_HIT.has_point(button.position) and can_spin():
			_dragging = true
			_drag_from = button.position.y
			_drag_moved = 0.0
			focus_on(&"lever")
			return true
		if not button.pressed and _dragging:
			_dragging = false
			if _lever >= 0.5 or _drag_moved < 6.0:
				if not pull():
					_spring_lever()
			else:
				_spring_lever()
			return true
	var motion := event as InputEventMouseMotion
	if motion != null and _dragging:
		_drag_moved = maxf(_drag_moved, absf(motion.position.y - _drag_from))
		_lever = clampf((motion.position.y - _drag_from) / LEVER_DRAG_PX, 0.0, 1.0)
		return true
	return false


func _spring_lever() -> void:
	var spring: Tween = create_tween()
	spring.tween_property(self, "_lever", 0.0, LEVER_RISE_SECONDS) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- the spin ---------------------------------------------------------------------------------

func reel_position(index: int) -> float:
	return _reel_pos[clampi(index, 0, rules.REELS - 1)]


## The three symbols a window shows, top to bottom, read off the live reel position: what the
## drawing draws, for the tests to ask.
func window_symbols(reel: int) -> Array[int]:
	var strip: Array[int] = rules.reel_strip(reel)
	var at: int = roundi(_reel_pos[reel])
	return [strip[posmod(at + 1, strip.size())], strip[posmod(at, strip.size())],
		strip[posmod(at - 1, strip.size())]]


## The symbol on the payline of every reel, left to right.
func payline_symbols() -> Array[int]:
	var out: Array[int] = []
	for reel: int in rules.REELS:
		out.append(window_symbols(reel)[1])
	return out


func purse_rect() -> Rect2:
	return COUNTER


func shown_chips() -> int:
	return _held_chips if _held_chips >= 0 else _purse() - held_back()


## TOLD, NEVER ASKED. ranch.gd's play_slots() has already taken the stake, rolled
## Slots.spin() and settled the win by the time this is called; `reels` is that roll. A symbol
## that is not on the machine is a still frame: this arrives over a dynamic call().
func show_spin(reels: Array[int], won: int, stake_played: int) -> void:
	if reels.size() != rules.REELS:
		return
	for symbol: int in reels:
		if symbol < 0 or symbol >= rules.SYMBOL_NAMES.size():
			return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	cut_show()
	_spinning = true
	_tense = false
	_spins += 1
	_won = maxi(0, won)
	_held_chips = maxi(0, _purse() - _won)
	_flash = 0.0
	for reel: int in rules.REELS:
		_reel_prev[reel] = _reel_pos[reel]
		_reel_landed[reel] = true
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(self, "_lever", 1.0, LEVER_DROP_SECONDS)
	_tween.tween_property(self, "_lever", 0.0, LEVER_RISE_SECONDS) \
		.set_delay(LEVER_DROP_SECONDS)
	var size: float = float(rules.REEL_SIZE)
	var dear: bool = reels[0] == reels[1] and int(rules.TRIPLE_PAYS[reels[0]]) >= int(BIG_AT)
	for reel: int in rules.REELS:
		var target: float = float(_stop_for(reel, reels[reel]))
		var landing: float = LAND_FIRST + LAND_STAGGER * float(reel)
		var run_to: float = _reel_pos[reel] + float(SPIN_TURNS) * size
		if dear and reel == rules.REELS - 1:
			_tween.tween_callback(func() -> void:
				_tense = true
				_sound_call(&"play", [&"reel_bell"])).set_delay(landing - LAND_STAGGER + LAND_SECONDS)
			landing += TENSE_SECONDS
			run_to += float(TENSE_TURNS) * size
		var settle: float = run_to + size - fposmod(run_to - target, size)
		var set_pos: Callable = (func(v: float) -> void: _reel_pos[reel] = v)
		# tween_method and not a property path: an Array element has no property name a
		# tweener can bind to (the old cabinet's own finding).
		_tween.tween_method(set_pos, _reel_pos[reel], run_to, landing) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tween.tween_method(set_pos, run_to, settle + LAND_OVERSHOOT, LAND_BRAKE) \
			.set_delay(landing).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_method(set_pos, settle + LAND_OVERSHOOT, settle, LAND_SECONDS - LAND_BRAKE) \
			.set_delay(landing + LAND_BRAKE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.tween_callback(func() -> void: _pop[reel] = 1.0).set_delay(landing + LAND_BRAKE)
	_tween.set_parallel(false)
	var played := maxi(1, stake_played)
	var big: bool = pot_won > 0 or float(_won) >= float(played) * BIG_AT
	var line := reels.duplicate()
	_tween.tween_callback(func() -> void:
		_tense = false
		if not big:
			_held_chips = -1
		if _won > 0 or bonus_won > 0:
			_sound_call(&"play", [&"slots_win" if _won >= played * 3 or bonus_won > 0 else &"reel_bell"])
		if not big and float(_won) >= float(played) * SMALL_AT:
			show_win("", _won, played, BANNER)
		landed.emit())
	if big:
		_tween.tween_property(self, "_flash", 1.0, 0.12)
		_tween.tween_interval(BEAT)
		_tween.tween_callback(_big_win.bind(line, played))
	if _won > 0 or bonus_won > 0:
		_tween.tween_property(self, "_flash", 1.0, 0.12)
		_tween.tween_property(self, "_flash", 0.0, WIN_FLASH_SECONDS)
	_tween.tween_callback(func() -> void:
		for reel: int in rules.REELS:
			_reel_pos[reel] = fposmod(_reel_pos[reel], size)
		_spinning = false
		_fit_stake()
		refresh())
	# A PUSH INTO A CLOSED TABLE LANDS AT ONCE: nobody is watching, and a felt left mid
	# animation would refuse the next bet when it is opened.
	if not is_open():
		finish_animation()


## What the board says for three of a kind.
const THREE_OF: Array[String] = ["THREE APPLES", "THREE HORSESHOES", "THREE CLOUDS", "THREE GEMS", "THREE STARS", "THREE RAINBOWS"]
## Two of a dear one on the line, and the last reel takes its time about it.
const TENSE_SECONDS := 1.3
const TENSE_TURNS := 2
## The line has this long to be read before the board comes down in front of it.
const BEAT := 0.55
var _tense := false


func _big_win(reels: Array[int], played: int) -> void:
	_held_chips = -1
	show_win(THREE_OF[reels[0]] if reels[0] == reels[1] and reels[1] == reels[2] else "BIG WIN", _won, played)


## WHICH OF THE SYMBOL'S PLACES ON THIS REEL'S STRIP the reel stops at. Every place carrying the
## symbol shows the same payline; which one walks with the spin count and the reel, so the
## neighbours above and below vary the way a real machine's do.
func _stop_for(reel: int, symbol: int) -> int:
	var strip: Array[int] = rules.reel_strip(reel)
	var places: Array[int] = []
	for i: int in strip.size():
		if strip[i] == symbol:
			places.append(i)
	if places.is_empty():
		return 0
	return places[(_spins + reel * 2) % places.size()]


## A ranch push of the old result lines lands here and is not printed: the reels tell it.
func show_result(lines: Array[String]) -> void:
	_result = lines.duplicate()


func _process(delta: float) -> void:
	super(delta)
	_measure_reels(delta)
	if _painting:
		for window: Control in _reels:
			window.queue_redraw()
		if _overlay != null:
			_overlay.queue_redraw()
	_sound_reels(delta)


## How fast each reel is rolling, for the blur, and the landing pops fading.
func _measure_reels(delta: float) -> void:
	for reel: int in rules.REELS:
		var pos: float = _reel_pos[reel]
		if delta > 0.0:
			# The wrap back onto the strip after a spin is a jump of whole turns, not motion:
			# measured the short way round, it reads as standing still.
			var size: float = float(rules.REEL_SIZE)
			var moved: float = fposmod(pos - _reel_seen[reel] + size * 0.5, size) - size * 0.5
			_reel_speed[reel] = absf(moved) / delta
		_reel_seen[reel] = pos
		_pop[reel] = maxf(0.0, _pop[reel] - delta / LAND_POP_SECONDS)


## How blurred a reel is, 0.0 sharp to 1.0 a full streak.
func reel_blur(reel: int) -> float:
	var speed: float = _reel_speed[clampi(reel, 0, rules.REELS - 1)]
	return clampf((speed - BLUR_FROM) / (BLUR_FULL - BLUR_FROM), 0.0, 1.0)


## ONE TICK PER SYMBOL WHILE A REEL RUNS, ONE CLUNK WHEN IT STOPS, read off the positions the
## paint already reads.
func _sound_reels(delta: float) -> void:
	if not is_open() or delta <= 0.0:
		return
	for reel: int in rules.REELS:
		var pos: float = _reel_pos[reel]
		var speed: float = absf(pos - _reel_prev[reel]) / delta
		_reel_prev[reel] = pos
		if speed > REEL_LANDED_SPEED:
			_reel_landed[reel] = false
			var step: int = int(floor(pos))
			if step != _reel_step[reel]:
				_reel_step[reel] = step
				_sound_call(&"play", [&"reel_tick"])
		elif not _reel_landed[reel]:
			_reel_landed[reel] = true
			_sound_call(&"play", [&"reel_stop"])


## The text model, for the dash test and test_published_payouts' neighbours.
func drawn_lines() -> Array[String]:
	var lines: Array[String] = ["RAINBOW RUSH" if machine == 1 else "SPECTRA SLOTS", "Spin"]
	for line in rules.paytable_lines():
		lines.append(line)
	return lines


# --- the paint ----------------------------------------------------------------------------------

func paint(ci: Control) -> void:
	var t: float = anim_time()
	var title_font: Font = MenuStyleScript.title_font()
	var numeral_font: Font = MenuStyleScript.numeral_font()

	# --- the cabinet body ----------------------------------------------------------------------
	PaintScript.rounded(ci, Rect2(0.0, 0.0, 790.0, STAGE_HEIGHT), 20.0,
		Color(PaintScript.PLUM_DARK, 0.85), Color(PaintScript.GOLD_DIM, 0.6), 2.0)

	# --- the marquee ---------------------------------------------------------------------------
	PaintScript.rounded(ci, MARQUEE, 18.0, PaintScript.PLUM, PaintScript.GOLD, 4.0)
	var sign := MARQUEE.grow_individual(-40.0, -14.0, -40.0, -14.0)
	var glow: float = 0.5 + 0.5 * sin(t * 2.0)
	if _flash > 0.0:
		glow = 0.5 + 0.5 * sin(t * 16.0)
	if pot > 0:
		# What three Rainbows take, on the machine that can give it.
		sign = Rect2(sign.position, Vector2(sign.size.x - 176.0, sign.size.y))
		paint_pot(ci, Rect2(MARQUEE.end.x - 200.0, MARQUEE.position.y + 17.0, 172.0, 54.0))
	# The sign gives way to the win banner (drawn over the marquee by the overlay).
	if not (_flash > 0.0 and (_won > 0 or bonus_won > 0)):
		# THE STAR BONUS LIGHTS THE MARQUEE (P9 item 50): while free spins are banked the sign
		# says how many, in the rainbow's colours.
		var words := "RAINBOW RUSH" if machine == 1 else "SPECTRA SLOTS"
		var ink: Color = PaintScript.GOLD.lerp(Color(1.0, 0.98, 0.85), 0.35 * glow)
		if free_spins > 0 and not _spinning:
			words = "FREE SPINS  x%d" % free_spins
			ink = PaintScript.BAND_COLORS[int(t * 6.0) % PaintScript.BAND_COLORS.size()].lightened(0.25)
		PaintScript.label(ci, title_font, Rect2(sign.position + Vector2(0.0, 3.0), sign.size),
			words, 46, Color(0.0, 0.0, 0.0, 0.35))
		PaintScript.label(ci, title_font, sign, words, 46, ink)
	for bulb: int in BULBS:
		var phase: float = fposmod(t / BULB_CHASE_SECONDS - float(bulb) / float(BULBS), 1.0)
		var lit: float = 0.35 + 0.65 * maxf(0.0, 1.0 - phase * 4.0)
		if _flash > 0.0:
			lit = 0.5 + 0.5 * sin(t * 18.0 + float(bulb))
		elif _tense:
			lit = 1.0 if (int(t * 12.0) + bulb) % 3 == 0 else 0.2
		var x: float = MARQUEE.position.x + 22.0 + (MARQUEE.size.x - 44.0) * float(bulb) \
			/ float(BULBS - 1)
		ci.draw_circle(Vector2(x, MARQUEE.position.y + 10.0), 4.5, Color(1.0, 0.95, 0.7, lit))
		ci.draw_circle(Vector2(x, MARQUEE.end.y - 10.0), 4.5, Color(1.0, 0.95, 0.7, lit))

	# --- the reel housing (the windows draw themselves, clipped, on top of this) --------------
	PaintScript.rounded(ci, HOUSING, 18.0, Color(0.10, 0.06, 0.13), PaintScript.GOLD, 3.0)
	for reel: int in rules.REELS:
		PaintScript.rounded(ci, reel_rect(reel).grow(6.0), 12.0, PaintScript.GOLD_DIM,
			PaintScript.GOLD, 2.0)

	# --- the lever -----------------------------------------------------------------------------
	PaintScript.rounded(ci, Rect2(LEVER_PIVOT - Vector2(22.0, 34.0), Vector2(44.0, 68.0)), 10.0,
		PaintScript.GOLD_DIM, PaintScript.GOLD, 2.0)
	# At rest the arm stands up and leans out; pulled, it swings down past the pivot.
	var swing: float = lerpf(-PI * 0.5 - 0.10, PI * 0.5 - 0.35, _lever)
	# The arm swings toward the player, so it is seen foreshortened: mostly up and down, with
	# only a small lean outward, which keeps the knob off the paytable at every point of a pull.
	var knob: Vector2 = LEVER_PIVOT + Vector2(cos(swing) * 0.12, sin(swing)) * LEVER_LENGTH
	ci.draw_line(LEVER_PIVOT, knob, PaintScript.GOLD_DIM.darkened(0.2), 12.0, true)
	ci.draw_line(LEVER_PIVOT, knob, PaintScript.GOLD, 6.0, true)
	ci.draw_circle(LEVER_PIVOT, 12.0, PaintScript.GOLD)
	var lever_lit: bool = is_lit(&"lever") and can_spin()
	ci.draw_circle(knob + Vector2(0.0, 3.0), 23.0, Color(0.0, 0.0, 0.0, 0.3))
	var knob_colour: Color = Color(0.88, 0.20, 0.24) if can_spin() or _spinning \
		else Color(0.45, 0.40, 0.46)
	ci.draw_circle(knob, 22.0, knob_colour.lightened(0.15 if lever_lit else 0.0))
	ci.draw_circle(knob + Vector2(-7.0, -7.0), 7.0, Color(1.0, 1.0, 1.0, 0.45))

	# --- the stake chips ------------------------------------------------------------------------
	for i: int in STAKES.size():
		var box: Rect2 = stake_chip_rect(i)
		var usable: bool = STAKES[i] <= _purse()
		var chosen: bool = i == _stake and usable
		var centre: Vector2 = box.get_center() - Vector2(0.0, 8.0 if chosen else 0.0)
		var colour: Color = PaintScript.CHIP_COLORS[i] if usable else Color(0.30, 0.28, 0.32)
		if chosen:
			ci.draw_arc(centre, CHIP_RADIUS + 7.0, 0.0, TAU, 48,
				Color(PaintScript.GOLD, 0.75 + 0.25 * sin(t * 4.0)), 4.0, true)
		PaintScript.chip(ci, centre, CHIP_RADIUS, colour, true)
		PaintScript.label(ci, numeral_font, Rect2(centre - Vector2(CHIP_RADIUS * 0.66, 14.0),
			Vector2(CHIP_RADIUS * 1.32, 34.0)), str(STAKES[i]), 28,
			Color.WHITE if i == 2 or not usable else PaintScript.CARD_INK)

	# --- the chip counter, holding until the last reel stops -------------------------------------
	PaintScript.rounded(ci, COUNTER, 28.0, Color(0.0, 0.0, 0.0, 0.40),
		Color(PaintScript.GOLD, 0.5), 2.0)
	PaintScript.draw_bit(ci, Rect2(COUNTER.position + Vector2(12.0, 13.0),
		Vector2(30.0, 30.0)))
	PaintScript.label(ci, numeral_font, Rect2(COUNTER.position + Vector2(50.0, 4.0),
		COUNTER.size - Vector2(60.0, 8.0)), "%d" % shown_chips(), 30, PaintScript.GOLD,
		HORIZONTAL_ALIGNMENT_LEFT)

	# --- spin ------------------------------------------------------------------------------------
	# The kit's one gold primary (the round 3 kit pass left Spin its old orange).
	PaintScript.kit_button(ci, SPIN, ("Free spin (%d)" % free_spins) if free_spins > 0 else ("Spin %d" % selected_stake()) if selected_stake() > 0
		else "No bits", true, can_spin(), is_lit(&"spin"))

	_paint_paytable(ci, title_font, numeral_font)
	paint_focus(ci)


func _paint_paytable(ci: Control, title_font: Font, numeral_font: Font) -> void:
	PaintScript.rounded(ci, PAYTABLE, 16.0, Color(PaintScript.FELT_DARK, 0.92),
		PaintScript.GOLD_DIM, 2.0)
	PaintScript.label(ci, title_font, Rect2(PAYTABLE.position + Vector2(16.0, 10.0),
		Vector2(PAYTABLE.size.x - 32.0, 40.0)), "Paid per bit staked", 22, PaintScript.GOLD)
	var pairs: Array[int] = _pair_rows()
	var rows: int = rules.SYMBOL_NAMES.size() + pairs.size() + 1
	var top: float = PAYTABLE.position.y + 56.0
	var row_h: float = minf(56.0, (PAYTABLE.size.y - 62.0) / float(rows))
	var pic: float = minf(46.0, row_h - 6.0)
	var winning_row: int = _winning_row()
	for row: int in rows:
		var y: float = top + row_h * float(row)
		var band := Rect2(PAYTABLE.position.x + 10.0, y, PAYTABLE.size.x - 20.0, row_h - 4.0)
		if row == winning_row and _flash > 0.0:
			PaintScript.rounded(ci, band, 10.0, Color(PaintScript.GOLD, 0.35 * _flash + 0.1),
				PaintScript.GOLD, 2.0)
		elif row % 2 == 0:
			PaintScript.rounded(ci, band, 10.0, Color(1.0, 1.0, 1.0, 0.04),
				Color(0, 0, 0, 0), 0.0)
		var icons: Array[int] = []
		var pay: int = 0
		if row < rules.SYMBOL_NAMES.size():
			icons = [row, row, row]
			pay = rules.TRIPLE_PAYS[row]
		elif row < rules.SYMBOL_NAMES.size() + pairs.size():
			var pair: int = pairs[row - rules.SYMBOL_NAMES.size()]
			icons = [pair, pair, -1]
			pay = rules.PAIR_PAYS[pair]
		else:
			# THE STAR BONUS (P9 item 50): two Stars, free spins.
			icons = [rules.Symbol.STAR, rules.Symbol.STAR, -1]
			pay = -rules.FREE_SPINS
		for i: int in 3:
			var box := Rect2(band.position + Vector2(8.0 + 50.0 * float(i), (band.size.y - pic) * 0.5),
				Vector2(pic, pic))
			if icons[i] >= 0:
				PaintScript.draw_symbol(ci, box, icons[i])
			else:
				# "ANY": a dim empty tile, so two rainbows and one rainbow read as pictures too.
				PaintScript.rounded(ci, box.grow(-6.0), 8.0, Color(1.0, 1.0, 1.0, 0.06),
					Color(1.0, 1.0, 1.0, 0.25), 1.5)
				PaintScript.label(ci, title_font, box.grow(-8.0), "any", 14,
					Color(1.0, 1.0, 1.0, 0.5))
		PaintScript.label(ci, numeral_font, Rect2(band.position + Vector2(162.0, 0.0),
			Vector2(band.size.x - 172.0, band.size.y)),
			("x%d" % pay) if pay >= 0 else ("%d free" % -pay), 32 if pay >= 0 else 24,
			PaintScript.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)


## Which paytable row the last spin hit, or -1.
func _winning_row() -> int:
	if _won <= 0 and bonus_won <= 0 or _spinning and _flash <= 0.0:
		return -1
	var line: Array[int] = payline_symbols()
	if line[0] == line[1] and line[1] == line[2]:
		return line[0]
	var pairs: Array[int] = _pair_rows()
	for i: int in pairs.size():
		if line.count(pairs[i]) == 2:
			return rules.SYMBOL_NAMES.size() + i
	return rules.SYMBOL_NAMES.size() + pairs.size() if line.count(rules.Symbol.STAR) == 2 else -1


## The symbols that pay on two of a kind, in paytable order.
func _pair_rows() -> Array[int]:
	var out: Array[int] = []
	for symbol: int in rules.PAIR_PAYS.size():
		if int(rules.PAIR_PAYS[symbol]) > 0:
			out.append(symbol)
	return out


## ONE REEL, drawn into its own clipped window. Symbols on a cream drum, the payline cell
## lit, shaded top and bottom so it reads as a cylinder.
func _paint_reel(reel: int, window: Control) -> void:
	var size: Vector2 = window.size
	var paper := Color(0.97, 0.94, 0.86)
	window.draw_rect(Rect2(Vector2.ZERO, size), paper)
	var strip: Array[int] = rules.reel_strip(reel)
	var pos: float = _reel_pos[reel]
	var mid: float = size.y * 0.5
	var base: int = floori(pos)
	var blur: float = reel_blur(reel)
	var smear: float = minf(BLUR_MAX_PX, _reel_speed[reel] * BLUR_EXPOSURE * CELL_HEIGHT) \
		if blur > 0.0 else 0.0
	for i: int in range(base - 3, base + 5):
		# Rolling down: a higher strip index sits higher in the window.
		var y: float = mid + (pos - float(i)) * CELL_HEIGHT
		var cell := Rect2(Vector2(0.0, y - CELL_HEIGHT * 0.5), Vector2(size.x, CELL_HEIGHT))
		if blur < 0.6:
			window.draw_line(Vector2(12.0, cell.position.y), Vector2(size.x - 12.0, cell.position.y),
				Color(0.0, 0.0, 0.0, 0.08 * (1.0 - blur / 0.6)), 2.0)
		# 92 of the cell's 100: the pictures fill their drum the way the Market's fill a well.
		var box := Rect2(cell.position + Vector2(size.x * 0.5 - 46.0, 4.0), Vector2(92.0, 92.0))
		var symbol: int = strip[posmod(i, strip.size())]
		if blur > 0.0:
			_paint_streak(window, box, symbol, smear, blur)
			continue
		# THE LANDING POP: the symbol that just stopped on the line swells and settles.
		if i == roundi(pos) and _pop[reel] > 0.0:
			var k: float = 1.0 + 0.16 * sin(_pop[reel] * PI) * _pop[reel]
			box = Rect2(box.get_center() - box.size * k * 0.5, box.size * k)
		PaintScript.draw_symbol(window, box, symbol)
	# The cylinder: a smooth shade at the top and bottom, deeper while the reel is a blur, and
	# a soft highlight down the middle where the drum faces the light.
	var edge: float = size.y * (0.24 + 0.10 * blur)
	var dark := Color(0.12, 0.05, 0.14, 0.42 + 0.22 * blur)
	var clear := Color(0.12, 0.05, 0.14, 0.0)
	window.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0),
		Vector2(size.x, edge), Vector2(0.0, edge)]), PackedColorArray([dark, dark, clear, clear]))
	window.draw_polygon(PackedVector2Array([Vector2(0.0, size.y - edge), Vector2(size.x, size.y - edge),
		Vector2(size.x, size.y), Vector2(0.0, size.y)]), PackedColorArray([clear, clear, dark, dark]))
	var shine := Color(1.0, 1.0, 1.0, 0.10 + 0.12 * blur)
	var none := Color(1.0, 1.0, 1.0, 0.0)
	window.draw_polygon(PackedVector2Array([Vector2(0.0, mid - 70.0), Vector2(size.x, mid - 70.0),
		Vector2(size.x, mid), Vector2(0.0, mid)]), PackedColorArray([none, none, shine, shine]))
	window.draw_polygon(PackedVector2Array([Vector2(0.0, mid), Vector2(size.x, mid),
		Vector2(size.x, mid + 70.0), Vector2(0.0, mid + 70.0)]), PackedColorArray([shine, shine, none, none]))
	# The drum's sides curve away: a thin shade down each edge.
	var side := Color(0.12, 0.05, 0.14, 0.18)
	window.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(14.0, 0.0), Vector2(14.0, size.y),
		Vector2(0.0, size.y)]), PackedColorArray([side, clear, clear, side]))
	window.draw_polygon(PackedVector2Array([Vector2(size.x - 14.0, 0.0), Vector2(size.x, 0.0),
		Vector2(size.x, size.y), Vector2(size.x - 14.0, size.y)]), PackedColorArray([clear, side, side, clear]))


## A SYMBOL IN MOTION: the sharp picture fades as the reel speeds up and its motion streak
## (the same picture smeared down its own column, made once per symbol) stretches along the
## distance it covers in a frame, so a fast reel is a column of colour, not stacked stamps.
func _paint_streak(window: Control, box: Rect2, symbol: int, smear: float, blur: float) -> void:
	var icon: String = PaintScript.SYMBOL_ICONS[clampi(symbol, 0, PaintScript.SYMBOL_ICONS.size() - 1)]
	if not IconSet.has(icon):
		PaintScript.draw_symbol(window, box, symbol)
		return
	var c: Vector2 = box.get_center()
	var sharp: float = 1.0 - smoothstep(0.0, 0.7, blur)
	if sharp > 0.0:
		var tall := Vector2(box.size.x, box.size.y * (1.0 + 0.35 * blur))
		window.draw_texture_rect(IconSet.texture(icon, 128, false), Rect2(c - tall * 0.5, tall),
			false, Color(1.0, 1.0, 1.0, sharp))
	var streak := Vector2(box.size.x * (1.0 - 0.1 * blur), (box.size.y + smear) * 1.7)
	window.draw_texture_rect(_streak_texture(icon), Rect2(c - streak * 0.5, streak), false,
		Color(1.0, 1.0, 1.0, minf(1.0, blur * 1.6)))


const PicturesScript := preload("res://systems/pictures.gd")
static var _streaks := {}


## The picture smeared down its own column: the 128 px icon in a 256 px tall strip, box blurred
## vertically over STREAK_RADIUS pixels with its colour weighted by alpha, so the soft ends fade
## to clear rather than to a dark fringe. Made once per symbol, the first time a reel spins.
const STREAK_RADIUS := 40


static func _streak_texture(icon: String) -> ImageTexture:
	if not _streaks.has(icon):
		var made := PicturesScript.take("streak " + icon, _draw_streak.bind(IconSet.picture.bind(icon, 128, false)))
		_streaks[icon] = ImageTexture.create_from_image(made[0])
	return _streaks[icon]


## `source`: the picture, or a Callable that has it.
static func _draw_streak(source: Variant) -> Array:
	var src: Image = (source as Callable).call() if source is Callable else source
	src.clear_mipmaps()
	src.convert(Image.FORMAT_RGBA8)
	var w: int = src.get_width()
	var h: int = src.get_height() * 2
	var top: int = src.get_height() / 2
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var span: float = float(STREAK_RADIUS * 2 + 1)
	for x: int in w:
		var col: Array[Color] = []
		col.resize(h)
		for y: int in h:
			var sy: int = y - top
			var px: Color = src.get_pixel(x, sy) if sy >= 0 and sy < src.get_height() \
				else Color(0.0, 0.0, 0.0, 0.0)
			col[y] = Color(px.r * px.a, px.g * px.a, px.b * px.a, px.a)
		var sum := Color(0.0, 0.0, 0.0, 0.0)
		for y: int in range(-STREAK_RADIUS, h + STREAK_RADIUS):
			var add: int = y + STREAK_RADIUS
			var drop: int = y - STREAK_RADIUS - 1
			if add >= 0 and add < h:
				sum += col[add]
			if drop >= 0 and drop < h:
				sum -= col[drop]
			if y < 0 or y >= h:
				continue
			var a: float = sum.a / span
			if sum.a > 0.0001:
				out.set_pixel(x, y, Color(sum.r / sum.a, sum.g / sum.a, sum.b / sum.a, minf(1.0, a * 1.15)))
	return [out]


## All of them, by a worker, while the ranch loads (systems/pictures.gd).
static func _streaks_ahead() -> void:
	var jobs := {}
	for icon: String in PaintScript.SYMBOL_ICONS:
		if not _streaks.has(icon) and IconSet.has(icon):
			jobs["streak " + icon] = _draw_streak.bind(IconSet.picture(icon, 128, false))
	PicturesScript.ahead(jobs)


## Over the windows: the payline and, on a win, the banner. Its own Control so it draws above
## the clipped reels.
func _paint_overlay() -> void:
	if _overlay == null:
		return
	var t: float = anim_time()
	var lit: bool = _flash > 0.0
	var colour: Color = PaintScript.GOLD if not lit \
		else PaintScript.BAND_COLORS[int(t * 10.0) % PaintScript.BAND_COLORS.size()]
	var left: float = reel_rect(0).position.x - 22.0
	var right: float = reel_rect(rules.REELS - 1).end.x + 22.0
	_overlay.draw_line(Vector2(left + 14.0, payline_y()), Vector2(right - 14.0, payline_y()),
		Color(colour, 0.35 + 0.55 * _flash), 2.0 + 3.0 * _flash, true)
	for side: float in [left, right]:
		var dir: float = 1.0 if side == left else -1.0
		_overlay.draw_colored_polygon(PackedVector2Array([Vector2(side, payline_y() - 14.0),
			Vector2(side, payline_y() + 14.0), Vector2(side + 18.0 * dir, payline_y())]), colour)
	if _tense:
		# The two that match, and the empty place beside them.
		for reel: int in rules.REELS:
			var place := Rect2(reel_rect(reel).position + Vector2(4.0, REEL_SIZE_PX.y * 0.5
				- CELL_HEIGHT * 0.5 + 4.0), Vector2(REEL_SIZE_PX.x - 8.0, CELL_HEIGHT - 8.0))
			PaintScript.rounded(_overlay, place, 12.0, Color(1.0, 0.9, 0.4, 0.16 if reel < rules.REELS - 1 else 0.0),
				Color(PaintScript.GOLD, 0.6 + 0.4 * sin(t * 9.0)), 5.0)
	if lit:
		for reel: int in rules.REELS:
			var cell := Rect2(reel_rect(reel).position + Vector2(4.0, REEL_SIZE_PX.y * 0.5
				- CELL_HEIGHT * 0.5 + 4.0), Vector2(REEL_SIZE_PX.x - 8.0, CELL_HEIGHT - 8.0))
			PaintScript.rounded(_overlay, cell, 12.0, Color(1.0, 0.9, 0.4, 0.0),
				Color(colour, _flash), 4.0)
		var pop: float = 1.0 + 0.06 * sin(t * 14.0)
		var banner := Rect2(BANNER.get_center() - BANNER.size * pop * 0.5, BANNER.size * pop)
		PaintScript.rounded(_overlay, banner, 35.0, Color(PaintScript.PLUM_DARK, 0.92),
			PaintScript.GOLD, 4.0)
		PaintScript.label(_overlay, MenuStyleScript.title_font(), banner.grow(-12.0),
			"WINNER!" if _won > 0 and (_held_chips >= 0 or _showing()) else ("WIN  +%d" % _won) if _won > 0 else ("%d FREE SPINS" % bonus_won), 44, PaintScript.GOLD)
