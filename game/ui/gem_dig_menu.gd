extends "res://ui/casino_table.gd"
## GEM DIG (playtest 2026-12-21 N60 "MORE CASINO GAMES"; N63 "Roobet / stake inspired games").
## A garden of twenty five beds at dusk. Set how many parasprites hide in it, put the stake
## down, and dig: every gem climbs the ladder on the right, and the one big button takes what the
## ladder says at any time. Dig up a parasprite and it eats the lot.
##
## NOTHING HERE ROLLS AND NOTHING HERE SETTLES. ranch.gd's play_gem_dig() takes the stake and
## deals the beds (systems/gem_dig.gd); dig_gem() says what was under the one she picked, and
## this menu is TOLD: show_deal(), show_gem(), show_bug(), show_take(). It never knows where a
## parasprite is before the round is over. Closing mid round settles it (walked_away).

const DigScript := preload("res://systems/gem_dig.gd")
const TITLE := "Gem Dig"
const SIDE := DigScript.SIDE
const TILES := DigScript.TILES

# --- the stage, in stage local pixels
const STAGE_HEIGHT := 640.0
const BOARD := Rect2(0.0, 0.0, 760.0, 640.0)
const BED_AT := Vector2(26.0, 38.0)
const BED_PITCH := 115.0
const BED_SIZE := Vector2(105.0, 105.0)
const LADDER := Rect2(622.0, 38.0, 116.0, 564.0)
const LADDER_ROWS := 9
const COLUMN_X := 780.0
const COLUMN_W := 340.0
const PURSE := Rect2(780.0, 0.0, 340.0, 56.0)
const STAKE_Y := 136.0
const CHIP_RADIUS := 36.0
const CHIP_PITCH := 112.0
const BUGS_BOX := Rect2(780.0, 212.0, 340.0, 100.0)
const BUGS_DOWN := Rect2(790.0, 230.0, 64.0, 64.0)
const BUGS_UP := Rect2(1046.0, 230.0, 64.0, 64.0)
const PAYS := Rect2(780.0, 330.0, 340.0, 150.0)
const GO := Rect2(780.0, 500.0, 340.0, 120.0)

const SKY_TOP := Color(0.27, 0.16, 0.44)
const GRASS := Color(0.24, 0.46, 0.36)
const SOIL := Color(0.45, 0.28, 0.27)
const SOIL_LIT := Color(0.58, 0.38, 0.34)
const HOLE := Color(0.20, 0.11, 0.17)
const BUG_COATS: Array[Color] = [Color(0.98, 0.66, 0.36), Color(0.56, 0.80, 0.96), Color(0.98, 0.62, 0.78),
	Color(0.72, 0.88, 0.50), Color(0.80, 0.68, 0.96)]

enum Bed { COVERED, GEM, BUG }
enum End { NONE, TOOK, EATEN }

## The bed pops out of the ground this long; after it the bed is painted once and left.
const POP_SECONDS := 0.55
const END_SECONDS := 2.2

signal dig_requested(stake: int, bugs: int)
signal bed_picked(bed: int)
signal cash_out_requested()
signal walked_away()

var _chip := 1
var _bug_count := DigScript.START_BUGS
var _live := false
var _stake_down := 0
var _dug := 0
var _beds: Array[int] = []
## Seconds since each bed opened (negative: it opens that much later).
var _age: Array[float] = []
## The how-manieth gem it was, for its color; 0 for a bed only shown at the end.
var _nth: Array[int] = []
var _bugs_shown: Array[int] = []
var _hit := -1
var _end: int = End.NONE
var _end_t := 0.0
var _won := 0
var _shown_mult := 1.0
var _climb := 0.0

## The lawn, painted once; a layer for each bed, painted when that bed changes (twenty
## parasprites out cost 57 ms a frame when every bed was painted every frame); and what moves.
var _still: Control = null
var _bed_layers: Array[Control] = []
var _board: Control = null


func _init() -> void:
	_clear_beds()


func _ready() -> void:
	super._ready()
	if _stage == null:
		return
	_still = _layer("Garden", _paint_still)
	for b in TILES:
		_bed_layers.append(_layer("Bed%d" % b, func(ci: Control) -> void: _paint_bed(ci, b, not _settled(b))))
	_board = _layer("Digging", _paint_moving)


func _layer(named: String, paint_it: Callable) -> Control:
	var c := Control.new()
	c.name = named
	c.clip_contents = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = BOARD.position
	c.size = BOARD.size
	c.draw.connect(func() -> void: paint_it.call(c))
	_stage.add_child(c)
	return c


func _clear_beds() -> void:
	_beds.resize(TILES)
	_beds.fill(Bed.COVERED)
	_age.resize(TILES)
	_age.fill(0.0)
	_nth.resize(TILES)
	_nth.fill(0)
	_bugs_shown = []
	_hit = -1
	_dug = 0
	_end = End.NONE
	_end_t = 0.0
	_won = 0


func redraw() -> void:
	for c: Control in [_stage, _still, _board] + _bed_layers:
		if c != null:
			c.queue_redraw()


func title_text() -> String:
	return TITLE


func stage_size() -> Vector2:
	return Vector2(STAGE_WIDTH, STAGE_HEIGHT)


func initial_focus() -> StringName:
	return &"go"


func live() -> bool:
	return _live


func dug() -> int:
	return _dug


func bugs() -> int:
	return _bug_count


func shown_bugs() -> Array[int]:
	return _bugs_shown.duplicate()


func _purse() -> int:
	return int(chips_provider.call()) if chips_provider.is_valid() else 0


func chip_value() -> int:
	return STAKES[clampi(_chip, 0, STAKES.size() - 1)]


func open() -> bool:
	if not super.open():
		return false
	_clear_beds()
	if chip_value() > _purse():
		_chip = 0
	redraw()
	return true


## WALKING AWAY MID ROUND settles it: what is dug is hers, or the stake comes back.
func close() -> void:
	if _open and _live:
		walked_away.emit()
		_live = false
	super.close()


# --- told by the ranch

func show_deal(stake: int, bug_count: int) -> void:
	_clear_beds()
	_live = true
	_stake_down = stake
	_bug_count = bug_count
	_shown_mult = 1.0
	_sound_call(&"play", [&"chip_clink"])
	if _hovered < 0:
		focus_on(&"bed:12")
	redraw()


func show_gem(bed: int, count: int) -> void:
	_beds[bed] = Bed.GEM
	_age[bed] = 0.0
	_dug = count
	_nth[bed] = count
	_climb = 1.0
	_sound_call(&"play", [&"dig_tile"])
	_sound_call(&"play", [StringName("dig_gem_%d" % clampi(count, 1, 9))])
	redraw()


func show_bug(bed: int, bug_beds: Array) -> void:
	_live = false
	_hit = bed
	_end = End.EATEN
	_end_t = 0.0
	_reveal(bug_beds)
	_age[bed] = 0.0
	_sound_call(&"play", [&"dig_tile"])
	_sound_call(&"play", [&"dig_bug"])
	focus_on(&"go")
	redraw()


func show_take(won: int, bug_beds: Array) -> void:
	_live = false
	_won = won
	_end = End.TOOK
	_end_t = 0.0
	_reveal(bug_beds)
	_sound_call(&"play", [&"dig_cash"])
	focus_on(&"go")
	redraw()


## Every bed opens at the end, rippling out from the last one, so she sees it was fair.
func _reveal(bug_beds: Array) -> void:
	_bugs_shown = []
	for b: Variant in bug_beds:
		_bugs_shown.append(int(b))
	var from := bed_rect(_hit if _hit >= 0 else 12).get_center()
	for b in TILES:
		if _beds[b] == Bed.COVERED:
			_beds[b] = Bed.BUG if b in _bugs_shown else Bed.GEM
			_age[b] = -0.45 - bed_rect(b).get_center().distance_to(from) / 900.0


# --- the clock

func _process(delta: float) -> void:
	super(delta)
	advance(delta)


func advance(dt: float) -> void:
	var shake := Vector2.ZERO
	if _end == End.EATEN and _end_t < 0.5:
		shake = Vector2(sin(_end_t * 70.0), cos(_end_t * 57.0)) * 7.0 * (1.0 - _end_t / 0.5)
	for b in TILES:
		if _beds[b] == Bed.COVERED:
			continue
		var was := _age[b]
		_age[b] += dt
		if b < _bed_layers.size():
			_bed_layers[b].position = BOARD.position + shake
			if _age[b] > 0.0 and was <= POP_SECONDS:
				_bed_layers[b].z_index = 1 if _age[b] <= POP_SECONDS else 0
				_bed_layers[b].queue_redraw()
	if _end != End.NONE:
		_end_t += dt
	_climb = maxf(0.0, _climb - dt * 2.5)
	var goal := DigScript.multiplier(_bug_count, _dug)
	_shown_mult = goal if absf(goal - _shown_mult) < 0.005 else lerpf(_shown_mult, goal, minf(1.0, dt * 12.0))
	if _board != null:
		_board.queue_redraw()


# --- the controls

static func bed_rect(bed: int) -> Rect2:
	return Rect2(BED_AT + Vector2(float(bed % SIDE), float(bed / SIDE)) * BED_PITCH, BED_SIZE)


func chip_rect(index: int) -> Rect2:
	var centre := Vector2(COLUMN_X + CHIP_RADIUS + 18.0 + CHIP_PITCH * float(index), STAKE_Y)
	return Rect2(centre - Vector2(CHIP_RADIUS, CHIP_RADIUS) * 1.15, Vector2(CHIP_RADIUS, CHIP_RADIUS) * 2.3)


func stage_buttons() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b in TILES:
		out.append({"id": StringName("bed:%d" % b), "rect": bed_rect(b),
			"enabled": _live and _beds[b] == Bed.COVERED})
	for i in STAKES.size():
		out.append({"id": StringName("chip:%d" % i), "rect": chip_rect(i),
			"enabled": not _live and STAKES[i] <= _purse()})
	out.append({"id": &"bugs:down", "rect": BUGS_DOWN, "enabled": not _live and _bug_count > DigScript.MIN_BUGS})
	out.append({"id": &"bugs:up", "rect": BUGS_UP, "enabled": not _live and _bug_count < DigScript.MAX_BUGS})
	out.append({"id": &"go", "rect": GO, "enabled": _dug > 0 if _live else chip_value() <= _purse()})
	return out


func activate(id: StringName) -> bool:
	if not button_enabled(id):
		return false
	var name := String(id)
	if name.begins_with("bed:"):
		bed_picked.emit(int(name.substr(4)))
		return true
	if name.begins_with("chip:"):
		_chip = int(name.substr(5))
	elif name.begins_with("bugs:"):
		_bug_count += 1 if name == "bugs:up" else -1
		_clear_beds()
	elif id == &"go":
		if _live:
			cash_out_requested.emit()
		else:
			dig_requested.emit(chip_value(), _bug_count)
		return true
	else:
		return false
	MenuStyleScript.tick_confirm()
	redraw()
	return true


## THE ARROWS WALK THE GARDEN AS IT LIES: to the nearest thing she can press that way.
func move_selection(step: int) -> void:
	_walk(Vector2(0.0, float(signi(step))))


func switch_tab(step: int) -> void:
	_walk(Vector2(float(signi(step)), 0.0))


func _walk(way: Vector2) -> void:
	var buttons := stage_buttons()
	if way == Vector2.ZERO or buttons.is_empty():
		return
	var from: Vector2 = (buttons[clampi(_selected, 0, buttons.size() - 1)]["rect"] as Rect2).get_center()
	var best := -1
	var best_cost := INF
	for i in buttons.size():
		if i == _selected or not bool(buttons[i]["enabled"]):
			continue
		var to := (buttons[i]["rect"] as Rect2).get_center() - from
		var along := to.dot(way)
		var across := absf(to.dot(way.orthogonal()))
		if along < 8.0 or across > along * 2.5 + 40.0:
			continue
		if along + across * 2.0 < best_cost:
			best_cost = along + across * 2.0
			best = i
	if best >= 0:
		_selected = best
		MenuStyleScript.tick_move()
	_hovered = -1
	redraw()


func go_caption() -> String:
	if _live:
		return "Take %d" % DigScript.payout(_stake_down, _bug_count, _dug) if _dug > 0 else "Pick a bed"
	return "Dig %d" % chip_value()


static func mult_text(m: float) -> String:
	return "%.2fx" % m if m < 100.0 else "%dx" % int(m)


## Every word this screen draws, for the dash sweep.
func drawn_lines() -> Array[String]:
	return [title_text(), go_caption(), "Stake", "Parasprites", "Next gem", "You won", "Eaten!", "To win",
		"Pick a bed", "Take 50"]


# --- the paint

func paint(ci: Control) -> void:
	PaintScript.rounded(ci, BOARD.grow(3.0), 6.0, Color(0, 0, 0, 0), PaintScript.GOLD_DIM, 3.0)
	if _board == null:
		_paint_still(ci)
		for b in TILES:
			_paint_bed(ci, b, not _settled(b))
		_paint_moving(ci)
	_paint_column(ci)
	if not focused_id().begins_with("bed:"):
		paint_focus(ci)


func _settled(b: int) -> bool:
	return _beds[b] == Bed.COVERED or _age[b] <= 0.0 or _age[b] > POP_SECONDS


## What stands still: the sky, the grass, the ladder's back.
func _paint_still(ci: Control) -> void:
	var bands := 14
	for i in bands:
		var k := float(i) / float(bands - 1)
		ci.draw_rect(Rect2(0.0, BOARD.size.y * float(i) / float(bands), BOARD.size.x, BOARD.size.y / float(bands) + 1.0),
			SKY_TOP.lerp(GRASS.darkened(0.25), smoothstep(0.0, 0.7, k)))
	# The lawn, with darker blades across it.
	PaintScript.rounded(ci, Rect2(10.0, 22.0, 600.0, 600.0), 26.0, GRASS, GRASS.lightened(0.18), 3.0)
	for i in 150:
		var p := Vector2(20.0 + fposmod(float(i) * 97.3, 580.0), 34.0 + fposmod(float(i) * 61.7, 576.0))
		ci.draw_line(p, p + Vector2(float(i % 5) - 2.0, -7.0), GRASS.lightened(0.12 + 0.05 * float(i % 3)), 2.0, true)
	_paint_ladder_frame(ci)


func _paint_moving(ci: Control) -> void:
	var lit := focused_id()
	for b in TILES:
		if _live and _beds[b] == Bed.COVERED and lit == StringName("bed:%d" % b):
			_paint_covered(ci, bed_rect(b).grow(3.0 + sin(anim_time() * 5.0)), b, true)
		elif _beds[b] == Bed.GEM and _nth[b] > 0 and _end != End.EATEN:
			# A glint walks across the gems that are hers.
			var g := fposmod(anim_time() * 0.7 + float(_nth[b]) * 0.21, 1.6)
			if g < 0.35:
				var c := bed_rect(b).get_center() + Vector2(14.0, -20.0)
				_spark(ci, c, 13.0 * sin(g / 0.35 * PI), Color(1, 1, 1, 0.95))
		elif b == _hit and _age[b] > POP_SECONDS:
			# Only the one she dug up goes on buzzing.
			_paint_hole(ci, bed_rect(b))
			_paint_bug(ci, bed_rect(b).get_center(), b, 1.25, _age[b])
	_paint_ladder(ci)
	if _end == End.TOOK and _end_t < END_SECONDS:
		_paint_win(ci)


func _paint_bed(ci: Control, b: int, popping: bool) -> void:
	var r := bed_rect(b)
	if _beds[b] == Bed.COVERED or _age[b] <= 0.0:
		_paint_covered(ci, r, b, false)
		return
	_paint_hole(ci, r)
	var k := clampf(_age[b] / POP_SECONDS, 0.0, 1.0)
	var c := r.get_center()
	var mine := _nth[b] > 0
	if _beds[b] == Bed.BUG:
		if popping or b != _hit:
			_paint_bug(ci, c, b, (1.25 if b == _hit else 0.86) * _bounce(k), _age[b])
	else:
		var colour: Color = PaintScript.RAINBOW_BANDS[(_nth[b] - 1) % PaintScript.RAINBOW_BANDS.size()] if mine else Color(0.62, 0.60, 0.74)
		var lost := _end == End.EATEN
		if lost and mine:
			colour = colour.lerp(Color(0.42, 0.36, 0.44), 0.65)
		var size := 34.0 if mine else 21.0
		var up := Vector2(0.0, -26.0 * sin(k * PI)) if popping else Vector2.ZERO
		if mine and not lost:
			ci.draw_circle(c + up, size * 1.25 * _bounce(k), Color(colour, 0.20))
			ci.draw_circle(c + up, size * 0.98 * _bounce(k), Color(colour, 0.22))
		PaintScript.gem(ci, c + up, size * _bounce(k), Color(colour, 1.0 if mine else 0.6))
	if popping and (mine or b == _hit):
		# Clods and sparks thrown up out of the bed.
		for i in 10:
			var a := TAU * float(i) / 10.0 + float(b)
			var d := Vector2(cos(a), sin(a) * 0.7) * (24.0 + 46.0 * k) + Vector2(0.0, -34.0 * sin(k * PI) + 20.0 * k)
			ci.draw_circle(c + d, (6.0 - float(i % 3)) * (1.0 - k), SOIL_LIT if i % 2 == 0 else SOIL)
		if mine and _beds[b] == Bed.GEM:
			for i in 6:
				var a := TAU * float(i) / 6.0 + 0.4
				_spark(ci, c + Vector2.from_angle(a) * (30.0 + 40.0 * k), 10.0 * (1.0 - k), Color(1.0, 0.96, 0.75, 1.0 - k))


static func _bounce(k: float) -> float:
	return 1.0 if k >= 1.0 else sin(k * PI * 0.5) + 0.32 * sin(k * PI)


func _paint_covered(ci: Control, r: Rect2, b: int, lit: bool) -> void:
	PaintScript.rounded(ci, Rect2(r.position + Vector2(0.0, 6.0), r.size), 24.0, Color(0.10, 0.16, 0.16, 0.45), Color(0, 0, 0, 0), 0.0)
	PaintScript.rounded(ci, r, 24.0, SOIL.lightened(0.10) if lit else SOIL, PaintScript.GOLD if lit else SOIL.darkened(0.35), 4.0 if lit else 3.0)
	# The mound: raked furrows, lit from the top left.
	for i in 3:
		var y := r.position.y + r.size.y * (0.30 + 0.21 * float(i))
		var pts := PackedVector2Array()
		for j in 9:
			var u := float(j) / 8.0
			pts.append(Vector2(r.position.x + 16.0 + (r.size.x - 32.0) * u, y - 7.0 * sin(u * PI)))
		ci.draw_polyline(pts, SOIL_LIT.lightened(0.08) if lit else SOIL_LIT, 5.0, true)
		for j in pts.size():
			pts[j].y += 5.0
		ci.draw_polyline(pts, SOIL.darkened(0.22), 2.5, true)
	# One small flower a bed, each its own color and corner.
	var spot := r.position + Vector2(22.0 if b % 2 == 0 else r.size.x - 22.0, r.size.y - (18.0 if b % 3 == 0 else 24.0))
	var petal: Color = BUG_COATS[(b * 3 + b / 5) % BUG_COATS.size()].lightened(0.2)
	ci.draw_line(spot + Vector2(0, 9), spot, GRASS.lightened(0.25), 3.0, true)
	for i in 5:
		ci.draw_circle(spot + Vector2.from_angle(TAU * float(i) / 5.0 - PI * 0.5) * 5.0, 3.6, petal)
	ci.draw_circle(spot, 3.2, Color(1.0, 0.86, 0.40))


func _paint_hole(ci: Control, r: Rect2) -> void:
	PaintScript.rounded(ci, r, 24.0, SOIL.darkened(0.25), SOIL.darkened(0.45), 3.0)
	PaintScript.ellipse(ci, r.get_center() + Vector2(0.0, 4.0), 43.0, 40.0, HOLE, Color(0, 0, 0, 0))
	ci.draw_arc(r.get_center() + Vector2(0.0, 4.0), 42.0, PI * 1.1, PI * 1.9, 24, Color(0, 0, 0, 0.35), 5.0, true)


## A parasprite: a round ball of fluff, big eyes, four quick wings and a small hungry smile.
func _paint_bug(ci: Control, at: Vector2, b: int, grow: float, age: float) -> void:
	if grow <= 0.02:
		return
	var t := anim_time()
	var coat: Color = BUG_COATS[b % BUG_COATS.size()]
	var s := 27.0 * grow
	var c := at + Vector2(sin(t * 2.3 + float(b)) * 2.0, sin(t * 4.0 + float(b)) * 3.5)
	var flap := 0.6 + 0.4 * sin(t * 38.0 + float(b))
	for side in [-1.0, 1.0]:
		for w in 2:
			var tilt: float = -0.55 + 0.75 * float(w)
			var tip: Vector2 = c + Vector2(side * s * 1.55, s * tilt * flap - s * 0.35)
			var pts := PackedVector2Array([c + Vector2(side * s * 0.55, -s * 0.35)])
			for i in 9:
				pts.append(tip + Vector2.from_angle(TAU * float(i) / 9.0) * Vector2(s * 0.42, s * 0.26))
			ci.draw_colored_polygon(Geometry2D.convex_hull(pts), Color(0.90, 0.97, 1.0, 0.62))
	for side in [-1.0, 1.0]:
		PaintScript.ellipse(ci, c + Vector2(side * s * 0.42, s * 0.92), s * 0.22, s * 0.15, coat.darkened(0.3), Color(0, 0, 0, 0))
	# Fluff: the ball, and a ruff of small tufts round it.
	for i in 18:
		ci.draw_circle(c + Vector2.from_angle(TAU * float(i) / 18.0) * s * 0.90, s * 0.17, coat.darkened(0.12))
	ci.draw_circle(c, s * 0.95, coat)
	ci.draw_circle(c + Vector2(-s * 0.2, -s * 0.28), s * 0.55, coat.lightened(0.22))
	for side in [-1.0, 1.0]:
		var e: Vector2 = c + Vector2(side * s * 0.36, -s * 0.12)
		ci.draw_circle(e, s * 0.36, Color(0.98, 1.0, 0.96))
		ci.draw_arc(e, s * 0.36, 0.0, TAU, 20, coat.darkened(0.5), 1.8, true)
		ci.draw_circle(e + Vector2(-side * s * 0.06, s * 0.03), s * 0.22, Color(0.16, 0.10, 0.22))
		ci.draw_circle(e + Vector2(-side * s * 0.13, -s * 0.07), s * 0.09, Color.WHITE)
	if b == _hit and age < 1.6:
		# It is eating: crumbs of every gem she had.
		var chew := absf(sin(age * 14.0))
		PaintScript.ellipse(ci, c + Vector2(0.0, s * 0.48), s * 0.24, s * (0.08 + 0.14 * chew), Color(0.42, 0.10, 0.20), Color(0, 0, 0, 0))
		for i in 9:
			var k := fposmod(age * 1.6 + float(i) / 9.0, 1.0)
			var d := Vector2((float(i) - 4.0) * 9.0 * k, s * 0.5 - 40.0 * k + 90.0 * k * k)
			var bit: Color = PaintScript.RAINBOW_BANDS[i % PaintScript.RAINBOW_BANDS.size()]
			PaintScript.gem(ci, c + d, 6.0 * (1.0 - k) + 1.0, Color(bit, 1.0 - k))
	else:
		ci.draw_arc(c + Vector2(0.0, s * 0.34), s * 0.18, 0.25, PI - 0.25, 10, coat.darkened(0.6), 2.2, true)


static func _spark(ci: CanvasItem, c: Vector2, s: float, colour: Color) -> void:
	if s < 0.8:
		return
	var w := s * 0.22
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(w, -w), c + Vector2(s, 0), c + Vector2(w, w),
		c + Vector2(0, s), c + Vector2(-w, w), c + Vector2(-s, 0), c + Vector2(-w, -w)]), colour)


func _paint_ladder_frame(ci: Control) -> void:
	PaintScript.rounded(ci, LADDER, 22.0, Color(0.12, 0.06, 0.18, 0.72), Color(PaintScript.GOLD, 0.45), 2.0)


## THE LADDER: what she holds in the gold band, the next gems above it, fading as they climb.
func _paint_ladder(ci: Control) -> void:
	var font := MenuStyleScript.numeral_font()
	var most := DigScript.most(_bug_count)
	var pitch := (LADDER.size.y - 24.0) / float(LADDER_ROWS)
	var first := maxi(0, _dug - 2)
	for row in LADDER_ROWS:
		var n := first + row
		if n < 1 or n > most:
			continue
		var y := LADDER.end.y - 12.0 - pitch * float(row + 1) + pitch * _climb * (1.0 if first > 0 else 0.0)
		if y < LADDER.position.y + 4.0:
			continue
		var r := Rect2(LADDER.position.x + 8.0, y + 4.0, LADDER.size.x - 16.0, pitch - 8.0)
		var here := n == _dug
		var next := n == _dug + 1 and _live
		var band: Color = PaintScript.RAINBOW_BANDS[(n - 1) % PaintScript.RAINBOW_BANDS.size()]
		var fill := PaintScript.GOLD if here else (Color(band, 0.45) if n < _dug else Color(1, 1, 1, 0.13 if next else 0.05))
		if here:
			r = r.grow(3.0 + 4.0 * _climb)
			if _end == End.EATEN:
				fill = Color(0.55, 0.28, 0.36)
		PaintScript.rounded(ci, r, 14.0, fill, PaintScript.GOLD if here or next else Color(band, 0.35), 3.0 if here else 2.0)
		PaintScript.gem(ci, Vector2(r.position.x + 17.0, r.get_center().y), 9.0, Color(band, 1.0 if n <= _dug + 1 else 0.55))
		var ink := PaintScript.CARD_INK if here and _end != End.EATEN else Color(1, 1, 1, 1.0 if n <= _dug + 1 else 0.6)
		PaintScript.label(ci, font, Rect2(r.position + Vector2(29.0, 0.0), r.size - Vector2(33.0, 0.0)),
			mult_text(DigScript.multiplier(_bug_count, n)), 21, ink)


## Taken: rays behind her gems, confetti down the garden, and what she won across it.
func _paint_win(ci: Control) -> void:
	var k := _end_t / END_SECONDS
	var fade := 1.0 - k * k
	for i in 60:
		var x := fposmod(float(i) * 97.0, 610.0) + sin(_end_t * 4.0 + float(i)) * 12.0
		var y := -30.0 + _end_t * (270.0 + 50.0 * float(i % 5)) - fposmod(float(i) * 53.0, 190.0)
		var d := Vector2.from_angle(_end_t * 6.0 + float(i)) * 6.0
		ci.draw_line(Vector2(x, y) - d, Vector2(x, y) + d,
			Color(PaintScript.RAINBOW_BANDS[i % PaintScript.RAINBOW_BANDS.size()], fade), 5.0, true)
	var pop := _bounce(clampf(_end_t / 0.35, 0.0, 1.0))
	var c := Vector2(310.0, 320.0)
	var w := 400.0 * pop
	PaintScript.rounded(ci, Rect2(c - Vector2(w, 130.0 * pop) * 0.5, Vector2(w, 130.0 * pop)), 34.0,
		Color(0.20, 0.09, 0.28, 0.94 * minf(1.0, fade * 2.0)), Color(PaintScript.GOLD, minf(1.0, fade * 2.0)), 5.0)
	if pop > 0.6:
		PaintScript.draw_bit(ci, Rect2(c + Vector2(-172.0, -34.0), Vector2(68.0, 68.0)))
		PaintScript.label(ci, MenuStyleScript.numeral_font(), Rect2(c + Vector2(-90.0, -52.0), Vector2(270.0, 104.0)),
			"+%d" % _won, 76, Color(PaintScript.GOLD, minf(1.0, fade * 2.0)))


func _paint_column(ci: Control) -> void:
	var t := anim_time()
	var title_font := MenuStyleScript.title_font()
	var numeral_font := MenuStyleScript.numeral_font()
	PaintScript.rounded(ci, PURSE, 20.0, Color(0.0, 0.0, 0.0, 0.35), Color(PaintScript.GOLD, 0.5), 2.0)
	PaintScript.draw_bit(ci, Rect2(PURSE.position + Vector2(14.0, 12.0), Vector2(32.0, 32.0)))
	PaintScript.label(ci, numeral_font, Rect2(PURSE.position + Vector2(56.0, 4.0), PURSE.size - Vector2(70.0, 8.0)),
		"%d" % _purse(), 30, PaintScript.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	PaintScript.label(ci, title_font, Rect2(COLUMN_X, 64.0, COLUMN_W, 28.0), "Stake", 22,
		MenuStyleScript.COLOR_TITLE, HORIZONTAL_ALIGNMENT_LEFT)
	for i in STAKES.size():
		var usable := STAKES[i] <= _purse() and not _live or _live and i == _chip
		var chosen := i == _chip
		var centre := chip_rect(i).get_center() - Vector2(0.0, 6.0 if chosen else 0.0)
		if chosen:
			ci.draw_arc(centre, CHIP_RADIUS + 7.0, 0.0, TAU, 48, Color(PaintScript.GOLD, 0.75 + 0.25 * sin(t * 4.0)), 4.0, true)
		PaintScript.chip(ci, centre, CHIP_RADIUS, PaintScript.CHIP_COLORS[i] if usable else Color(0.30, 0.28, 0.32), true)
		PaintScript.label(ci, numeral_font, Rect2(centre - Vector2(CHIP_RADIUS * 0.66, 14.0), Vector2(CHIP_RADIUS * 1.32, 28.0)),
			str(STAKES[i]), 22, Color.WHITE if i == 2 or not usable else PaintScript.CARD_INK)
	# How many parasprites: one of them, the number, and the two ends of the dial.
	PaintScript.rounded(ci, BUGS_BOX, 18.0, Color(0, 0, 0, 0.32), PaintScript.GOLD_DIM, 2.0)
	for pair: Array in [[&"bugs:down", BUGS_DOWN, false], [&"bugs:up", BUGS_UP, true]]:
		var on := button_enabled(pair[0])
		var r: Rect2 = pair[1]
		var c := r.get_center()
		var ink := PaintScript.CARD_INK if on else Color(1, 1, 1, 0.25)
		ci.draw_circle(c, 29.0, (PaintScript.GOLD.lightened(0.2) if is_lit(pair[0]) else PaintScript.GOLD) if on else Color(1, 1, 1, 0.08))
		ci.draw_line(c - Vector2(12, 0), c + Vector2(12, 0), ink, 6.0, true)
		if pair[2]:
			ci.draw_line(c - Vector2(0, 12), c + Vector2(0, 12), ink, 6.0, true)
	_paint_bug(ci, Vector2(906.0, 262.0), 0, 0.88, 99.0)
	PaintScript.label(ci, numeral_font, Rect2(948.0, 222.0, 86.0, 80.0), str(_bug_count), 54, Color.WHITE)
	_paint_pays(ci, title_font, numeral_font)
	var enabled := button_enabled(&"go")
	var fill := Color(0.36, 0.74, 0.42) if _live else Color(0.95, 0.62, 0.18)
	if enabled:
		fill = fill.lightened(0.10 + 0.08 * sin(t * 4.0))
	PaintScript.button(ci, GO, go_caption(), fill, enabled, is_lit(&"go"))


func _paint_pays(ci: Control, title_font: Font, numeral_font: Font) -> void:
	var caption := "Next gem"
	var mult := DigScript.multiplier(_bug_count, 1)
	var bits := DigScript.payout(chip_value(), _bug_count, 1)
	var colour := PaintScript.GOLD
	var edge := PaintScript.GOLD_DIM
	if _end == End.EATEN:
		caption = "Eaten!"
		mult = 0.0
		bits = 0
		colour = Color(0.98, 0.56, 0.60)
		edge = colour
	elif _end == End.TOOK:
		caption = "You won"
		mult = DigScript.multiplier(_bug_count, _dug)
		bits = _won
		colour = Color(0.60, 0.95, 0.60)
		edge = colour
	elif _live and _dug > 0:
		caption = "To win"
		mult = _shown_mult
		bits = int(floor(float(_stake_down) * _shown_mult + 1e-6))
		edge = PaintScript.GOLD
	PaintScript.rounded(ci, PAYS, 18.0, Color(0, 0, 0, 0.32), edge, 3.0)
	PaintScript.label(ci, title_font, Rect2(PAYS.position + Vector2(18.0, 10.0), Vector2(150.0, 28.0)), caption, 20,
		MenuStyleScript.COLOR_DIM, HORIZONTAL_ALIGNMENT_LEFT)
	if mult > 0.0:
		PaintScript.label(ci, numeral_font, Rect2(PAYS.position + Vector2(176.0, 6.0), Vector2(146.0, 36.0)), mult_text(mult), 28,
			colour, HORIZONTAL_ALIGNMENT_RIGHT)
	PaintScript.draw_bit(ci, Rect2(PAYS.position + Vector2(22.0, 70.0), Vector2(44.0, 44.0)))
	PaintScript.label(ci, numeral_font, Rect2(PAYS.position + Vector2(78.0, 50.0 - 6.0 * _climb), Vector2(COLUMN_W - 96.0, 84.0)),
		"%d" % bits, 64, colour, HORIZONTAL_ALIGNMENT_LEFT)
