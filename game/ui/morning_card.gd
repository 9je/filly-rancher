class_name MorningCard
extends CanvasLayer
## THE MORNING REPORT (owner 2026-12-08: his friend "didnt fully understand ... why you gotta
## keep ponies and level them up and that you need to sleep to do that"). Sleep fast-forwards
## the pens, and the only thing that grows a pony is her Bloom; nothing on waking said so (a
## toast, "Good morning! Day N"). This card shows what the night did, pony by pony: who found
## her mark (a gold row, worth ten times as much at the Depot now), how far each other Drifter's
## Bloom came (a bar, last night's part lit), and who could not grow and why (hungry).
##
## THE MENU DRAWS AND EMITS; ranch.gd builds the rows (morning_rows()) and owns the pause
## wiring through opened/closed, like every other panel.
##
## A row: {name, kind: &"bloomed" | &"growing" | &"held", from, to (0..1), talent, reason,
## portrait (Texture2D or null), coat_color, race}.

const MenuStyleScript := preload("res://ui/menu_style.gd")
const MouseRowsScript := preload("res://ui/mouse_rows.gd")
const TileStyleScript := preload("res://ui/tile_style.gd")
const CatchIconScript := preload("res://ui/catch_icon.gd")
const PaintScript := preload("res://ui/casino_paint.gd")

signal opened()
signal closed()

## Rows shown before the rest fold into "and N more".
const MAX_ROWS := 6
const FACE := 56.0
const BAR := Vector2(220.0, 14.0)
const GOLD := Color(1.0, 0.80, 0.25, 1.0)
const GROWN := Color(0.55, 0.88, 0.45, 1.0)
const BEFORE := Color(1.0, 1.0, 1.0, 0.30)
const TRACK := Color(0.0, 0.0, 0.0, 0.35)

var _open := false
var _panel: PanelContainer
var _column: VBoxContainer
var _shown_rows: Array = []
var _title := ""
var _today := ""
var _penned := 0


func _ready() -> void:
	layer = 60
	# IT RUNS WHILE THE WORLD IS PAUSED: opening it pauses the tree (ranch.gd's menu wiring), and
	# a paused card hears neither the click nor the key that closes it (click-through
	# 2026-12-10: "Start the day" did nothing and the game sat behind it for good).
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.08, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(720.0, 0.0)
	MenuStyleScript.apply_panel(_panel)
	centre.add_child(_panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	_panel.add_child(margin)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override(&"separation", 12)
	margin.add_child(_column)


func is_open() -> bool:
	return _open


## Show the night's report. `day` is the morning's day number.
## `today`: what comes next (ranch.gd next_words), said large on it.
func show_report(day: int, rows: Array, today := "", penned := 0) -> bool:
	if _open:
		return false
	_penned = penned
	_today = today
	_title = title_for(day)
	_shown_rows = rows.duplicate()
	_build()
	_open = true
	visible = true
	opened.emit()
	MenuStyleScript.tick_open()
	return true


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	closed.emit()
	MenuStyleScript.tick_back()


## The words on the card, in order, for the tests.
func drawn_lines() -> Array[String]:
	var out: Array[String] = [_title]
	for r: Dictionary in _shown_rows.slice(0, MAX_ROWS):
		out.append(row_text(r))
	if _shown_rows.size() > MAX_ROWS:
		out.append(more_text(_shown_rows.size() - MAX_ROWS))
	out.append(footer_text(_shown_rows, _penned))
	if _today != "":
		out.append(today_text(_today))
	return out


## WHAT NOW (playtest 2026-12-25: "none of it's clear"): the same words the pause page and the trail have.
static func today_text(what: String) -> String:
	return "Today: %s" % what


static func row_text(r: Dictionary) -> String:
	match StringName(r.get("kind", &"growing")):
		&"bloomed":
			return "%s found her mark: %s!" % [r.get("name", "?"), r.get("talent", "?")]
		&"held":
			return "%s: %s" % [r.get("name", "?"), r.get("reason", "not growing")]
	var gained := int(round((float(r.get("to", 0.0)) - float(r.get("from", 0.0))) * 100.0))
	return "%s grew +%d%%" % [r.get("name", "?"), maxi(0, gained)]


static func more_text(n: int) -> String:
	return "and %d more" % n


## THE ONE LINE THAT TEACHES THE LOOP, shown every morning in the words the night just proved.
## (Rows are only for those who grow: with friends in the pens it said there was nopony.)
static func footer_text(rows: Array, penned := 0) -> String:
	if rows.is_empty() and penned > 0:
		return "Your ponies rest while you sleep."
	if rows.is_empty():
		return "Nopony in your pens. Bring one home: she makes gems while you sleep."
	for r: Dictionary in rows:
		if StringName(r.get("kind", &"")) == &"bloomed":
			return "A pony with her mark is ready for a family."
	return "Your ponies rest while you sleep."


func _build() -> void:
	for c in _column.get_children():
		c.queue_free()
	var title := Label.new()
	title.text = _title
	MenuStyleScript.apply_title(title)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(title)
	for r: Dictionary in _shown_rows.slice(0, MAX_ROWS):
		_column.add_child(_row(r))
	if _shown_rows.size() > MAX_ROWS:
		var more := Label.new()
		more.text = more_text(_shown_rows.size() - MAX_ROWS)
		MenuStyleScript.style_label(more, MenuStyleScript.SUBTITLE_SIZE, MenuStyleScript.COLOR_DIM)
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_column.add_child(more)
	var foot := Label.new()
	foot.text = footer_text(_shown_rows, _penned)
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MenuStyleScript.style_label(foot, MenuStyleScript.ROW_SIZE, MenuStyleScript.COLOR_VALUE)
	_column.add_child(foot)
	if _today != "":
		var plate := PanelContainer.new()
		plate.add_theme_stylebox_override(&"panel", TileStyleScript.box(true, false))
		var now := Label.new()
		now.text = today_text(_today)
		now.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		now.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		MenuStyleScript.style_label(now, MenuStyleScript.ROW_SIZE + 6, GOLD)
		plate.add_child(now)
		_column.add_child(plate)
	var go := MouseRowsScript.close_button("Start the day", func(_i: int) -> void: close())
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_column.add_child(go)


func _row(r: Dictionary) -> Control:
	var kind := StringName(r.get("kind", &"growing"))
	var holder := PanelContainer.new()
	holder.add_theme_stylebox_override(&"panel", TileStyleScript.box(kind == &"bloomed", false))
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 16)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(line)
	var plate := TileStyleScript.disc(FACE, r.get("coat_color", PaintScript.CARD_FACE))
	line.add_child(plate)
	var face: Texture2D = r.get("portrait", null)
	if face != null:
		var pic := TextureRect.new()
		pic.texture = face
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.custom_minimum_size = Vector2(FACE, FACE)
		plate.add_child(pic)
	else:
		var icon: Control = CatchIconScript.new()
		icon.kind = StringName(r.get("race", &"earth"))
		icon.custom_minimum_size = Vector2(FACE, FACE)
		plate.add_child(icon)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(words)
	var who := Label.new()
	who.text = String(r.get("name", "?"))
	MenuStyleScript.style_label(who, MenuStyleScript.ROW_SIZE, MenuStyleScript.COLOR_NAME)
	words.add_child(who)
	var what := Label.new()
	match kind:
		&"bloomed":
			what.text = "Found her mark: %s!" % r.get("talent", "?")
			MenuStyleScript.style_label(what, MenuStyleScript.SUBTITLE_SIZE, GOLD)
		&"held":
			what.text = String(r.get("reason", "Not growing"))
			MenuStyleScript.style_label(what, MenuStyleScript.SUBTITLE_SIZE, MenuStyleScript.COLOR_UNAFFORDABLE)
		_:
			what.text = "Bloom %d%%" % int(round(float(r.get("to", 0.0)) * 100.0))
			MenuStyleScript.style_label(what, MenuStyleScript.SUBTITLE_SIZE, MenuStyleScript.COLOR_DIM)
	words.add_child(what)
	# The night, drawn: last night's growth lit on the Bloom bar; a gold star for a mark.
	var art := Control.new()
	art.custom_minimum_size = Vector2(BAR.x + 70.0, FACE)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.draw.connect(_draw_progress.bind(art, r))
	line.add_child(art)
	return holder


func _draw_progress(art: Control, r: Dictionary) -> void:
	var kind := StringName(r.get("kind", &"growing"))
	var y := (art.size.y - BAR.y) * 0.5
	var bar := Rect2(Vector2(0.0, y), BAR)
	var from := clampf(float(r.get("from", 0.0)), 0.0, 1.0)
	var to := clampf(float(r.get("to", 0.0)), 0.0, 1.0)
	if kind == &"bloomed":
		from = minf(from, 1.0)
		to = 1.0
	art.draw_rect(bar, TRACK)
	art.draw_rect(Rect2(bar.position, Vector2(BAR.x * from, BAR.y)), BEFORE)
	var lit := GOLD if kind == &"bloomed" else GROWN
	art.draw_rect(Rect2(bar.position + Vector2(BAR.x * from, 0.0),
		Vector2(BAR.x * maxf(0.0, to - from), BAR.y)), lit)
	var tag := Vector2(BAR.x + 14.0, art.size.y * 0.5)
	if kind == &"bloomed":
		CatchIconScript.star(art, tag + Vector2(18.0, 0.0), 18.0, GOLD, Color(0.45, 0.30, 0.05))
	elif kind == &"growing" and to > from:
		var font := MenuStyleScript.numeral_font()
		art.draw_string(font, tag + Vector2(0.0, 8.0), "+%d%%" % int(round((to - from) * 100.0)),
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20, GROWN)


func _unhandled_input(event: InputEvent) -> void:
	if not _open or not event.is_pressed():
		return
	if event.is_action(&"ui_cancel") or event.is_action(&"ui_accept") or event.is_action(&"interact"):
		close()
		get_viewport().set_input_as_handled()


## THE GREETING COOLS (OVERHAUL M6, docs/ROT.md): cheerful to Day 4, then shorter each day.
static func title_for(day: int) -> String:
	if day <= 4:
		return "Good morning! Day %d" % day
	if day == 5:
		return "Morning. Day 5"
	if day == 6:
		return "Day 6."
	if day == 7:
		return "Color Day."
	return "Day %d." % day
