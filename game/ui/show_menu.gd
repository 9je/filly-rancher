class_name ShowMenu
extends CanvasLayer
## THE PONY SHOW'S STAND (OVERHAUL M5, docs/DEPTH.md): once a day she enters one of her ponies
## in today's category against three town rivals, for a ribbon, a bit purse and a little bond.
##
## THE MENU DRAWS AND EMITS; ranch.gd SETTLES AND PAYS. Same split as depot_menu.gd, whose look
## this copies (Marigold at the counter, pony tiles in two columns). The scores on the tiles
## come in with the rows (ranch.gd asks PonyShow), so the number she picks by is the number the
## judge settles on. Today's rivals and purses are PonyShow's pure functions of the day.
##
## TWO VIEWS: the pick (today's category, the three rivals each with the ribbon and purse
## beating her gives, then her ponies with their score and the ribbon it would win), and the
## result (the ribbon, her face, the purse). After today's show the stand opens on the result.

const MenuStyleScript := preload("res://ui/menu_style.gd")
const MouseRowsScript := preload("res://ui/mouse_rows.gd")
const TileStyleScript := preload("res://ui/tile_style.gd")
const CatchIconScript := preload("res://ui/catch_icon.gd")
const PaintScript := preload("res://ui/casino_paint.gd")
const TileEntranceScript := preload("res://ui/tile_entrance.gd")
const HouseStyleScript := preload("res://ui/house_style.gd")
const CounterFaceScript := preload("res://ui/counter_face.gd")
const PonyShowScript := preload("res://systems/pony_show.gd")

const TITLE := "Pony Show"
const SCROLL_MAX := 360.0
const PONY_TILE := Vector2(546.0, 80.0)
const FACE_SIZE := 64.0
const ICON_SIZE := 44.0
const JUDGE_PORTRAIT := "res://assets/ui/portraits/marigold.png"
const JUDGE_NAME := "Marigold Mayfair, judging"
const JUDGE_FACE := 104.0
const JUDGE_BACKDROP := Color(0.62, 0.79, 0.97)
const RAIL_RED := Color(0.78, 0.22, 0.30)

## Ribbon colours by place: gold, silver, bronze; and the grey of no ribbon.
const RIBBONS: Array[Color] = [Color(0.98, 0.80, 0.22), Color(0.78, 0.82, 0.90),
	Color(0.86, 0.52, 0.26)]
const NO_RIBBON := Color(0.55, 0.52, 0.58)

const EMPTY_TEXT := "No ponies to enter. Catch one!"
const NEEDS_BLOOM := "needs a Bloom"
const DONE_TEXT := "Done"

signal opened()
signal closed()
signal entry_requested(uid: StringName)

## Injected by ranch.gd.
var can_open := Callable()
## The game day (1 on Day 1).
var day_provider := Callable()
## Her ponies, each {"uid", "name", "coat", "coat_color", "race", "portrait", "level",
## "score", "eligible"}; the place is worked out here from the score and the day.
var rows_provider := Callable()
## Today's result if she has already shown today, else {} (ranch.gd reads the story vars).
var today_provider := Callable()

var _open := false
var _selected := 0
var _hovered := -1
var _close: Button = null
## The result on screen, or {} on the pick view.
var _result := {}
var _entrance = TileEntranceScript.new()
var _judge_line: Label = null
var _today: HBoxContainer = null
var _card: PanelContainer = null

@onready var _title: Label = $Centre/Panel/Margin/Column/Title
@onready var _scroll: ScrollContainer = $Centre/Panel/Margin/Column/Scroll
@onready var _rows: GridContainer = $Centre/Panel/Margin/Column/Scroll/Rows


func _ready() -> void:
	MenuStyleScript.apply_panel($Centre/Panel as PanelContainer)
	visible = false
	_title.text = TITLE
	var dim := get_node_or_null(^"Dim") as Control
	if dim != null:
		dim.mouse_filter = Control.MOUSE_FILTER_STOP
		MenuStyleScript.soften_dim(dim)
	_close = MouseRowsScript.close_button(MouseRowsScript.CLOSE_TEXT,
		func(_index: int) -> void: close())
	$Centre/Panel/Margin/Column.add_child(_close)
	_build_judge()
	_build_today()
	_build_card()


# --- state ------------------------------------------------------------------------------

func day() -> int:
	return maxi(1, int(day_provider.call())) if day_provider.is_valid() else 1


func category() -> int:
	return PonyShowScript.category_for(day())


func rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not rows_provider.is_valid():
		return out
	for entry in rows_provider.call():
		out.append(entry as Dictionary)
	# Best score first, so the pony to enter is the first tile; the uid settles ties.
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("score", 0)) != int(b.get("score", 0)):
			return int(a.get("score", 0)) > int(b.get("score", 0))
		return String(a.get("uid", "")) < String(b.get("uid", "")))
	return out


## The ribbon `row` would win today: 1, 2, 3 or PonyShow.UNPLACED.
func place_of(row: Dictionary) -> int:
	if not bool(row.get("eligible", true)):
		return PonyShowScript.UNPLACED
	return PonyShowScript.place_for(int(row.get("score", 0)), day())


func showing_result() -> bool:
	return not _result.is_empty()


func result() -> Dictionary:
	return _result


func open() -> bool:
	if _open:
		return false
	if can_open.is_valid() and not can_open.call():
		return false
	_open = true
	_selected = 0
	_hovered = -1
	_result = today_provider.call() if today_provider.is_valid() else {}
	visible = true
	_entrance.restart()
	refresh()
	opened.emit()
	MenuStyleScript.tick_open()
	MenuStyleScript.pop_in(get_node_or_null(^"Centre/Panel") as Control)
	return true


func close() -> void:
	if not _open:
		return
	_open = false
	_hovered = -1
	visible = false
	closed.emit()
	MenuStyleScript.tick_back()


func is_open() -> bool:
	return _open


## ranch.gd hands the settled result back here: the stand turns to the ribbon.
func show_result(settled: Dictionary) -> void:
	_result = settled
	_selected = 0
	_entrance.restart()
	refresh()


func selected_index() -> int:
	return _selected


func _row_count() -> int:
	return 1 if showing_result() else rows().size()


func move_selection(step: int) -> void:
	var n := _row_count()
	if n <= 0:
		_selected = 0
		return
	_selected = posmod(_selected + step, n)
	refresh()
	MenuStyleScript.tick_move()


func confirm() -> bool:
	if showing_result():
		close()
		return true
	var list := rows()
	if _selected < 0 or _selected >= list.size():
		return false
	var row: Dictionary = list[_selected]
	if not bool(row.get("eligible", true)):
		MenuStyleScript.tick_denied()
		return false
	MenuStyleScript.tick_confirm()
	entry_requested.emit(StringName(row["uid"]))
	return true


# --- what it says -----------------------------------------------------------------------

## Marigold's one line, by view.
func judge_line() -> String:
	if showing_result():
		match int(_result.get("place", PonyShowScript.UNPLACED)):
			1:
				return "A winner! The Company will want a good long look at her."
			2:
				return "Second! So very nearly perfect."
			3:
				return "Third! Every ribbon goes on file."
		return "Never mind, dear. Everypony is a winner in Cloudsdale!"
	if rows().is_empty():
		return "No entrant? The ring is ever so lonely."
	match category():
		PonyShowScript.Category.COAT:
			return "Today is Coat! The Company does love a bright one."
		PonyShowScript.Category.SPIRIT:
			return "Today is Spirit! A happy pony is a useful pony."
	return "Today is Speed! Sponsored by Placement, the fastest way up."


## Every line this menu is drawing, for the tests (and the dash check).
func drawn_lines() -> Array[String]:
	var lines: Array[String] = [TITLE, judge_line()]
	if showing_result():
		lines.append(result_line())
		lines.append(DONE_TEXT)
		return lines
	lines.append("%s  Day %d" % [PonyShowScript.category_name(category()), day()])
	var names := PonyShowScript.rival_names(day())
	var scores := PonyShowScript.rival_scores(day())
	for i in 3:
		lines.append("%s %d  %s %d" % [PonyShowScript.place_word(i + 1),
			PonyShowScript.purse(i + 1, day()), names[i], scores[i]])
	var list := rows()
	if list.is_empty():
		lines.append(EMPTY_TEXT)
	for row in list:
		lines.append("%s  %s" % [_row_name(row), score_text(row)])
	return lines


func result_line() -> String:
	var word := PonyShowScript.place_word(int(_result.get("place", PonyShowScript.UNPLACED)))
	var who := _row_name(_result)
	if word.is_empty():
		return "%s  no ribbon" % who
	return "%s  %s  +%d bits" % [who, word, int(_result.get("purse", 0))]


func score_text(row: Dictionary) -> String:
	if not bool(row.get("eligible", true)):
		return NEEDS_BLOOM
	return str(int(row.get("score", 0)))


func _row_name(row: Dictionary) -> String:
	var coat := String(row.get("coat", ""))
	var who := String(row.get("name", ""))
	return "%s %s" % [coat, who] if not coat.is_empty() and not who.begins_with(coat) else who


# --- drawing ----------------------------------------------------------------------------

func refresh() -> void:
	if not is_node_ready():
		return
	MenuStyleScript.apply_title(_title)
	var count := _row_count()
	_selected = clampi(_selected, 0, maxi(0, count - 1))
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	if _judge_line != null:
		_judge_line.text = judge_line()
	_today.visible = not showing_result()
	_card.visible = showing_result()
	# Done is the way out of the result; a second Back under it is one button too many.
	_close.visible = not showing_result()
	_scroll.visible = true
	if showing_result():
		_fill_card()
		_rows.columns = 1
		var holder := MouseRowsScript.row(0, true, _hovered == 0, point_at_row, take_row)
		TileStyleScript.dress(holder, true, _hovered == 0)
		holder.custom_minimum_size = Vector2(PONY_TILE.x * 2.0 + 12.0, 60.0)
		var done := Label.new()
		done.text = DONE_TEXT
		done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		done.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		done.mouse_filter = Control.MOUSE_FILTER_IGNORE
		MenuStyleScript.style_label(done, 26, MenuStyleScript.COLOR_TITLE)
		done.add_theme_font_override(&"font", MenuStyleScript.title_font())
		holder.add_child(done)
		_rows.add_child(holder)
	else:
		_fill_today()
		var list := rows()
		_rows.columns = 2 if not list.is_empty() else 1
		if list.is_empty():
			_rows.add_child(_empty_card())
		for i in list.size():
			var holder := MouseRowsScript.row(i, i == _selected, i == _hovered, point_at_row, take_row)
			TileStyleScript.dress(holder, i == _selected, i == _hovered)
			_pony_tile(holder, list[i])
			_rows.add_child(holder)
	_entrance.apply(_rows.get_children())
	_fit_scroll.call_deferred()


func _process(delta: float) -> void:
	if _open and _entrance.running(_rows.get_child_count()):
		_entrance.advance(delta, _rows.get_children())


func _fit_scroll() -> void:
	if _scroll == null or not _open:
		return
	_scroll.custom_minimum_size.y = minf(_rows.get_combined_minimum_size().y, SCROLL_MAX)
	if _selected >= 0 and _selected < _rows.get_child_count():
		_scroll.ensure_control_visible(_rows.get_child(_selected) as Control)


## Marigold at the judge's table: her face, her line in a speech bubble, a red rail under her.
func _build_judge() -> void:
	var column := $Centre/Panel/Margin/Column as VBoxContainer
	var judge := HBoxContainer.new()
	judge.name = "Judge"
	judge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	judge.add_theme_constant_override(&"separation", 26)
	column.add_child(judge)
	column.move_child(judge, _title.get_index() + 1)
	judge.add_child(CounterFaceScript.build(JUDGE_PORTRAIT, JUDGE_FACE, JUDGE_BACKDROP))
	var bubble := PanelContainer.new()
	bubble.name = "Speech"
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bubble.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(1.0, 0.97, 0.90)
	paper.border_color = Color(PaintScript.GOLD_DIM, 0.9)
	paper.set_border_width_all(2)
	paper.set_corner_radius_all(18)
	paper.content_margin_left = 20.0
	paper.content_margin_right = 20.0
	paper.content_margin_top = 10.0
	paper.content_margin_bottom = 12.0
	paper.anti_aliasing = true
	bubble.add_theme_stylebox_override(&"panel", paper)
	bubble.draw.connect(func() -> void:
		var mid := bubble.size.y * 0.5
		bubble.draw_colored_polygon(PackedVector2Array([Vector2(1.0, mid - 11.0),
			Vector2(-17.0, mid + 4.0), Vector2(1.0, mid + 9.0)]), paper.bg_color)
		bubble.draw_polyline(PackedVector2Array([Vector2(0.0, mid - 11.0),
			Vector2(-17.0, mid + 4.0), Vector2(0.0, mid + 9.0)]), paper.border_color, 2.0, true))
	judge.add_child(bubble)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override(&"separation", 0)
	bubble.add_child(words)
	var who := Label.new()
	who.text = JUDGE_NAME
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	MenuStyleScript.style_label(who, 17, Color(0.62, 0.40, 0.08))
	who.add_theme_font_override(&"font", MenuStyleScript.title_font())
	who.add_theme_constant_override(&"outline_size", 0)
	words.add_child(who)
	_judge_line = Label.new()
	_judge_line.name = "Line"
	_judge_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_judge_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MenuStyleScript.style_label(_judge_line, 23, MenuStyleScript.COLOR_INK)
	_judge_line.add_theme_constant_override(&"outline_size", 0)
	words.add_child(_judge_line)
	# Bunting under the judge's table: a red rail with little gold pennants.
	var rail := Control.new()
	rail.name = "Bunting"
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rail.custom_minimum_size = Vector2(0.0, 22.0)
	rail.draw.connect(func() -> void:
		var w := rail.size.x
		rail.draw_rect(Rect2(-8.0, 2.0, w + 16.0, 6.0), RAIL_RED)
		var x := 6.0
		var i := 0
		while x < w - 10.0:
			var c: Color = RIBBONS[i % 3]
			rail.draw_colored_polygon(PackedVector2Array([Vector2(x, 7.0), Vector2(x + 22.0, 7.0),
				Vector2(x + 11.0, 21.0)]), c)
			x += 34.0
			i += 1)
	column.add_child(rail)
	column.move_child(rail, judge.get_index() + 1)


## TODAY, as a strip: the category's badge and name, then the three rivals as ribbons, each
## with the purse it pays and the score that rival brings.
func _build_today() -> void:
	var column := $Centre/Panel/Margin/Column as VBoxContainer
	_today = HBoxContainer.new()
	_today.name = "Today"
	_today.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_today.add_theme_constant_override(&"separation", 18)
	column.add_child(_today)
	column.move_child(_today, column.get_node(^"Bunting").get_index() + 1)


func _fill_today() -> void:
	for child in _today.get_children():
		_today.remove_child(child)
		child.queue_free()
	var cat := category()
	var badge := Control.new()
	badge.custom_minimum_size = Vector2(84, 84)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon_name: String = PonyShowScript.CATEGORY_ICONS[cat]
	badge.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, Vector2(84, 84))
		badge.draw_style_box(HouseStyleScript.disc_box(84, HouseStyleScript.KEY_FACE,
			HouseStyleScript.GOLD, 4), r)
		IconSet.draw(badge, icon_name, r.grow(-14.0)))
	_today.add_child(badge)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override(&"separation", -2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_today.add_child(words)
	var name_label := Label.new()
	name_label.text = PonyShowScript.category_name(cat)
	HouseStyleScript.ink_label(name_label, 40, HouseStyleScript.GOLD)
	words.add_child(name_label)
	var sub := Label.new()
	sub.text = "Day %d  ·  %s" % [day(), PonyShowScript.CATEGORY_HINTS[cat]]
	MenuStyleScript.style_label(sub, 18, MenuStyleScript.COLOR_DIM)
	words.add_child(sub)
	var names := PonyShowScript.rival_names(day())
	var scores := PonyShowScript.rival_scores(day())
	for i in 3:
		_today.add_child(_rival_chip(i + 1, names[i], scores[i]))


## One rival, as the ribbon you take by beating her: the rosette, its purse, her name and score.
func _rival_chip(place: int, who: String, points: int) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_theme_stylebox_override(&"panel", HouseStyleScript.plate_box(14, 10.0))
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override(&"separation", 10)
	chip.add_child(h)
	h.add_child(rosette(place, 58.0))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override(&"separation", 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(TileStyleScript.price_tag(PonyShowScript.purse(place, day()), "", 22))
	var beat := HBoxContainer.new()
	beat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	beat.add_theme_constant_override(&"separation", 6)
	v.add_child(beat)
	var name_label := Label.new()
	name_label.text = who
	MenuStyleScript.style_label(name_label, 16, MenuStyleScript.COLOR_DIM)
	beat.add_child(name_label)
	var pts := Label.new()
	pts.text = str(points)
	pts.add_theme_font_override(&"font", MenuStyleScript.numeral_font())
	MenuStyleScript.style_label(pts, 18, MenuStyleScript.COLOR_NAME)
	beat.add_child(pts)
	return chip


## A rosette for `place` (1 to 3; anything else draws grey), `px` across, with its number.
static func rosette(place: int, px: float) -> Control:
	var c := Control.new()
	c.name = "Rosette"
	c.custom_minimum_size = Vector2(px, px * 1.15)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colour: Color = RIBBONS[place - 1] if place >= 1 and place <= 3 else NO_RIBBON
	var word := PonyShowScript.place_word(place)
	c.draw.connect(func() -> void:
		var r := px * 0.5
		var centre := Vector2(r, r)
		# Two tails, then the pleated ring, then the button with the place on it.
		var tail := colour.darkened(0.2)
		c.draw_colored_polygon(PackedVector2Array([centre + Vector2(-r * 0.15, 0),
			centre + Vector2(-r * 0.62, r * 1.28), centre + Vector2(-r * 0.36, r * 1.12),
			centre + Vector2(-r * 0.2, r * 1.3), centre + Vector2(r * 0.12, r * 0.2)]), tail)
		c.draw_colored_polygon(PackedVector2Array([centre + Vector2(r * 0.15, 0),
			centre + Vector2(r * 0.62, r * 1.28), centre + Vector2(r * 0.36, r * 1.12),
			centre + Vector2(r * 0.2, r * 1.3), centre + Vector2(-r * 0.12, r * 0.2)]), tail)
		for k in 14:
			var a := TAU * float(k) / 14.0
			c.draw_circle(centre + Vector2(cos(a), sin(a)) * r * 0.66, r * 0.34,
				colour.darkened(0.12 if k % 2 == 0 else 0.0))
		c.draw_circle(centre, r * 0.62, colour.lightened(0.25))
		c.draw_circle(centre, r * 0.62, colour.darkened(0.35), false, 2.0, true)
		if not word.is_empty():
			var font := MenuStyleScript.title_font()
			var size := int(r * 0.62)
			var w := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			c.draw_string(font, centre + Vector2(-w * 0.5, size * 0.36), word,
				HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.30, 0.14, 0.26))
		else:
			c.draw_line(centre + Vector2(-r * 0.25, 0), centre + Vector2(r * 0.25, 0),
				Color(0.30, 0.26, 0.32), 3.0, true))
	return c


## One of her ponies: her face on a disc of her coat, her name and care level, then her score
## and the ribbon that score takes today.
func _pony_tile(holder: PanelContainer, pony: Dictionary) -> void:
	holder.custom_minimum_size = PONY_TILE
	var ok := bool(pony.get("eligible", true))
	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override(&"separation", 14)
	holder.add_child(body)
	body.add_child(_face(pony))
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override(&"separation", 2)
	body.add_child(column)
	var who := Label.new()
	who.text = _row_name(pony)
	who.clip_text = true
	who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	MenuStyleScript.style_label(who, 22, MenuStyleScript.COLOR_TITLE if ok else MenuStyleScript.COLOR_DIM)
	who.add_theme_font_override(&"font", MenuStyleScript.title_font())
	column.add_child(who)
	column.add_child(_care_pips(int(pony.get("level", 0))))
	var pts := Label.new()
	pts.text = score_text(pony)
	pts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if ok:
		pts.add_theme_font_override(&"font", MenuStyleScript.numeral_font())
		MenuStyleScript.style_label(pts, 32, MenuStyleScript.COLOR_VALUE)
	else:
		MenuStyleScript.style_label(pts, 18, MenuStyleScript.COLOR_DIM)
	body.add_child(pts)
	var place := place_of(pony)
	var ribbon := rosette(place, 48.0)
	ribbon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if place > 3:
		ribbon.modulate = Color(1, 1, 1, 0.35)
	body.add_child(ribbon)


## Her care level as five little hearts, filled to her level.
func _care_pips(level: int) -> Control:
	var pips := Control.new()
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.custom_minimum_size = Vector2(120, 18)
	pips.draw.connect(func() -> void:
		for i in PonyYield.MAX_LEVEL:
			var at := Vector2(8.0 + i * 22.0, 9.0)
			var on := i < level
			var col := Color(1.0, 0.55, 0.66) if on else Color(1, 1, 1, 0.16)
			pips.draw_circle(at + Vector2(-3.2, -2.0), 4.4, col)
			pips.draw_circle(at + Vector2(3.2, -2.0), 4.4, col)
			pips.draw_colored_polygon(PackedVector2Array([at + Vector2(-7.4, -0.6),
				at + Vector2(7.4, -0.6), at + Vector2(0, 8.0)]), col))
	return pips


## One filled heart, `px` across: the bond she gained.
func _heart(px: float) -> Control:
	var h := Control.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.custom_minimum_size = Vector2(px, px)
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.draw.connect(func() -> void:
		var col := Color(1.0, 0.55, 0.66)
		var r := px * 0.27
		h.draw_circle(Vector2(px * 0.5 - r * 0.8, px * 0.38), r, col)
		h.draw_circle(Vector2(px * 0.5 + r * 0.8, px * 0.38), r, col)
		h.draw_colored_polygon(PackedVector2Array([Vector2(px * 0.5 - r * 1.75, px * 0.45),
			Vector2(px * 0.5 + r * 1.75, px * 0.45), Vector2(px * 0.5, px * 0.92)]), col))
	return h


func _face(pony: Dictionary) -> Control:
	var coat: Color = pony.get("coat_color", PaintScript.CARD_FACE)
	var face: Texture2D = pony.get("portrait", null)
	var plate := TileStyleScript.disc(FACE_SIZE if face != null else ICON_SIZE, coat)
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if face != null:
		var pic := TextureRect.new()
		pic.texture = face
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.custom_minimum_size = Vector2(FACE_SIZE, FACE_SIZE)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.add_child(pic)
	else:
		var icon: Control = CatchIconScript.new()
		icon.kind = StringName(pony.get("race", &"earth"))
		icon.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.add_child(icon)
	return plate


## THE RESULT CARD: the big rosette, her face and name, the purse and the bond she gained.
func _build_card() -> void:
	var column := $Centre/Panel/Margin/Column as VBoxContainer
	_card = PanelContainer.new()
	_card.name = "Result"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_theme_stylebox_override(&"panel", HouseStyleScript.plate_box(16, 22.0))
	_card.visible = false
	column.add_child(_card)
	column.move_child(_card, column.get_node(^"Today").get_index() + 1)


func _fill_card() -> void:
	for child in _card.get_children():
		_card.remove_child(child)
		child.queue_free()
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override(&"separation", 40)
	_card.add_child(h)
	var place := int(_result.get("place", PonyShowScript.UNPLACED))
	var big := rosette(place, 150.0)
	if place > 3:
		big.modulate = Color(1, 1, 1, 0.6)
	h.add_child(big)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override(&"separation", 8)
	h.add_child(v)
	var who := HBoxContainer.new()
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	who.add_theme_constant_override(&"separation", 14)
	v.add_child(who)
	who.add_child(_face(_result))
	var name_label := Label.new()
	name_label.text = _row_name(_result)
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	HouseStyleScript.ink_label(name_label, 34, HouseStyleScript.CREAM)
	who.add_child(name_label)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", 22)
	v.add_child(line)
	var cat := Label.new()
	cat.text = "%s %d" % [PonyShowScript.category_name(int(_result.get("category", 0))),
		int(_result.get("score", 0))]
	cat.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	MenuStyleScript.style_label(cat, 22, MenuStyleScript.COLOR_NAME)
	line.add_child(cat)
	if int(_result.get("purse", 0)) > 0:
		line.add_child(TileStyleScript.price_tag(int(_result.get("purse", 0)), "", 30))
	if float(_result.get("bond_gain", 0.0)) > 0.0:
		var bond := HBoxContainer.new()
		bond.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bond.add_theme_constant_override(&"separation", 4)
		bond.add_child(_heart(22.0))
		var plus := Label.new()
		plus.text = "bond up"
		plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		MenuStyleScript.style_label(plus, 20, Color(1.0, 0.70, 0.78))
		bond.add_child(plus)
		bond.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(bond)


func _empty_card() -> PanelContainer:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size = Vector2(PONY_TILE.x * 2.0 + 12.0, 0.0)
	card.add_theme_stylebox_override(&"panel", HouseStyleScript.plate_box(16, 22.0))
	var words := Label.new()
	words.text = EMPTY_TEXT
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	HouseStyleScript.ink_label(words, 26, HouseStyleScript.CREAM)
	card.add_child(words)
	return card


# --- input ------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not _open or not event.is_pressed():
		return
	if event.is_action(&"ui_cancel"):
		close()
	elif event.is_action(&"ui_up"):
		move_selection(-2)
	elif event.is_action(&"ui_down"):
		move_selection(2)
	elif event.is_action(&"ui_left"):
		move_selection(-1)
	elif event.is_action(&"ui_right"):
		move_selection(1)
	elif event.is_action(&"ui_accept"):
		confirm()
	else:
		return
	get_viewport().set_input_as_handled()


func hovered_index() -> int:
	return _hovered


func close_button_node() -> Button:
	return _close


func point_at_row(index: int) -> void:
	if index < 0 or index >= _row_count():
		return
	if index == _selected and index == _hovered:
		return
	_hovered = index
	if index != _selected:
		_selected = index
		MenuStyleScript.tick_move()
	refresh()


func take_row(index: int) -> void:
	point_at_row(index)
	if _selected == index:
		confirm()
