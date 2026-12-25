class_name RaceMenu
extends "res://ui/table_menu.gd"
## THE FORM GUIDE. The whole field of six, each runner's live price, and a stake.
##
## BACK ANY RUNNER (plan 2026-12-08 C1; a friend "could only bet on Cheerilee"). She still
## enters one of her own ponies on the rail (lane 1, the gold card; the arrows on it swap
## which), and she may back ANY of the six to win: her own or one of the Company's five. With
## nobody penned, the house runs its own reserve on the rail and the bet is on a Company
## field. This reverses the 2026-08-31 "your pony is your bet" rule.
##
## THE ODDS ARE PUSHED IN WITH THE ROWS, NOT WORKED OUT HERE. ranch.gd builds the field each
## pony would run in, asks RaceCard.decimal_odds() for her price and hands the number over
## in her row; this file never sees a PonyInstance, never reads a pen, and cannot compute a
## price of its own that disagrees with the one the race settles at. Same split as every
## other menu in this project.
##
## THE STAKE IS A DRAWN ROW NOW, sitting under the last pony. It used to be a seventh
## cursor position past six lanes with nothing printed under it, which is a control nobody
## found; left and right move it while the cursor is on it, and so does confirm, because a
## player who presses the confirm key on a row called "Stake" should not get silence.

const RaceCardScript := preload("res://systems/race_card.gd")

const TITLE := "Racing"
const EMPTY_TEXT := "Nobody is standing in your pens. Catch a pony and move her in."

## PaintScript is NOT re-declared here: table_menu.gd already carries it and GDScript
## refuses a const that shadows one declared on the parent class. Same reason
## WHEEL_FOOTER had to have a distinct name from TableMenu's own FOOTER.

# --- the form guide, in stage local pixels -----------------------------------------------------
## The whole field of six at once (C1: every runner is a bet, so none may hide below a
## scroll). Cards are a little shorter than the old five-card guide's so six fit the screen.
## The window still scrolls if a field ever had more.
const CARDS_VISIBLE := 6
const CARD_SIZE := Vector2(1080.0, 82.0)
const CARD_LEFT := 20.0
const CARD_TOP := 150.0
const CARD_PITCH := 90.0
const STAKE_PITCH := 96.0
const CHIP_RADIUS := 32.0
const CARD_PAGE := Rect2(40.0, 20.0, 1040.0, 400.0)

## THE TRACK STRIP over the cards (Fable AAA round 5: "the race guide wants silks colours and
## a track strip with the runners' portraits"): the field loaded into a starting gate on the
## dirt, each runner's face over her stall door in her silks with her number, the rail and the
## finish post beyond.
const TRACK := Rect2(20.0, 6.0, 1080.0, 134.0)
const STALL_W := 118.0
const GATE_SHOWN := 6
## A runner's silks by her place on the card: the colour of her stall door, her saddle cloth
## and the stripe down her card.
static func silks_colour(index: int) -> Color:
	return PaintScript.race_silks(index)

## Where each thing on a card sits, measured from the card's own left edge (P8 S8 rebuild,
## after Inside Track's form board: her face, her name and form, her chance, her price).
const SILKS_X := 14.0
const PORTRAIT := 78.0
const NAME_X := 128.0
const SPIRITS_X := 128.0
const CHANCE_X := 560.0
const CHANCE_WIDTH := 240.0
const ODDS_X := 840.0
const ODDS_SIZE := Vector2(210.0, 64.0)

## A pony with no coat in her row. See ranch.gd's NAMED_COAT for why a named character has no
## colour to read; this is also what a gate that builds a bare entrant dictionary gets.
const FALLBACK_COAT := Color(0.70, 0.70, 0.74)
const FALLBACK_MANE := Color(0.52, 0.52, 0.58)

enum Tab { ENTER, CARD }

## Emitted when she places a bet: `uid` is the pony she enters on the rail (empty for the
## house field), `lane` the runner the stake backs. ranch.gd takes the stake, runs the card and
## settles at `lane`.
signal race_requested(uid: StringName, stake: int, lane: int)

## Injected by ranch.gd: what is standing in the pens, as
## [{"uid", "name", "happiness", "odds", "chance"}]. The ponies she can ENTER.
var entrants_provider := Callable()

## Injected by ranch.gd: func(uid) -> the six lanes of the field `uid` would run in (empty uid:
## the house field), each {"lane", "name", "player", "house", "odds", "chance", "happiness",
## "rank", "field", "coat", "mane", "portrait"}. The runners she can BACK.
var field_provider := Callable()

var _tab: int = Tab.ENTER
var _entrant: StringName = &""
## Which of her penned ponies runs on the rail: an index into entrants().
var _entry := 0


func _ready() -> void:
	super._ready()


## THE GUIDE IS AS TALL AS ITS CARDS (Fable AAA round 3, #9: "the race guide's lower 40% is
## empty purple"). TableMenu pads the Rows column with an empty hit holder per row for tables
## that draw their rows on the stage; the guide's cards and stake chips take their clicks on
## the stage itself (stage_hit_rects()), so those holders were only blank height under the
## stake row. Only the printed result lines stay.
func refresh() -> void:
	_memo_frame = -1  # a refresh says something changed: ask again
	super.refresh()
	if _rows == null:
		return
	var keep: int = printed_lines().size()
	# The last refresh's holders are only queued for deletion: skip them, they go this frame.
	var kids: Array[Node] = []
	for child in _rows.get_children():
		if not child.is_queued_for_deletion():
			kids.append(child)
	for i in range(keep, kids.size()):
		_rows.remove_child(kids[i])
		kids[i].queue_free()
	_rows.visible = keep > 0


func title_text() -> String:
	return TITLE


## I5, final-review.md I3: the bracket text itself is now MouseRows.tab_strip()'s job (see
## table_menu.gd's refresh()); this is only the note beside it.
func tab_names() -> Array[String]:
	return ["Form guide", "The card"]


func tabs_text() -> String:
	return "the house keeps %.1f bits of every 100" % (RaceCardScript.TAKEOUT * 100.0)


func tab() -> int:
	return _tab


func set_tab(value: int) -> void:
	_tab = clampi(value, Tab.ENTER, Tab.CARD)
	_selected = 0
	refresh()


## Left and right switch tabs everywhere except on the stake row, where they move the
## stake. The footer says so, and the row itself says so.
func switch_tab(step: int) -> void:
	if _tab == Tab.ENTER and _on_stake_row():
		_step_stake(step)
		# tick_move(), not tick_page(): a stake nudge is the same gesture confirm() ticks
		# below, and the same one move_selection() ticks on every other table
		# (slots_menu.gd, wheel_menu.gd, blackjack_menu.gd). This is not a page turn.
		MenuStyleScript.tick_move()
		return
	# On her own card, left and right swap which of her ponies runs (C1).
	if _tab == Tab.ENTER and _selected == RaceCardScript.PLAYER_LANE and can_swap_entry():
		step_entry(step)
		return
	set_tab(posmod(_tab + step, Tab.CARD + 1))
	MenuStyleScript.tick_page()


## ONE BUILD A FRAME (lag pass, 2026-12-21: the racing screen sat at 38 fps on the dev PC with
## nothing moving). entrants() and cards() each ask the ranch to rebuild the field, and the
## screen asks a dozen times a frame; the answer is kept for the frame it was built in.
const MEMO_MS := 150
var _memo_at := 0
var _memo_frame := -1
var _memo_entrants: Array[Dictionary] = []
var _memo_cards: Array[Dictionary] = []
var _memo_cards_uid: StringName = &"<none>"


func _memo_fresh() -> void:
	# (The world stands still behind the guide, so the field is priced again a few times a second, for the faces still to
	# come, and not at every frame of it.)
	var f := Engine.get_process_frames()
	if _memo_frame < 0 or f != _memo_frame and Time.get_ticks_msec() - _memo_at > MEMO_MS:
		_memo_at = Time.get_ticks_msec()
		_memo_frame = f
		_memo_entrants = _build_entrants()
		_memo_cards_uid = &"<none>"


func entrants() -> Array[Dictionary]:
	_memo_fresh()
	return _memo_entrants.duplicate()


func _build_entrants() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not entrants_provider.is_valid():
		return out
	for entry in entrants_provider.call():
		out.append(entry as Dictionary)
	return out


## The pony she is entering on the rail, or empty when nobody is penned (the house field).
func entry_uid() -> StringName:
	var list: Array[Dictionary] = entrants()
	if list.is_empty():
		return &""
	return StringName(list[clampi(_entry, 0, list.size() - 1)].get("uid", &""))


func entry_index() -> int:
	return _entry


func can_swap_entry() -> bool:
	return entrants().size() > 1


## Swap the pony on the rail to the next (or previous) of hers. The field's prices move with
## her; the lane she backed stays picked.
func step_entry(step: int) -> void:
	_memo_frame = -1
	var n: int = entrants().size()
	if n <= 1:
		return
	_entry = posmod(_entry + step, n)
	MenuStyleScript.tick_move()
	refresh()


## THE FIELD ON THE CARD: six lanes, lane order, from ranch.gd's field_provider.
func cards() -> Array[Dictionary]:
	_memo_fresh()
	var uid := entry_uid()
	if uid != _memo_cards_uid:
		_memo_cards_uid = uid
		_memo_cards = []
		if field_provider.is_valid():
			for entry in field_provider.call(uid):
				_memo_cards.append(entry as Dictionary)
	return _memo_cards.duplicate()


func selected_entrant_uid() -> StringName:
	return _entrant


## ONE ROW PER PONY: her name, what she pays, and the only thing about her the player can
## change before the off. A hungry pony is a slow pony, and her spirits are the visible half
## of that.
##
## ONE SPACE, NOT A PADDED COLUMN (Ruling 26). This line shipped as "%-16s pays %s   spirits
## %d of 10", which pads the name to sixteen CHARACTERS and then claims a column. The panel
## draws in a proportional font, so sixteen characters is a different width on every row and
## the "column" is ragged wherever two names differ in shape. A comma reads as a sentence,
## costs no alignment that was ever really there, and leaves a short name a short row.
func form_lines() -> Array[String]:
	var out: Array[String] = []
	for entry in cards():
		out.append("%s pays %s, spirits %d of 10" % [
			String(entry.get("name", "Pony")),
			RaceCardScript.odds_text(float(entry.get("odds", 0.0))),
			roundi(float(entry.get("happiness", 0.0)) * 10.0)])
	return out


func drawn_lines() -> Array[String]:
	var lines: Array[String] = []
	match _tab:
		Tab.ENTER:
			lines.append(chips_line())
			lines.append(keys_line())
			lines.append_array(result_block())
			var form: Array[String] = form_lines()
			if form.is_empty():
				lines.append(EMPTY_TEXT)
				return lines
			lines.append_array(form)
			lines.append_array(stake_lines())
		Tab.CARD:
			lines.append("Six lanes. Yours runs on the rail, lane %d, every time."
				% (RaceCardScript.PLAYER_LANE + 1))
			lines.append("The five others belong to Cloudsdale and are kept at")
			lines.append("exactly %d per cent morale. It is in the staff handbook."
				% roundi(RaceCardScript.COMPANY_HAPPINESS * 100.0))
			lines.append("")
			lines.append("Back any runner to win, yours or theirs. She pays her")
			lines.append("odds if she takes it and nothing if she does not.")
			lines.append("No pony in a pen? The house runs %s on the rail."
				% String(RaceCardScript.HOUSE_RUNNER["name"]))
			lines.append("")
			lines.append("Odds come from her speed, her stamina, her spirit and")
			lines.append("how happy she is. A hungry pony is a slow pony.")
			lines.append("The house keeps %.1f bits of every 100 wagered."
				% (RaceCardScript.TAKEOUT * 100.0))
	return lines


## The rows the cursor may sit on: one per pony, plus the stake under them. Zero when
## nobody is in a pen, so confirming an empty guide cannot reach a signal.
func row_count() -> int:
	if _tab != Tab.ENTER:
		return 0
	var n: int = cards().size()
	# Cards, the stake row, and the Place bet button (item 46).
	return n + 2 if n > 0 else 0


func stage_size() -> Vector2:
	if _tab == Tab.CARD:
		return Vector2(STAGE_WIDTH, 440.0)
	var shown: int = mini(cards().size(), CARDS_VISIBLE)
	return Vector2(STAGE_WIDTH, CARD_TOP + CARD_PITCH * float(maxi(shown, 1)) + 96.0)


## The first entrant the window is showing. Scrolls only as far as it must to keep the cursor
## on screen, so a short field never scrolls at all.
##
## A WINDOW OF ITS OWN, NOT THE CURSOR'S (playtest 2026-12-07 item 9: "it wouldn't let him bet
## on anyone but Cheerilee"). It used to be worked out from the cursor, so stepping onto the
## stake row scrolled the cards to the end of the list, and the click areas of the cards
## below the window lay over the stake chips: clicking a chip picked whichever hidden pony
## sat under it. The window moves only to keep a keyboard cursor on a card in view, or by the
## mouse wheel; only the cards in it can be clicked.
var _scroll := 0


func first_visible_card() -> int:
	var total: int = cards().size()
	if total <= CARDS_VISIBLE:
		return 0
	return clampi(_scroll, 0, total - CARDS_VISIBLE)


## MORE PONIES THAN FIT: a gold chevron at the list's right edge, pointing up over the first
## card when some are above the window and down under the last when some are below.
func _paint_more_arrows(ci: Control, first: int, total: int) -> void:
	var x: float = CARD_LEFT + CARD_SIZE.x + 22.0
	if first > 0:
		var y: float = CARD_TOP + 14.0
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 12.0, y + 10.0),
			Vector2(x + 12.0, y + 10.0), Vector2(x, y - 6.0)]), PaintScript.GOLD)
	if first + CARDS_VISIBLE < total:
		var y2: float = CARD_TOP + CARD_PITCH * float(CARDS_VISIBLE) - 24.0
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 12.0, y2 - 10.0),
			Vector2(x + 12.0, y2 - 10.0), Vector2(x, y2 + 6.0)]), PaintScript.GOLD)


func is_card_visible(index: int) -> bool:
	var first := first_visible_card()
	return index >= first and index < first + CARDS_VISIBLE


func scroll_cards(step: int) -> void:
	var total: int = cards().size()
	var before := first_visible_card()
	_scroll = clampi(before + step, 0, maxi(0, total - CARDS_VISIBLE))
	if _scroll != before:
		MenuStyleScript.tick_move()
		refresh()


func move_selection(step: int) -> void:
	super.move_selection(step)
	var before := first_visible_card()
	_keep_cursor_in_view()
	if first_visible_card() != before:
		refresh()


## A cursor on a card (the arrow keys) brings that card into the window.
func _keep_cursor_in_view() -> void:
	var total: int = cards().size()
	if _selected < 0 or _selected >= total:
		return
	var first := first_visible_card()
	if _selected < first:
		_scroll = _selected
	elif _selected >= first + CARDS_VISIBLE:
		_scroll = _selected - CARDS_VISIBLE + 1


func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if _open and _tab == Tab.ENTER and mb != null and mb.pressed \
			and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		scroll_cards(-1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(event)


## `index` is an ABSOLUTE entrant index; the window is subtracted here so every caller can
## think in entrants rather than in scroll positions.
func card_rect(index: int) -> Rect2:
	var slot: int = index - first_visible_card()
	var lift: float = 6.0 if index == _selected else 0.0
	return Rect2(Vector2(CARD_LEFT, CARD_TOP + CARD_PITCH * float(slot) - lift), CARD_SIZE)


func stake_chip_rect(index: int) -> Rect2:
	var shown: int = mini(cards().size(), CARDS_VISIBLE)
	var y: float = CARD_TOP + CARD_PITCH * float(shown) + 48.0
	var centre := Vector2(CARD_LEFT + 110.0 + CHIP_RADIUS + STAKE_PITCH * float(index), y)
	return Rect2(centre - Vector2(CHIP_RADIUS, CHIP_RADIUS) * 1.1,
		Vector2(CHIP_RADIUS, CHIP_RADIUS) * 2.2)


func card_page_rect() -> Rect2:
	return CARD_PAGE


## THE ROW FOR SELECTABLE POSITION `index`: an entrant's card, or the whole stake row for the
## one position past the last entrant (row_count() is cards().size() + 1 whenever the pens
## are not empty; see _on_stake_row()). Same list stage_hit_rects() walks, in the same order.
func row_rect(index: int) -> Rect2:
	var total: int = cards().size()
	if index < total:
		return card_rect(index)
	if index == total + 1:
		return bet_button_rect()
	var available: Array[int] = stakes()
	if available.is_empty():
		return Rect2()
	return stake_chip_rect(0).merge(stake_chip_rect(available.size() - 1))


## Every card and the whole card page are on the stage; the column keeps the two lines that
## are not pictures plus the last result.
func printed_lines() -> Array[String]:
	if _tab != Tab.ENTER:
		return [] as Array[String]
	# The chips and the stake are drawn on the stage now (P8 item 61: a keyboard sentence and
	# an invisible stake row were the worst of the old screen); only the last result is words.
	var lines: Array[String] = []
	lines.append_array(result_block())
	return lines


## The drawn line row zero sits on: the chips line, the keys line and whatever the last
## result printed all come first. See TableMenu.first_row_line_index() for what goes wrong
## without this.
func first_row_line_index() -> int:
	return printed_lines().size()


func focus_rect() -> Rect2:
	if _tab != Tab.ENTER or cards().is_empty():
		return Rect2()
	if _on_stake_row():
		if stakes().is_empty():
			return Rect2()
		return to_viewport(stake_chip_rect(clampi(stake_index(), 0, stakes().size() - 1)))
	if _on_bet_row():
		return to_viewport(bet_button_rect())
	return to_viewport(card_rect(clampi(_selected, 0, cards().size() - 1)))


func focused_id() -> StringName:
	if _tab != Tab.ENTER or cards().is_empty():
		return &""
	if _on_stake_row():
		return StringName("stake:%d" % stake_index())
	if _on_bet_row():
		return &"bet"
	return StringName("entrant:%d" % clampi(_selected, 0, cards().size() - 1))


func paint(ci: Control) -> void:
	var font: Font = ThemeDB.fallback_font
	var t: float = anim_time()

	if _tab == Tab.CARD:
		var page: Array[String] = drawn_lines()
		PaintScript.plate(ci, CARD_PAGE, font, "", page)
		return

	var field: Array[Dictionary] = cards()
	if field.is_empty():
		# THE EMPTY STATE IS A PICTURE PLUS THE SENTENCE, not the sentence alone. A player who
		# has caught nothing yet is the player who most needs to be told what to do next.
		PaintScript.draw_room(ci, Rect2(STAGE_WIDTH * 0.5 - 110.0, 20.0, 220.0, 150.0), 4)
		PaintScript.text(ci, font, Vector2(STAGE_WIDTH * 0.5, 214.0), EMPTY_TEXT,
			MenuStyleScript.ROW_SIZE, MenuStyleScript.COLOR_DIM,
			HORIZONTAL_ALIGNMENT_CENTER, -1.0)
		return

	_paint_track(ci, field, t)
	var first: int = first_visible_card()
	_paint_more_arrows(ci, first, field.size())
	for index: int in range(first, mini(first + CARDS_VISIBLE, field.size())):
		var entry: Dictionary = field[index]
		var card: Rect2 = card_rect(index)
		var picked: bool = index == _selected
		var silks: Color = silks_colour(index)
		# Her own runner's card is warmer than the Company's, so the rail reads as hers.
		var felt: Color = PaintScript.FELT
		if index == RaceCardScript.PLAYER_LANE and bool(entry.get("player", false)):
			felt = PaintScript.FELT.lerp(PaintScript.GOLD_DIM, 0.32)
		PaintScript.rounded(ci, card, 14.0, Color(felt, 1.0 if picked else 0.78),
			PaintScript.GOLD if picked else PaintScript.GOLD_DIM, 3.0 if picked else 2.0)
		# Her silks down the card's left edge, a stripe of her colour with a white pinstripe.
		PaintScript.rounded(ci, Rect2(card.position + Vector2(4.0, 4.0), Vector2(16.0, card.size.y - 8.0)),
			8.0, silks, silks.darkened(0.3), 1.0)
		ci.draw_line(card.position + Vector2(12.0, 10.0), card.position + Vector2(12.0, card.size.y - 10.0),
			Color(1.0, 1.0, 1.0, 0.6), 2.0, true)

		# HER FACE in a gold ring on a disc of her mane's colour (a coat-coloured disc lost a
		# white pony against it), her coat and mane as a swatch only until it is baked, and
		# her saddle cloth with her number at its foot.
		var coat: Color = entry.get("coat", FALLBACK_COAT)
		var mane: Color = entry.get("mane", FALLBACK_MANE)
		var centre: Vector2 = card.position + Vector2(SILKS_X + 14.0 + PORTRAIT * 0.5, card.size.y * 0.5)
		_paint_face(ci, centre, PORTRAIT * 0.44, entry, coat, mane)
		_saddle_cloth(ci, centre + Vector2(PORTRAIT * 0.34, PORTRAIT * 0.3), index, 15.0)

		var name_max: float = 420.0
		if index == RaceCardScript.PLAYER_LANE:
			name_max = _paint_rail_tag(ci, card, entry, t)
		# Fitted, never cut: "Twilight Spark" is not her name.
		PaintScript.label(ci, MenuStyleScript.title_font(),
			Rect2(card.position + Vector2(NAME_X, 6.0), Vector2(name_max + 4.0, 38.0)),
			String(entry.get("name", "Pony")), 28, MenuStyleScript.COLOR_TITLE,
			HORIZONTAL_ALIGNMENT_LEFT)
		# Her spirits as five hearts (a hungry pony is a slow pony), labelled.
		var spirits: float = clampf(float(entry.get("happiness", 0.0)), 0.0, 1.0) * 5.0
		PaintScript.text(ci, font, card.position + Vector2(SPIRITS_X, 70.0), "Spirits",
			MenuStyleScript.SUBTITLE_SIZE, MenuStyleScript.COLOR_DIM, HORIZONTAL_ALIGNMENT_LEFT,
			-1.0)
		for h: int in 5:
			var at := Rect2(card.position + Vector2(SPIRITS_X + 78.0 + 26.0 * float(h), 52.0),
				Vector2(22.0, 22.0))
			if float(h) + 0.5 <= spirits:
				IconSet.draw(ci, "suit_hearts", at)
			else:
				ci.draw_arc(at.get_center(), 8.0, 0.0, TAU, 16, PaintScript.GOLD_DIM, 2.0, true)

		# HER CHANCE, AS A NUMBER AND A BAR: what the odds are built from.
		var chance: float = clampf(float(entry.get("chance", 0.0)), 0.0, 1.0)
		PaintScript.text(ci, font, card.position + Vector2(CHANCE_X, 28.0), "Chance to win",
			MenuStyleScript.SUBTITLE_SIZE, MenuStyleScript.COLOR_DIM, HORIZONTAL_ALIGNMENT_LEFT,
			-1.0)
		# Right-aligned text needs its box's width, or it starts at the point and runs on.
		PaintScript.text(ci, MenuStyleScript.numeral_font(),
			card.position + Vector2(CHANCE_X, 30.0), "%d%%" % roundi(chance * 100.0),
			26, PaintScript.GOLD, HORIZONTAL_ALIGNMENT_RIGHT, CHANCE_WIDTH)
		var track := Rect2(card.position + Vector2(CHANCE_X, 44.0), Vector2(CHANCE_WIDTH, 16.0))
		PaintScript.rounded(ci, track, 8.0, PaintScript.FELT_DARK, PaintScript.GOLD_DIM, 1.0)
		PaintScript.rounded(ci, Rect2(track.position,
			Vector2(maxf(track.size.y, track.size.x * chance), track.size.y)), 8.0,
			PaintScript.BAND_COLORS[3], PaintScript.BAND_COLORS[3], 0.0)

		# HER PRICE ON A TICKET, wide enough for its words (the coin it sat on was not), in
		# RaceCard.odds_text()'s own wording, which test_published_payouts.gd parses.
		var ticket := Rect2(card.position + Vector2(ODDS_X, (card.size.y - ODDS_SIZE.y) * 0.5),
			ODDS_SIZE)
		PaintScript.rounded(ci, ticket, 10.0, PaintScript.GOLD, PaintScript.GOLD_DIM, 2.0)
		var odds := RaceCardScript.odds_text(float(entry.get("odds", 0.0)))
		PaintScript.label(ci, MenuStyleScript.numeral_font(), ticket.grow(-6.0), "pays " + odds,
			24, PaintScript.CARD_INK)

		# HER PACE AGAINST THIS FIELD, BEFORE THE BET (P9 item 48: "show it before the bet if
		# the pony is slow"): where her rating ranks among the six, as a coloured word.
		# Read off her chance against a fair share of the field, not her rating's place: the
		# ratings sit close, so every roster pony read "Slow, 6th of 6" at 13-16% (review of
		# the Lane B frames, 2026-11-10).
		var field_n: int = maxi(1, int(entry.get("field", 6)))
		if int(entry.get("rank", 0)) > 0:
			var share := float(entry.get("chance", 0.0)) * float(field_n)
			var pace: String = "Quick" if share >= 1.15 else ("Fair" if share >= 0.8 else "Slow")
			var tint: Color = Color(0.36, 0.7, 0.4) if pace == "Quick" else (Color(0.85, 0.65, 0.25) if pace == "Fair" else Color(0.85, 0.32, 0.3))
			var pill := Rect2(card.position + Vector2(SPIRITS_X + 262.0, 50.0), Vector2(110.0, 26.0))
			PaintScript.rounded(ci, pill, 14.0, tint, tint.darkened(0.3), 2.0)
			PaintScript.label(ci, MenuStyleScript.title_font(), pill, pace, 17, Color.WHITE)
		if index == _picked:
			# THE PICKED PONY: a gold frame and a tick, so the bet's target is never in doubt.
			PaintScript.rounded(ci, card.grow(3.0), 16.0, Color(0, 0, 0, 0), PaintScript.GOLD, 5.0)
			var tick := card.position + Vector2(card.size.x - 18.0, 14.0)
			ci.draw_circle(tick, 14.0, PaintScript.GOLD)
			ci.draw_polyline(PackedVector2Array([tick + Vector2(-6, 0), tick + Vector2(-1, 5),
				tick + Vector2(7, -5)]), PaintScript.CARD_INK, 3.5, true)
		if picked:
			PaintScript.focus_ring(ci, card, 14.0, t)

	# THE STAKE, OR WHERE TO GET ONE. A stake row nobody could see, under a sentence saying
	# there were no chips, was the old screen's whole failure (item 61).
	var shown: int = mini(field.size(), CARDS_VISIBLE)
	var row_y: float = CARD_TOP + CARD_PITCH * float(shown) + 6.0
	var available: Array[int] = stakes()
	var held: int = int(chips_provider.call()) if chips_provider.is_valid() else 0
	if available.is_empty():
		var note := Rect2(Vector2(CARD_LEFT, row_y), Vector2(CARD_SIZE.x, 72.0))
		PaintScript.rounded(ci, note, 14.0, Color(0.0, 0.0, 0.0, 0.3), PaintScript.GOLD_DIM, 2.0)
		IconSet.draw(ci, "coin", Rect2(note.position + Vector2(16.0, 10.0), Vector2(52.0, 52.0)))
		PaintScript.text(ci, MenuStyleScript.title_font(), note.position + Vector2(84.0, 46.0),
			"No bits to stake yet: sell gems or deliver a pony first.", 24,
			MenuStyleScript.COLOR_TITLE, HORIZONTAL_ALIGNMENT_LEFT, CARD_SIZE.x - 100.0)
		return
	PaintScript.text(ci, MenuStyleScript.title_font(), Vector2(CARD_LEFT + 4.0, row_y + 52.0),
		"Stake", 26, MenuStyleScript.COLOR_TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1.0)
	for i: int in available.size():
		var box: Rect2 = stake_chip_rect(i)
		var on: bool = i == stake_index()
		var centre: Vector2 = box.get_center() - Vector2(0.0, 4.0 if on else 0.0)
		round_chip(ci, centre, CHIP_RADIUS, PaintScript.CHIP_COLORS[i % PaintScript.CHIP_COLORS.size()],
			available[i], on)
		if _on_stake_row() and on:
			PaintScript.focus_ring(ci, box.grow(6.0), 40.0, t)
	PaintScript.text(ci, font, Vector2(CARD_LEFT + 110.0 + STAKE_PITCH * float(available.size()), row_y + 52.0),
		"%d bits held" % held, MenuStyleScript.SUBTITLE_SIZE, MenuStyleScript.COLOR_DIM,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0)
	# THE ONE BUTTON THAT BETS (item 46), saying what it will do.
	var bet := bet_button_rect()
	var ready_: bool = _picked >= 0 and _picked < field.size()
	PaintScript.rounded(ci, Rect2(bet.position + Vector2(0, 5), bet.size), 30.0,
		Color(0.35, 0.22, 0.05) if ready_ else Color(0, 0, 0, 0.3), Color(0, 0, 0, 0), 0.0)
	PaintScript.rounded(ci, bet, 30.0, PaintScript.GOLD if ready_ else Color(0.3, 0.22, 0.36),
		Color(1.0, 0.95, 0.8) if ready_ else PaintScript.GOLD_DIM, 3.0)
	var words := "Pick a runner"
	if ready_:
		words = "Place bet: %d on %s" % [selected_stake(), String(field[_picked].get("name", "her"))]
	PaintScript.label(ci, MenuStyleScript.title_font(), bet.grow(-10.0), words, 24,
		PaintScript.CARD_INK if ready_ else Color(1, 1, 1, 0.6))
	if _on_bet_row():
		PaintScript.focus_ring(ci, bet, 30.0, t)


static func _ordinal(n: int) -> String:
	match n:
		1:
			return "1st"
		2:
			return "2nd"
		3:
			return "3rd"
	return "%dth" % n


## A STAKE CHIP, ROUND (P9, playtest 2026-11-10 item 47: "squashed ovals, 200 overflows its
## chip"): a disc with six white edge marks, an inner ring, and the value sized to sit inside
## the inner ring whatever its digits. The picked one is lifted on a gold ring.
static func round_chip(ci: CanvasItem, c: Vector2, r: float, colour: Color, value: int, on: bool) -> void:
	ci.draw_circle(c + Vector2(0, 4), r, Color(0, 0, 0, 0.35))
	if on:
		ci.draw_circle(c, r + 7.0, PaintScript.GOLD)
	ci.draw_circle(c, r, colour.darkened(0.35))
	ci.draw_circle(c, r - 2.5, colour)
	for k: int in 6:
		var a: float = TAU * float(k) / 6.0 + PI / 6.0
		var dir := Vector2(cos(a), sin(a))
		ci.draw_line(c + dir * (r - 9.0), c + dir * (r - 2.5), Color(1, 1, 1, 0.9), 6.0, true)
	ci.draw_circle(c, r * 0.62, colour.lightened(0.15))
	ci.draw_arc(c, r * 0.62, 0.0, TAU, 40, Color(1, 1, 1, 0.75), 2.0, true)
	var digits := str(value)
	var size := 22 if digits.length() <= 2 else (18 if digits.length() == 3 else 15)
	var font: Font = MenuStyleScript.numeral_font()
	var ink: Color = Color.WHITE if colour.get_luminance() < 0.45 else PaintScript.CARD_INK
	var w := font.get_string_size(digits, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	ci.draw_string(font, c + Vector2(-w * 0.5, font.get_ascent(size) * 0.36), digits,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)


## THE RAIL CARD'S BADGE: a gold "Your pony" pill beside her name (silver "House runner" on a
## house field), and when she has more than one pony penned, the two swap arrows. Returns how
## wide her name may draw so it stops short of both.
const TAG_SIZE := 16
const SWAP_RADIUS := 17.0
const SWAP_X := Vector2(470.0, 516.0)
const SWAP_Y := 26.0


func _paint_rail_tag(ci: Control, card: Rect2, entry: Dictionary, t: float) -> float:
	var hers: bool = bool(entry.get("player", false))
	var words: String = "Your pony" if hers else "House runner"
	var font: Font = MenuStyleScript.title_font()
	var name_font_w: float = font.get_string_size(String(entry.get("name", "Pony")),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	var tag_w: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_SIZE).x + 22.0
	var limit: float = (SWAP_X.x - SWAP_RADIUS - 10.0) if can_swap_entry() else 540.0
	var name_max: float = minf(name_font_w, limit - NAME_X - tag_w - 10.0)
	var pill := Rect2(card.position + Vector2(NAME_X + name_max + 10.0, 12.0), Vector2(tag_w, 26.0))
	var fill: Color = PaintScript.GOLD if hers else PaintScript.HOUSE_SILVER
	PaintScript.rounded(ci, pill, 13.0, fill, fill.darkened(0.35), 2.0)
	PaintScript.label(ci, font, pill.grow(-3.0), words, TAG_SIZE, PaintScript.CARD_INK)
	if can_swap_entry():
		for i: int in 2:
			var c: Vector2 = card.position + Vector2(SWAP_X[i], SWAP_Y)
			var lit: bool = _selected == RaceCardScript.PLAYER_LANE
			ci.draw_circle(c + Vector2(0, 2), SWAP_RADIUS, Color(0, 0, 0, 0.35))
			ci.draw_circle(c, SWAP_RADIUS, PaintScript.GOLD if lit else PaintScript.GOLD_DIM)
			var d: float = -1.0 if i == 0 else 1.0
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(7.0 * d, 0.0),
				c + Vector2(-5.0 * d, -8.0), c + Vector2(-5.0 * d, 8.0)]), PaintScript.CARD_INK)
	return maxf(60.0, name_max)


## The rail card's two swap arrows in stage space, or none when there is nothing to swap to.
func swap_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _tab != Tab.ENTER or not can_swap_entry() or cards().is_empty() \
			or not is_card_visible(RaceCardScript.PLAYER_LANE):
		return out
	var card: Rect2 = card_rect(RaceCardScript.PLAYER_LANE)
	for i: int in 2:
		var c: Vector2 = card.position + Vector2(SWAP_X[i], SWAP_Y)
		out.append(Rect2(c - Vector2(SWAP_RADIUS, SWAP_RADIUS) * 1.2,
			Vector2(SWAP_RADIUS, SWAP_RADIUS) * 2.4))
	return out


## Her face on a disc, or her coat and mane as two dots until the baker has her.
func _paint_face(ci: Control, centre: Vector2, radius: float, entry: Dictionary, coat: Color,
		mane: Color) -> void:
	var face: Texture2D = entry.get("portrait", null)
	var backdrop: Color = mane.darkened(0.25).lerp(PaintScript.FELT, 0.35)
	PaintScript.portrait_disc(ci, centre, radius, face, backdrop)
	if face == null:
		ci.draw_circle(centre + Vector2(-radius * 0.2, radius * 0.1), radius * 0.6, coat)
		ci.draw_circle(centre + Vector2(radius * 0.25, -radius * 0.2), radius * 0.45, mane)


## Her number on a square of her silks, white-edged, as a saddle cloth carries it.
func _saddle_cloth(ci: Control, centre: Vector2, index: int, half: float) -> void:
	var box := Rect2(centre - Vector2(half, half), Vector2(half, half) * 2.0)
	PaintScript.rounded(ci, Rect2(box.position + Vector2(0.0, 2.0), box.size), 5.0,
		Color(0.0, 0.0, 0.0, 0.35), Color(0, 0, 0, 0), 0.0)
	PaintScript.rounded(ci, box, 5.0, silks_colour(index), Color.WHITE, 2.0)
	PaintScript.label(ci, MenuStyleScript.numeral_font(), box.grow(-2.0), str(index + 1),
		int(half * 1.3), Color.WHITE if index != 2 else PaintScript.CARD_INK)


## THE GATE ON THE DIRT: grass and a rail behind, raked dirt in front, the field in a row of
## stalls at the left (her face over her door, the door in her silks with her number, the
## picked runner's stall lit) and the finish post with its chequered flag at the far right.
func _paint_track(ci: Control, field: Array[Dictionary], t: float) -> void:
	var r := TRACK
	PaintScript.rounded(ci, Rect2(r.position + Vector2(0.0, 5.0), r.size), 16.0,
		Color(0.0, 0.0, 0.0, 0.3), Color(0, 0, 0, 0), 0.0)
	PaintScript.rounded(ci, r, 16.0, Color(0.30, 0.56, 0.32), PaintScript.GOLD_DIM, 3.0)
	var dirt := Rect2(r.position.x + 3.0, r.position.y + r.size.y * 0.42, r.size.x - 6.0,
		r.size.y * 0.58 - 3.0)
	PaintScript.rounded(ci, dirt, 12.0, Color(0.66, 0.45, 0.28), Color(0, 0, 0, 0), 0.0)
	# Rake lines in the dirt, and the far rail: white posts and a white top bar on the grass.
	var y := dirt.position.y + 14.0
	while y < dirt.end.y - 6.0:
		ci.draw_line(Vector2(dirt.position.x + 10.0, y), Vector2(dirt.end.x - 10.0, y),
			Color(0.5, 0.32, 0.18, 0.4), 2.0, true)
		y += 14.0
	var rail_y: float = dirt.position.y - 4.0
	var x := r.position.x + 18.0
	while x < r.end.x - 10.0:
		ci.draw_line(Vector2(x, rail_y - 18.0), Vector2(x, rail_y + 2.0), Color(0.96, 0.96, 0.94), 3.0, true)
		x += 44.0
	ci.draw_line(Vector2(r.position.x + 10.0, rail_y - 16.0), Vector2(r.end.x - 10.0, rail_y - 16.0),
		Color(0.98, 0.98, 0.96), 4.0, true)
	# Bunting in the field's silks strung along the rail, swaying a little.
	var bx: float = r.position.x + 30.0
	var k := 0
	while bx < r.end.x - 110.0:
		var sway: float = sin(t * 2.0 + float(k) * 0.7) * 1.5
		var top_y: float = rail_y - 16.0
		ci.draw_colored_polygon(PackedVector2Array([Vector2(bx, top_y), Vector2(bx + 22.0, top_y),
			Vector2(bx + 11.0 + sway, top_y + 20.0)]), silks_colour(k))
		bx += 26.0
		k += 1
	# The finish post, and its flag.
	var post := Vector2(r.end.x - 70.0, dirt.end.y - 8.0)
	ci.draw_line(post, post - Vector2(0.0, r.size.y * 0.86), Color(0.98, 0.98, 0.96), 6.0, true)
	ci.draw_circle(post - Vector2(0.0, r.size.y * 0.86), 12.0, Color(0.86, 0.20, 0.26))
	ci.draw_circle(post - Vector2(0.0, r.size.y * 0.86), 6.0, Color(0.98, 0.98, 0.96))
	var flag := Rect2(post + Vector2(8.0, -r.size.y * 0.8), Vector2(48.0, 32.0))
	var wave: float = sin(t * 3.0) * 2.0
	for i in 4:
		for j in 3:
			var cell := Rect2(flag.position + Vector2(12.0 * i, 10.67 * j + wave * float(i) * 0.4),
				Vector2(12.0, 10.67))
			ci.draw_rect(cell, Color(0.1, 0.1, 0.12) if (i + j) % 2 == 0 else Color(0.98, 0.98, 0.96))
	# The gate: a stall per runner, as many as fit.
	var shown: int = mini(field.size(), GATE_SHOWN)
	var gate_left: float = r.position.x + 22.0
	var top: float = r.position.y + 10.0
	PaintScript.rounded(ci, Rect2(gate_left - 8.0, top, STALL_W * shown + 16.0, 14.0), 6.0,
		Color(0.92, 0.92, 0.95), Color(0.55, 0.55, 0.62), 2.0)
	for i: int in shown:
		var entry: Dictionary = field[i]
		var sx: float = gate_left + STALL_W * float(i)
		var picked: bool = i == _selected
		var silks: Color = silks_colour(i)
		var stall := Rect2(sx, top + 12.0, STALL_W, r.end.y - top - 22.0)
		if picked:
			PaintScript.rounded(ci, stall.grow(2.0), 10.0, Color(PaintScript.GOLD, 0.25 + 0.1 * sin(t * 4.0)),
				Color(0, 0, 0, 0), 0.0)
		# Her face over the door, then the door in front of her.
		var coat: Color = entry.get("coat", FALLBACK_COAT)
		var mane: Color = entry.get("mane", FALLBACK_MANE)
		var face_at := Vector2(stall.get_center().x, stall.position.y + 38.0)
		_paint_face(ci, face_at, 32.0, entry, coat, mane)
		var door := Rect2(sx + 12.0, stall.position.y + 60.0, STALL_W - 24.0, stall.end.y - stall.position.y - 60.0)
		PaintScript.rounded(ci, door, 6.0, silks, silks.darkened(0.35), 2.0)
		ci.draw_line(door.position + Vector2(6.0, 10.0), Vector2(door.end.x - 6.0, door.position.y + 10.0),
			Color(1.0, 1.0, 1.0, 0.5), 2.0, true)
		_saddle_cloth(ci, door.get_center() + Vector2(0.0, 6.0), i, 16.0)
		# The stall's posts.
		for px: float in [sx, sx + STALL_W]:
			ci.draw_line(Vector2(px, top + 8.0), Vector2(px, stall.end.y + 4.0), Color(0.92, 0.92, 0.95), 6.0, true)
			ci.draw_line(Vector2(px + 2.0, top + 8.0), Vector2(px + 2.0, stall.end.y + 4.0), Color(0.6, 0.6, 0.68), 1.5, true)


## PICK HER, PICK A STAKE, THEN PLACE THE BET (P9, playtest 2026-11-10 item 46: one click
## on a pony card placed the bet, and the owner bet by accident while picking a stake). A card
## only picks the pony; a chip only picks the stake; the Place bet button is the one thing
## that bets, and it says what it will do.
func confirm() -> bool:
	if _tab != Tab.ENTER:
		return false
	var list: Array[Dictionary] = cards()
	if list.is_empty():
		return false
	if _on_stake_row():
		_step_stake(1)
		# A stake nudge, not a bet: the same tick a stake shift makes everywhere else on
		# this table (see switch_tab() and move_selection() on the other tables).
		MenuStyleScript.tick_move()
		return true
	if _on_bet_row():
		return place_bet()
	if _selected < 0 or _selected >= list.size() or selected_stake() <= 0:
		return false
	_picked = _selected
	MenuStyleScript.tick_move()
	refresh()
	return true


## Back the picked runner for the picked stake, with her pony (or the house) on the rail.
## False with nothing picked or no bits.
func place_bet() -> bool:
	var list: Array[Dictionary] = cards()
	if _picked < 0 or _picked >= list.size() or selected_stake() <= 0:
		return false
	_entrant = entry_uid()
	MenuStyleScript.tick_confirm()
	_sound_call(&"play", [&"chip_clink"])
	race_requested.emit(_entrant, selected_stake(), picked_lane())
	return true


## The runner the bet is on: a card index, or -1 before one is picked.
var _picked := -1


func picked_index() -> int:
	return _picked


## The lane of the picked runner (its own "lane" key, which is its card index on a real field),
## or -1 before one is picked.
func picked_lane() -> int:
	var list: Array[Dictionary] = cards()
	if _picked < 0 or _picked >= list.size():
		return -1
	return int(list[_picked].get("lane", _picked))


func open() -> bool:
	_memo_frame = -1
	_picked = -1
	_scroll = 0
	_entry = clampi(_entry, 0, maxi(0, entrants().size() - 1))
	return super.open()


func _on_stake_row() -> bool:
	var n: int = cards().size()
	return n > 0 and _selected == n


func _on_bet_row() -> bool:
	var n: int = cards().size()
	return n > 0 and _selected == n + 1


## The Place bet button, in stage space: right of the stake chips.
func bet_button_rect() -> Rect2:
	var shown: int = mini(cards().size(), CARDS_VISIBLE)
	var y: float = CARD_TOP + CARD_PITCH * float(shown) + 18.0
	return Rect2(Vector2(CARD_LEFT + CARD_SIZE.x - BET_SIZE.x, y), BET_SIZE)


const BET_SIZE := Vector2(400.0, 64.0)


func _step_stake(step: int) -> void:
	var available: Array[int] = stakes()
	if available.is_empty():
		return
	set_stake_index(posmod(stake_index() + step, available.size()))


## THE CARD TAB IS READING MATTER: row_count() already answers 0 there, so this returns empty
## on its own with no special case.
## Every card, then each stake chip on its own (a click on a chip takes THAT stake, not the
## next one), then the Place bet button.
func stage_hit_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _tab != Tab.ENTER:
		return out
	var n: int = cards().size()
	if n == 0:
		return out
	for i in n:
		# A card scrolled out of the window cannot be clicked: its rect would lie over the
		# stake chips below the window.
		out.append(card_rect(i) if is_card_visible(i) else Rect2())
	for i in stakes().size():
		out.append(stake_chip_rect(i))
	out.append(bet_button_rect())
	return out


## THE SWAP ARROWS SIT ON THE RAIL CARD, so they are asked before the card under them (the
## hit list answers the first rect that holds the point, and the card comes first in it).
func _on_stage_input(event: InputEvent) -> void:
	if _open and _stage != null and MouseRowsScript.is_left_click(event):
		var at: Vector2 = (event as InputEventMouseButton).position
		var arrows: Array[Rect2] = swap_rects()
		for i: int in arrows.size():
			if arrows[i].has_point(at):
				point_at_row(RaceCardScript.PLAYER_LANE)
				step_entry(-1 if i == 0 else 1)
				_stage.accept_event()
				return
	super._on_stage_input(event)


func on_stage_hit(index: int) -> void:
	var n: int = cards().size()
	var k: int = stakes().size()
	if index < n:
		take_row(index)
	elif index < n + k:
		point_at_row(n)
		set_stake_index(index - n)
		MenuStyleScript.tick_move()
	else:
		point_at_row(n + 1)
		place_bet()
