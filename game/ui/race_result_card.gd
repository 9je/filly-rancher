class_name RaceResultCard
extends CanvasLayer
## THE FINISH, SAID ONCE AND PLAINLY (playtest 2026-12-21 N59: "Who wins horse racing is
## confusing AF"). The winner's face and name the moment she crosses the wire, the rest of the
## field dropping into place under her as each comes home, the player's own pick lit gold with
## her place, and one band at the foot: what came back, or what was lost.
##
## IT IS HANDED THE RACE'S OWN ORDER (RaceCard.run()'s) and never works one out.

const PaintScript := preload("res://ui/casino_paint.gd")
const MenuStyleScript := preload("res://ui/menu_style.gd")
const WinShowScript := preload("res://ui/win_show.gd")

const PANEL := Vector2(560.0, 700.0)
const HOLD_SECONDS := 7.0
const ROW_H := 50.0

var _rows: Array[Dictionary] = []
var _place := -1
var _won := 0
var _stake := 0
var _t := 0.0
var _last := 0.0
var _canvas: Control
var _board: Control = null


func _ready() -> void:
	# Over the race's own cinematic (90).
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_paint)
	add_child(_canvas)
	visible = false
	set_process(false)


## `field` and `result` are the race's own (RaceCard.build_field, RaceCard.run); `lane` the
## runner she backed, `won` what the bet paid; `faces` lane -> Texture2D.
func show_finish(field: Array[Dictionary], result: Dictionary, lane: int, stake: int, won: int,
		faces: Dictionary = {}) -> void:
	var order: Array = result.get("order", [])
	var times: Array = result.get("times", [])
	_rows = []
	_place = -1
	if order.is_empty():
		return
	for i: int in order.size():
		var l: int = int(order[i])
		if l == lane:
			_place = i
		_rows.append({"lane": l, "name": String(field[l].get("name", "Pony")),
			"player": bool(field[l].get("player", false)), "face": faces.get(l),
			"at": float(times[l]) - float(times[int(order[0])])})
	_won = won
	_stake = stake
	_t = 0.0
	_last = float(_rows.back()["at"])
	visible = true
	set_process(true)


## SHE BACKED THE ONE NOPONY ELSE DID: at eight for one or better the board comes down beside the card (ui/win_show.gd).
const LONG_SHOT := 8.0


func show_long_shot() -> void:
	if not visible or _stake <= 0 or float(_won) < float(_stake) * LONG_SHOT:
		return
	_board = WinShowScript.over(self)
	var screen := _board.get_viewport_rect().size
	_board.call("start", WinShowScript.Kind.BIG, "LONG SHOT", _won, Vector2(screen.x * 0.34, screen.y * 0.44), Rect2())


func close() -> void:
	if _board != null and is_instance_valid(_board) and _board.get_parent() == self:
		_board.call("cut")
	visible = false
	set_process(false)


func winner_name() -> String:
	return "" if _rows.is_empty() else String(_rows[0]["name"])


func headline() -> String:
	return "%s wins!" % winner_name()


## Her bet in a few words.
func verdict() -> String:
	return "You win!" if _won > 0 else "Your pick came %s" % ordinal(_place + 1)


func place_of_pick() -> int:
	return _place + 1


static func ordinal(n: int) -> String:
	return "%d%s" % [n, {1: "st", 2: "nd", 3: "rd"}.get(n, "th")]


func _process(delta: float) -> void:
	_t += delta
	if _t > _last + HOLD_SECONDS:
		close()
		return
	_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if visible and _t > _last + 0.6 and event.is_action_pressed(&"ui_accept"):
		close()
		get_viewport().set_input_as_handled()


func _paint() -> void:
	if _rows.is_empty():
		return
	var ci := _canvas
	var title: Font = MenuStyleScript.title_font()
	var nums: Font = MenuStyleScript.numeral_font()
	var screen := ci.size
	var k: float = clampf(screen.y / 1080.0, 0.5, 1.5)
	var slide: float = 1.0 - pow(1.0 - clampf(_t / 0.35, 0.0, 1.0), 3.0)
	var fade: float = clampf(_last + HOLD_SECONDS - _t, 0.0, 0.4) / 0.4
	ci.modulate.a = fade
	var at := Vector2(screen.x / k - (PANEL.x + 56.0) * slide, (screen.y / k - PANEL.y) * 0.5)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	var box := Rect2(at, PANEL)
	PaintScript.rounded(ci, Rect2(at + Vector2(0, 10), PANEL), 34.0, Color(0, 0, 0, 0.35), Color(0, 0, 0, 0), 0.0)
	PaintScript.rounded(ci, box, 34.0, PaintScript.PLUM_DARK, PaintScript.GOLD, 5.0)

	# The winner: a sunburst, her face, her number and her name.
	var top: Dictionary = _rows[0]
	var c := at + Vector2(PANEL.x * 0.5, 130.0)
	var spin := _t * 0.35
	for i: int in 14:
		var a := spin + TAU * float(i) / 14.0
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(cos(a), sin(a)) * 80.0,
			c + Vector2(cos(a - 0.13), sin(a - 0.13)) * 122.0,
			c + Vector2(cos(a + 0.13), sin(a + 0.13)) * 122.0]), Color(PaintScript.GOLD, 0.28))
	var pop: float = 1.0 + 0.25 * maxf(0.0, 1.0 - _t / 0.4)
	_face(ci, c, 78.0 * pop, top, nums)
	PaintScript.label(ci, title, Rect2(at + Vector2(24, 226), Vector2(PANEL.x - 48, 52)),
		headline(), 42, PaintScript.GOLD)

	# Everyone else, in the order they came home.
	var y := at.y + 292.0
	for i: int in range(1, _rows.size()):
		var row: Dictionary = _rows[i]
		var since: float = _t - float(row["at"])
		if since < 0.0:
			break
		var x := at.x + 28.0 + 40.0 * maxf(0.0, 1.0 - since / 0.2)
		var bar := Rect2(Vector2(x, y + ROW_H * float(i - 1)), Vector2(PANEL.x - 56.0, ROW_H - 6.0))
		var pick := i == _place
		PaintScript.rounded(ci, bar, 14.0, Color(PaintScript.GOLD, 0.28) if pick else Color(1, 1, 1, 0.07),
			PaintScript.GOLD if pick else Color(0, 0, 0, 0), 3.0 if pick else 0.0)
		PaintScript.label(ci, nums, Rect2(bar.position + Vector2(8, 2), Vector2(56, bar.size.y - 4)),
			ordinal(i + 1), 24, Color.WHITE)
		_cloth(ci, bar.position + Vector2(88, bar.size.y * 0.5), 15.0, int(row["lane"]), nums)
		PaintScript.label(ci, title, Rect2(bar.position + Vector2(116, 2),
			Vector2(bar.size.x - (250.0 if pick else 130.0), bar.size.y - 4)), String(row["name"]), 25,
			Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		if pick:
			_tag(ci, Rect2(bar.end - Vector2(126, bar.size.y - 7), Vector2(116, bar.size.y - 14)), title)
	if _place == 0:
		_tag(ci, Rect2(c + Vector2(98, -74), Vector2(116, 32)), title)

	# The bet.
	var foot := Rect2(at + Vector2(28, PANEL.y - 142), Vector2(PANEL.x - 56, 114))
	var win := _won > 0
	PaintScript.rounded(ci, foot, 22.0, PaintScript.GOLD if win else Color(0, 0, 0, 0.35),
		Color(1, 0.96, 0.8) if win else Color(1, 1, 1, 0.18), 3.0)
	PaintScript.label(ci, title, Rect2(foot.position + Vector2(12, 8), Vector2(foot.size.x - 24, 44)),
		verdict(), 32, PaintScript.CARD_INK if win else Color.WHITE)
	var amount := "+%d" % _won if win else "-%d" % _stake
	var wide: float = nums.get_string_size(amount, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	var mid := foot.position + Vector2(foot.size.x * 0.5, 80.0)
	PaintScript.draw_bit(ci, Rect2(mid + Vector2(-wide * 0.5 - 46.0, -20.0), Vector2(40, 40)))
	PaintScript.label(ci, nums, Rect2(mid + Vector2(-wide * 0.5, -26.0), Vector2(wide + 8.0, 52)),
		amount, 40, PaintScript.CARD_INK if win else Color(1.0, 0.62, 0.62))
	if win:
		_confetti(ci, box)
	ci.draw_set_transform(Vector2.ZERO)


func _face(ci: Control, c: Vector2, r: float, row: Dictionary, nums: Font) -> void:
	var lane: int = int(row["lane"])
	var silks: Color = PaintScript.race_silks(lane)
	PaintScript.portrait_disc(ci, c, r, row.get("face"), silks.darkened(0.15))
	if row.get("face") == null:
		PaintScript.label(ci, nums, Rect2(c - Vector2(r, r) * 0.7, Vector2(r, r) * 1.4),
			str(lane + 1), int(r), Color.WHITE)
	else:
		_cloth(ci, c + Vector2(r * 0.72, r * 0.72), 22.0, lane, nums)


func _cloth(ci: Control, c: Vector2, half: float, lane: int, nums: Font) -> void:
	var box := Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0)
	PaintScript.rounded(ci, box, 5.0, PaintScript.race_silks(lane), Color.WHITE, 2.0)
	PaintScript.label(ci, nums, box.grow(-2.0), str(lane + 1), int(half * 1.3),
		Color.WHITE if lane != 2 else PaintScript.CARD_INK)


func _tag(ci: Control, box: Rect2, font: Font) -> void:
	PaintScript.rounded(ci, box, box.size.y * 0.5, PaintScript.GOLD, PaintScript.GOLD_DIM, 2.0)
	PaintScript.label(ci, font, box.grow(-4.0), "Your pick", 18, PaintScript.CARD_INK)


func _confetti(ci: Control, box: Rect2) -> void:
	for i: int in 44:
		var seed_x: float = fposmod(float(i) * 0.618, 1.0)
		var fall: float = _t * (150.0 + 90.0 * fposmod(float(i) * 0.37, 1.0)) - float(i % 7) * 60.0
		if fall < 0.0 or fall > box.size.y:
			continue
		var p := box.position + Vector2(seed_x * box.size.x + sin(_t * 3.0 + float(i)) * 12.0, fall)
		var a := _t * 5.0 + float(i)
		var u := Vector2(cos(a), sin(a)) * 7.0
		var v := Vector2(-u.y, u.x) * 0.55 * (0.3 + absf(sin(_t * 6.0 + float(i))))
		ci.draw_colored_polygon(PackedVector2Array([p - u - v, p + u - v, p + u + v, p - u + v]),
			PaintScript.RACE_SILKS[i % 6])
