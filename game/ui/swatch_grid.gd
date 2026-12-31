class_name SwatchGrid
extends GridContainer
## THE ROW OF BIG SWATCHES THAT REPLACED THE TINY ARROWS. The owner, on the first full
## playtest: the creation screen is "not industry standard". The `<` and `>` steppers are the
## thing she meant. Every character creator worth the name shows the whole palette at once
## and lets a pointer land on the colour it wants.
##
## ONE WIDGET, TWO SHAPES. With no labels it is a grid of colour swatches (coat, mane, eyes);
## with labels it is a grid of cards (mane style). Two widgets that differed by whether a
## Button carried text would be one widget with extra steps.
##
## NOTHING HERE TAKES KEYBOARD FOCUS. game/ui/creation_screen.gd runs its own cursor over
## these rows, exactly as every menu in this game does, and a focusable Button would take the
## arrow keys off it. The mouse is added; the keyboard is not traded.
##
## NO RANDOMNESS ANYWHERE. game/test/test_menu_sound.gd sweeps game/ui/ for a generator and
## this file has none: the order of the cells is the order of the palette it was handed.

const MenuStyleScript := preload("res://ui/menu_style.gd")

signal picked(index: int)

## In 1920x1080 base pixels, the size the project's canvas_items stretch is measured against.
## 56, not 72: C1's fix. The LOOK step's four grids stacked at 72 with 6 columns put the
## column at 1281 px in a 1080 px viewport (final-review.md, C1); 56 with 8 columns (4 for
## the mane-style cards) is the cheapest correct change that keeps every cell a real click
## target and brings the whole column back inside the base viewport.
const CELL_SIZE := Vector2(56.0, 56.0)
const CARD_SIZE := Vector2(168.0, 96.0)
## A picture card (set_icons): big enough to read a marking or a hat at a glance.
const PICTURE_SIZE := Vector2(76.0, 76.0)

const CELL_RADIUS := 8
const IDLE_BORDER := 2
const CHOSEN_BORDER := 5
const CURSOR_BORDER := 4

const DEFAULT_COLUMNS := 6

## The house style's three edges (game/ui/house_style.gd's palette, restated: a GridContainer
## script stays free of the HUD's helpers).
const PICK_GOLD := Color(0.98, 0.78, 0.25)
const HOVER_GOLD := Color(0.86, 0.66, 0.3)
const IDLE_PLUM := Color(0.36, 0.16, 0.42, 0.75)

var _colours: Array[Color] = []
var _labels: Array[String] = []
var _cells: Array[Button] = []
var _icons: Array[Texture2D] = []
var _selected := 0

## PAINT POTS, NOT SQUARES (Fable AAA round 4: "grids of square swatches with default
## borders"): a round grid draws every plain colour cell as a disc with a gloss on it.
var _round := false
## The side a picture card takes (set_icons), PICTURE_SIZE unless a caller asks otherwise.
var _picture_side := PICTURE_SIZE


## The side a plain color cell takes, CELL_SIZE unless a crowded step asks for less (set it
## before set_swatches).
var cell_side := CELL_SIZE


func set_round(on: bool) -> void:
	_round = on
	_restyle()
	for c in _cells:
		c.queue_redraw()


func is_round() -> bool:
	return _round


## The gloss on a pot: a soft white crescent at its upper left.
func _gloss(cell: Button) -> void:
	if not _round or cell.icon != null:
		return
	var s := cell.size
	var c := Vector2(s.x * 0.36, s.y * 0.32)
	var pts := PackedVector2Array()
	for k in 20:
		var a := TAU * float(k) / 20.0
		pts.append(c + Vector2(cos(a) * s.x * 0.15, sin(a) * s.y * 0.09).rotated(-0.6))
	cell.draw_colored_polygon(pts, Color(1.0, 1.0, 1.0, 0.45))


## THE KEYBOARD CURSOR, SEPARATE FROM THE PICK. -1 when nothing outside a mouse is pointing
## at this grid. creation_screen.gd's own cursor sets this as she moves the highlight with
## the arrow keys; it is not the chosen swatch (_selected) until Enter says so.
var _highlighted := -1


func _ready() -> void:
	if columns <= 0:
		columns = DEFAULT_COLUMNS


## Rebuild the grid on `colours`. `labels` is either empty (bare swatches) or the same length
## as `colours` (cards). A mismatched length is treated as empty rather than as an error: a
## palette and a label list of different sizes is a caller bug, and a half labelled grid is a
## worse way to find out about it than an unlabelled one.
func set_swatches(colours: Array[Color], labels: Array[String]) -> void:
	_colours = colours.duplicate()
	# NOT A TERNARY: GDScript 4.5's ternary operator drops the element type off both
	# branches even when they agree, so the assignment below sees a bare Array where the
	# declared type is Array[String] and refuses it at runtime.
	if labels.size() == colours.size():
		_labels = labels.duplicate()
	else:
		_labels = [] as Array[String]
	for child in get_children():
		remove_child(child)
		# free(), NOT queue_free(). A rebuilt grid's old Buttons are never referenced again
		# the instant they leave _cells below, and a deferred free left them as orphans GUT
		# still counted at the end of a synchronous test (test_swatch_grid.gd's own rebuild
		# test): freeing the moment they are detached is the same node lifetime with no gap
		# for a test's assertions to run inside.
		child.free()
	_cells = []
	for i in _colours.size():
		var cell := Button.new()
		cell.focus_mode = Control.FOCUS_NONE
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		# A card only where this cell has a real word on it; a one or two character mark
		# ("=" for "same as the mane") stays a plain swatch, so one labelled cell does not
		# blow every swatch in its row up to card size.
		var worded: bool = not _labels.is_empty() and _labels[i].length() > 2
		cell.custom_minimum_size = CARD_SIZE if worded else cell_side
		cell.text = _labels[i] if not _labels.is_empty() else ""
		cell.clip_text = true
		var index := i
		# M12, final-review.md M4: THE STANDARD MenuStyle TICK. Every other screen's rows
		# tick on the gesture that picks them; this grid was the one silent exception. Not
		# tick_confirm(): a click here is a pick within a screen still open, the tier
		# set_step()'s own tick_page() call is already in -- move_highlight()'s own tick, not
		# activate_highlight()'s.
		cell.pressed.connect(func() -> void:
			MenuStyleScript.tick_move()
			picked.emit(index))
		cell.draw.connect(_gloss.bind(cell))
		_cells.append(cell)
		add_child(cell)
	_restyle()


## PICTURE CARDS (PS7 item 6): each cell shows `icons[i]` (a baked render of the option) over
## its swatch colour. Called after set_swatches(); an empty list makes the cells plain again.
func set_icons(icons: Array[Texture2D], side: Vector2 = PICTURE_SIZE) -> void:
	_icons = icons.duplicate()
	_picture_side = side
	for i in _cells.size():
		var tex: Texture2D = _icons[i] if i < _icons.size() else null
		_cells[i].icon = tex
		_cells[i].expand_icon = tex != null
		_cells[i].icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_cells[i].vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		if tex != null:
			_cells[i].custom_minimum_size = _picture_side
	_restyle()


## One card's picture, the cards as they lie.
func set_icon(i: int, tex: Texture2D) -> void:
	if i < _icons.size():
		_icons[i] = tex
	_cells[i].icon = tex


## CARDS WITH A PICTURE BESIDE THE WORD (Fable AAA review round 1, #8: the race choices
## wanted a silhouette each). Unlike set_icons() the card keeps its size and its word; the
## picture sits at its left.
func set_card_icons(icons: Array[Texture2D]) -> void:
	for i in _cells.size():
		var tex: Texture2D = icons[i] if i < icons.size() else null
		_cells[i].icon = tex
		_cells[i].expand_icon = false
		_cells[i].icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_cells[i].vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		_cells[i].add_theme_constant_override(&"h_separation", 10)
		_cells[i].add_theme_constant_override(&"icon_max_width", 52)
		# Room for the picture as well as the whole word ("Earth pony" clipped at card size).
		if tex != null:
			_cells[i].custom_minimum_size = Vector2(CARD_SIZE.x + 56.0, CARD_SIZE.y)
			# And never narrower than what is on it ("Earth pon" at 150% text, owner 2026-12-24).
			_cells[i].clip_text = false
	_restyle()
	for cell in _cells:
		if cell.icon != null:
			cell.custom_minimum_size.x = maxf(cell.custom_minimum_size.x, cell.get_combined_minimum_size().x + 14.0)


func cell_count() -> int:
	return _cells.size()


func cell(index: int) -> Button:
	if index < 0 or index >= _cells.size():
		return null
	return _cells[index]


## Which cell is chosen. Wraps, exactly as StockPalette's own rows do and for the same
## reason: an off by one in a caller produces the wrong swatch rather than a read off the end.
func set_selected(index: int) -> void:
	if _colours.is_empty():
		_selected = 0
		return
	_selected = posmod(index, _colours.size())
	_restyle()


func selected() -> int:
	return _selected


## No cell chosen: a row of starting points (the creator's ready-made looks) is not a setting
## she is on until she picks one.
func clear_selection() -> void:
	# (Asked several times a frame while a color is dragged: every cell's style was made anew each time.)
	if _selected == -1:
		return
	_selected = -1
	_restyle()


## THE KEYBOARD CURSOR. Set by creation_screen.gd as its own _unhandled_input moves the
## highlight across whichever grid is the active region; -1 clears it (leaving the tree, or
## another region taking the cursor). Wraps like set_selected() when the grid is not empty,
## so a caller's off-by-one lands on a real cell rather than reading off the end.
func set_highlighted(index: int) -> void:
	_highlighted = -1 if (index < 0 or _colours.is_empty()) else posmod(index, _colours.size())
	_restyle()


func highlighted() -> int:
	return _highlighted


## THE SWATCH IS ITS OWN COLOUR IN EVERY STATE, and the STATE is the border. A hover that
## changed the fill would change the colour the player is trying to judge, which is the one
## thing a swatch may never do.
##
## THREE TIERS OF BORDER, WIDEST WINS. Chosen (CHOSEN_BORDER, gold) is what she picked;
## cursor (CURSOR_BORDER, the same hover gold at one tier down) is only where the keyboard
## is pointing right now and says nothing about what she picked; idle is everything else. A
## cell can be both at once (the cursor usually starts on the current pick), and chosen
## always wins the width so pressing an arrow key never reads as "she changed her coat".
func _restyle() -> void:
	for i in _cells.size():
		var chosen: bool = i == _selected
		var cursor: bool = i == _highlighted
		# ONLY THE CARDS THAT LOOK DIFFERENT NOW. Every pick in the creator asks this of every row, two or three times:
		# five new boxes for each of some 150 cards, 80 ms a time (2026-12-31).
		var looks := [chosen, cursor, _colours[i], i < _icons.size() and _icons[i] != null, _round,
			MenuStyleScript.font_px(MenuStyleScript.ROW_SIZE)]
		if _cells[i].get_meta(&"looks", []) == looks:
			continue
		_cells[i].set_meta(&"looks", looks)
		for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
			var box := StyleBoxFlat.new()
			box.bg_color = _colours[i]
			box.set_corner_radius_all(CELL_RADIUS)
			var border: int = IDLE_BORDER
			if chosen:
				border = CHOSEN_BORDER
			elif cursor:
				border = CURSOR_BORDER
			if state == &"hover" or state == &"pressed":
				border = maxi(border, CHOSEN_BORDER - 1)
			box.set_border_width_all(border)
			if i < _icons.size() and _icons[i] != null:
				box.set_content_margin_all(float(border) + 2.0)
			# THE CASINO'S CHIP EDGE (Fable AAA review round 1, #8: "a web-form creator"): every
			# swatch is ringed in plum so a pale coat still has an edge on cream paper, the pick
			# is ringed in gold with a gold glow, and the cursor or the pointer in a dimmer gold.
			box.border_color = PICK_GOLD if chosen \
				else (HOVER_GOLD if (cursor or state == &"hover") else IDLE_PLUM)
			box.set_corner_radius_all(CELL_RADIUS + 4)
			var picture: bool = i < _icons.size() and _icons[i] != null
			if _round and not picture:
				box.set_corner_radius_all(int(CELL_SIZE.x))
			if chosen:
				box.shadow_color = Color(PICK_GOLD, 0.55)
				box.shadow_size = 8
			else:
				box.shadow_color = Color(0, 0, 0, 0.18)
				box.shadow_size = 2
				box.shadow_offset = Vector2(0, 2)
			box.anti_aliasing = true
			_cells[i].add_theme_stylebox_override(state, box)
		MenuStyleScript.style_label_button(_cells[i])
		# Ink that reads on its own swatch: dark on a light card, white on a dark one.
		var ink := Color(0.2, 0.14, 0.24) if _colours[i].get_luminance() > 0.5 else Color.WHITE
		for key in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
			_cells[i].add_theme_color_override(key, ink)
		_cells[i].add_theme_constant_override(&"outline_size", 0)
