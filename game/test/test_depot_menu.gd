extends GutTest
## The Depot menu draws and emits. It never touches the ledger, the wallet or the state.

const DepotMenuScene := preload("res://ui/depot_menu.tscn")
const LedgerScript := preload("res://systems/ledger.gd")

var _menu: DepotMenu = null


func before_each() -> void:
	_menu = DepotMenuScene.instantiate()
	add_child_autofree(_menu)
	_menu.can_open = func() -> bool: return true
	_menu.bits_provider = func() -> int: return 900
	_menu.rows_provider = func() -> Array[Dictionary]:
		var rows: Array[Dictionary] = []
		rows.append({"uid": &"stock_shy#000001", "name": "Pony", "stock": true, "credit": 300})
		rows.append({"uid": &"trixie#000002", "name": "Trixie", "stock": false, "credit": 4000})
		return rows
	_menu.statement_provider = func() -> Array[String]:
		return LedgerScript.new().statement_lines("Moonbeam", 1, 0, 2)


func test_it_opens_and_closes_and_reports_which_it_is() -> void:
	assert_false(_menu.is_open())
	assert_true(_menu.open())
	assert_true(_menu.is_open())
	_menu.close()
	assert_false(_menu.is_open())


func test_it_refuses_to_open_over_another_menu() -> void:
	_menu.can_open = func() -> bool: return false
	assert_false(_menu.open())
	assert_false(_menu.is_open())


func test_the_deliver_tab_lists_stock_first_then_named_with_their_credit() -> void:
	_menu.open()
	var rows: Array[Dictionary] = _menu.deliver_rows()
	assert_eq(rows.size(), 2)
	assert_true(bool(rows[0]["stock"]), "the crowd is offered first")
	assert_eq(int(rows[1]["credit"]), 4000)


func test_confirming_a_row_emits_the_uid_and_pays_for_nothing_itself() -> void:
	_menu.open()
	watch_signals(_menu)
	_menu.confirm()
	assert_signal_emitted_with_parameters(_menu, "deliver_requested", [&"stock_shy#000001"])


## I5, final-review.md I3: the Tabs strip is a row of clickable Buttons now, one per
## DepotMenu.TAB_NAMES, the same MouseRows-armed shape casino_menu.gd's own strip has.
func test_clicking_a_tab_button_switches_to_it() -> void:
	_menu.open()
	var buttons: Array[Button] = []
	for child in _menu.get_node("Centre/Panel/Margin/Column/Tabs").get_children():
		var button := child as Button
		if button != null:
			buttons.append(button)
	assert_eq(buttons.size(), DepotMenu.TAB_NAMES.size())
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	buttons[DepotMenu.Tab.STATEMENT].gui_input.emit(event)
	assert_eq(_menu.tab(), DepotMenu.Tab.STATEMENT,
		"a click on Statement must open the statement, not just select the pens list")


func test_the_pay_tab_offers_amounts_the_wallet_can_actually_cover() -> void:
	_menu.open()
	_menu.switch_tab(1)
	assert_eq(_menu.tab(), DepotMenu.Tab.PAY)
	for amount in _menu.pay_amounts():
		assert_lte(amount, 900, "the menu never offers to spend bits she does not have")
	assert_gt(_menu.pay_amounts().size(), 0)


func test_confirming_a_pay_row_emits_the_amount() -> void:
	_menu.open()
	_menu.switch_tab(1)
	watch_signals(_menu)
	var first: int = _menu.pay_amounts()[0]
	_menu.confirm()
	assert_signal_emitted_with_parameters(_menu, "pay_requested", [first])


func test_the_statement_tab_repeats_the_ledger_without_editing_it() -> void:
	_menu.open()
	_menu.switch_tab(2)
	assert_eq(_menu.tab(), DepotMenu.Tab.STATEMENT)
	var lines: Array[String] = _menu.statement_provider.call()
	assert_true("\n".join(lines).contains("Sponsorship balance"))


func test_no_string_the_menu_draws_carries_a_dash() -> void:
	_menu.open()
	for tab in [DepotMenu.Tab.DELIVER, DepotMenu.Tab.PAY, DepotMenu.Tab.STATEMENT]:
		_menu.set_tab(tab)
		for line in _menu.drawn_lines():
			assert_false(line.contains("--"), "'%s' carries a double hyphen" % line)
			assert_false(line.contains(char(0x2014)), "'%s' carries an em dash" % line)


func test_an_empty_pen_shows_a_note_rather_than_an_empty_box() -> void:
	_menu.rows_provider = func() -> Array[Dictionary]: return []
	_menu.open()
	assert_eq(_menu.deliver_rows().size(), 0)
	assert_true("\n".join(_menu.drawn_lines()).contains(DepotMenu.EMPTY_TEXT))


# --- Ruling 9: a named pony costs a second press -------------------------------------------

func test_a_named_pony_asks_before_she_is_handed_over() -> void:
	_menu.open()
	watch_signals(_menu)
	_menu.move_selection(1)
	assert_false(bool(_menu.deliver_rows()[_menu.selected_index()]["stock"]),
		"sanity: the cursor is on the named row")
	assert_true(_menu.confirm(), "the press does something")
	assert_true(_menu.is_confirming(), "...and what it does is ask")
	assert_signal_not_emitted(_menu, "deliver_requested",
		"nobody is handed over on the first press")
	var lines: Array[String] = _menu.drawn_lines()
	assert_eq(lines.size(), 2, "the question is the only thing on screen")
	assert_true(lines[0].contains("Trixie"), "and it says who it is about")


func test_the_cursor_starts_on_no_so_a_double_press_keeps_her() -> void:
	_menu.open()
	watch_signals(_menu)
	_menu.move_selection(1)
	_menu.confirm()
	assert_eq(_menu.selected_index(), 1, "the refusal is what is under the cursor")
	_menu.confirm()
	assert_false(_menu.is_confirming(), "the question is answered")
	assert_signal_not_emitted(_menu, "deliver_requested",
		"a second press on the heels of the first keeps her, which is the point")


func test_answering_yes_hands_her_over() -> void:
	_menu.open()
	watch_signals(_menu)
	_menu.move_selection(1)
	_menu.confirm()
	_menu.move_selection(-1)
	assert_eq(_menu.selected_index(), 0, "up moves onto the yes row")
	assert_true(_menu.confirm())
	assert_false(_menu.is_confirming())
	assert_signal_emitted_with_parameters(_menu, "deliver_requested", [&"trixie#000002"])


func test_a_stock_pony_still_goes_on_one_press() -> void:
	_menu.open()
	watch_signals(_menu)
	assert_true(_menu.confirm())
	assert_false(_menu.is_confirming(), "the crowd is not worth a second press")
	assert_signal_emitted_with_parameters(_menu, "deliver_requested", [&"stock_shy#000001"])


func test_changing_tab_drops_the_question() -> void:
	_menu.open()
	_menu.move_selection(1)
	_menu.confirm()
	assert_true(_menu.is_confirming())
	_menu.switch_tab(1)
	_menu.switch_tab(-1)
	assert_false(_menu.is_confirming(), "walking away from the counter is an answer too")


func test_the_confirm_rows_carry_no_dash() -> void:
	_menu.open()
	_menu.move_selection(1)
	_menu.confirm()
	for line in _menu.drawn_lines():
		assert_false(line.contains("--"), "'%s' carries a double hyphen" % line)
		assert_false(line.contains(char(0x2014)), "'%s' carries an em dash" % line)


# --- the cursor cannot address a row that is not there ---------------------------------------

## The row list is rebuilt from the pens on every refresh and it SHRINKS. Without the clamp
## in refresh(), delivering the last pony left _selected pointing past the end of the list
## and the next press read a row that was not there.
func test_the_cursor_is_clamped_back_onto_the_list_when_the_pens_empty() -> void:
	_menu.open()
	_menu.move_selection(1)
	assert_eq(_menu.selected_index(), 1)
	_menu.rows_provider = func() -> Array[Dictionary]:
		var rows: Array[Dictionary] = []
		rows.append({"uid": &"stock_shy#000001", "name": "Pony", "stock": true, "credit": 300})
		return rows
	_menu.refresh()
	assert_eq(_menu.selected_index(), 0, "the cursor comes back onto a row that exists")
	watch_signals(_menu)
	_menu.confirm()
	assert_signal_emitted_with_parameters(_menu, "deliver_requested", [&"stock_shy#000001"])


## Array.sort_custom() is not stable, so six stock ponies at one credit each could come back
## in a different order from one refresh to the next, and the cursor addresses a row by
## INDEX. The uid tiebreak makes the order total, so there is exactly one answer.
func test_rows_of_equal_credit_come_back_in_one_fixed_order() -> void:
	var uids: Array[StringName] = [&"stock_shy#000006", &"stock_bold#000002",
		&"stock_curious#000004", &"stock_shy#000001", &"stock_bold#000005",
		&"stock_curious#000003"]
	_menu.rows_provider = func() -> Array[Dictionary]:
		var rows: Array[Dictionary] = []
		for uid: StringName in uids:
			rows.append({"uid": uid, "name": "Pony", "stock": true, "credit": 300})
		return rows
	_menu.open()
	var first: Array[String] = []
	for row in _menu.deliver_rows():
		first.append(String(row["uid"]))
	var sorted_uids: Array[String] = first.duplicate()
	sorted_uids.sort()
	assert_eq(first, sorted_uids, "equal rows are ordered by the one thing that is unique")
	for i in 5:
		var again: Array[String] = []
		for row in _menu.deliver_rows():
			again.append(String(row["uid"]))
		assert_eq(again, first, "and the same list comes back every time it is asked for")


# --- what tells two members of the crowd apart -----------------------------------------------

func test_a_stock_row_draws_the_coat_word_the_provider_hands_over() -> void:
	_menu.rows_provider = func() -> Array[Dictionary]:
		var rows: Array[Dictionary] = []
		rows.append({"uid": &"stock_shy#000001", "name": "Pony", "stock": true,
			"coat": "Butter", "credit": 300})
		rows.append({"uid": &"stock_shy#000002", "name": "Pony", "stock": true,
			"coat": "Sky", "credit": 300})
		return rows
	_menu.open()
	var lines: Array[String] = _menu.drawn_lines()
	assert_eq(lines.size(), 2)
	assert_ne(lines[0], lines[1], "two members of the crowd are not two identical rows")
	assert_true(lines[0].contains("Butter Pony"))
	assert_true(lines[1].contains("Sky Pony"))


func test_a_provider_with_no_coat_word_draws_the_bare_name() -> void:
	_menu.open()
	assert_true(_menu.drawn_lines()[0].begins_with("Pony"),
		"no coat on the row is the name on its own, which is what it drew before")


# --- Ruling 12: the Pay tab honours what the ledger will accept -------------------------------

func test_the_pay_tab_never_offers_more_than_the_ledger_will_take() -> void:
	_menu.payable_provider = func() -> int: return 250
	_menu.open()
	_menu.switch_tab(1)
	var amounts: Array[int] = _menu.pay_amounts()
	assert_gt(amounts.size(), 0, "there is still something to pay")
	for amount in amounts:
		assert_lte(amount, 250,
			"the ledger caps every payment at payable(); a bigger row would be trimmed")
	assert_eq(amounts[amounts.size() - 1], 250, "and the last row is exactly what it will take")


func test_a_paid_balance_offers_nothing_to_pay() -> void:
	_menu.payable_provider = func() -> int: return 0
	_menu.open()
	_menu.switch_tab(1)
	assert_eq(_menu.pay_amounts().size(), 0,
		"nothing owed, nothing to pay")
	assert_true("\n".join(_menu.drawn_lines()).contains(DepotMenu.EMPTY_PAY_TEXT))


## A counter that really delivers: each deliver_requested takes her out of the pens, pays her
## handler's share into the wallet and her credit off the balance, as ranch.gd does.
func _live_counter() -> Dictionary:
	var state := {"bits": 900, "owed": 20000, "rows": [
		{"uid": &"stock_a#000001", "name": "Pony", "stock": true, "credit": 300, "rarity": 0},
		{"uid": &"stock_b#000002", "name": "Pony", "stock": true, "credit": 300, "rarity": 0},
		{"uid": &"rarity#000003", "name": "Rarity", "stock": false, "credit": 1200, "rarity": 2},
		{"uid": &"trixie#000004", "name": "Trixie", "stock": false, "credit": 4000, "rarity": 3},
	]}
	_menu.bits_provider = func() -> int: return int(state["bits"])
	_menu.balance_provider = func() -> int: return int(state["owed"])
	_menu.rows_provider = func() -> Array[Dictionary]:
		var rows: Array[Dictionary] = []
		for r: Dictionary in state["rows"]:
			rows.append(r)
		return rows
	_menu.deliver_requested.connect(func(uid: StringName) -> void:
		for r: Dictionary in state["rows"]:
			if r["uid"] == uid:
				state["rows"].erase(r)
				state["bits"] = int(state["bits"]) + LedgerScript.handler_share(int(r["credit"]))
				state["owed"] = int(state["owed"]) - int(r["credit"])
				break
		_menu.refresh())
	return state


## Deliver the pony named `who` the way a player does: her tile, and "yes" if she asks.
func _deliver(who: String) -> void:
	var rows: Array[Dictionary] = _menu.deliver_rows()
	for i in rows.size():
		if String(rows[i]["name"]) == who:
			_menu.take_row(i)
			if _menu.is_confirming():
				_menu.take_row(0)
			return
	fail_test("no %s in the pens" % who)


## G7 (playtest ledger), FS6.2: "the Depot pays out per tile with a counter sound; the total
## lands on the balance." Three deliveries give three roll-ups, one after another, each ending
## on a counter tick, and then ONE change of the balance by their sum; the wallet and the
## balance on screen end at the totals.
func test_three_deliveries_roll_up_one_by_one_and_land_once_on_the_balance() -> void:
	var state := _live_counter()
	assert_true(_menu.open())
	assert_eq(_menu.wallet_text(), "You have 900 bits")
	assert_eq(_menu.owed_text(), "20000 owed")
	watch_signals(_menu)
	var paid := 0
	var cleared := 0
	for who in ["Pony", "Rarity", "Trixie"]:
		var credit := 0
		for r: Dictionary in _menu.deliver_rows():
			if String(r["name"]) == who:
				credit = int(r["credit"])
				break
		_deliver(who)
		paid += LedgerScript.handler_share(credit)
		cleared += credit
	assert_eq(_menu.payout_count(), 3, "three roll-ups queued, one per delivered tile")
	assert_eq(_menu.wallet_text(), "You have 900 bits", "nothing lands before the roll-ups run")
	# One by one: the second has not started while the first is still counting.
	_menu.advance_payout(DepotMenu.PAYOUT_ROLL * 0.5)
	assert_gt(_menu.payout_figure(0), 0, "the first tile is counting up")
	assert_lt(_menu.payout_figure(0), LedgerScript.handler_share(300))
	assert_eq(_menu.payout_figure(1), 0, "the second waits its turn")
	assert_signal_emit_count(_menu, "counter_ticked", 0)
	var waited := 0.0
	while _menu.payout_busy() and waited < 10.0:
		_menu.advance_payout(1.0 / 60.0)
		waited += 1.0 / 60.0
	assert_false(_menu.payout_busy(), "the payout finishes")
	assert_signal_emit_count(_menu, "counter_ticked", 3, "one counter tick per tile")
	assert_signal_emit_count(_menu, "balance_landed", 1, "the total lands once")
	assert_signal_emitted_with_parameters(_menu, "balance_landed", [paid, cleared])
	assert_eq(_menu.wallet_text(), "You have %d bits" % (900 + paid))
	assert_eq(_menu.owed_text(), "%d owed" % (20000 - cleared))
	assert_eq(int(state["bits"]), 900 + paid, "and that is what the wallet holds")


## The roll-up counts on her tile: a card over the tile she was delivered from, with her name
## on it, not a number floating somewhere on the panel.
func test_the_roll_up_counts_on_the_tile_she_left_from() -> void:
	_live_counter()
	_menu.open()
	await wait_frames(3)
	var tile := _menu.row_nodes()[0] as Control
	var at := tile.get_global_rect()
	_deliver("Pony")
	var cards := _menu.payout_cards()
	assert_eq(cards.size(), 1)
	_menu.advance_payout(0.01)
	var card := cards[0] as Control
	assert_true(card.visible)
	assert_almost_eq(card.get_global_rect().get_center().x, at.get_center().x, 2.0)
	assert_almost_eq(card.get_global_rect().get_center().y, at.get_center().y, 2.0)
	var words := card.find_children("*", "Label", true, false).map(
		func(l: Node) -> String: return (l as Label).text)
	assert_has(words, "Pony", "her name is on the card")


## A refused delivery (she is racing, or has her mark) pays nothing, so nothing rolls up.
func test_a_refused_delivery_rolls_nothing_up() -> void:
	_menu.balance_provider = func() -> int: return 20000
	_menu.open()
	_menu.take_row(0)
	assert_eq(_menu.payout_count(), 0, "the fixture's counter never takes her")


## G8 (playtest ledger), FS8.3: "rarity shapes on the Depot tiles": every pony's tile carries
## her rarity's shape (common circle, uncommon diamond, rare star, legendary crown), not
## colour alone.
func test_every_pony_tile_carries_her_rarity_shape() -> void:
	_menu.rows_provider = func() -> Array[Dictionary]:
		var rows: Array[Dictionary] = []
		for r in [[&"stock_a#000001", "Pony", true, 300, 0], [&"applejack#000002", "Applejack", false, 480, 1],
				[&"rarity#000003", "Rarity", false, 1200, 2], [&"trixie#000004", "Trixie", false, 4000, 3]]:
			rows.append({"uid": r[0], "name": r[1], "stock": r[2], "credit": r[3], "rarity": r[4]})
		return rows
	_menu.open()
	var rows: Array[Dictionary] = _menu.deliver_rows()
	var tiles := _menu.get_node(^"Centre/Panel/Margin/Column/Scroll/Rows").get_children()
	assert_eq(tiles.size(), rows.size())
	for i in rows.size():
		var glyphs := (tiles[i] as Node).find_children("*", "Control", true, false).filter(
			func(n: Node) -> bool: return n is RarityGlyph)
		assert_eq(glyphs.size(), 1, "one shape on %s's tile" % rows[i]["name"])
		if glyphs.size() == 1:
			assert_eq((glyphs[0] as RarityGlyph).shape(), RarityGlyph.shape_of(int(rows[i]["rarity"])))


# --- P8: the colour loop at the counter (playtest 2026-11-08 items 4, 9, 70) ----------------

func _tile_words(tile: Node) -> String:
	var parts: Array[String] = []
	for l in tile.find_children("*", "Label", true, false):
		parts.append((l as Label).text)
	return " | ".join(parts)


func test_a_blank_drifter_reads_as_a_drifter_with_only_a_fee() -> void:
	_menu.rows_provider = func() -> Array[Dictionary]:
		var rows: Array[Dictionary] = []
		rows.append({"uid": &"stock_shy#000001", "name": "Pony", "stock": true, "credit": 0,
			"blank": true})
		rows.append({"uid": &"stock_shy#000002", "name": "Daisy Dot", "stock": true, "credit": 300,
			"bloomed": true})
		return rows
	_menu.open()
	var tiles := _menu.row_nodes()
	var blank := _tile_words(tiles[0])
	var bloomed := _tile_words(tiles[1])
	assert_true(blank.contains("Lost pony, no mark"), "the blank one says so: %s" % blank)
	assert_true(blank.contains("+%d now" % LedgerScript.BLANK_INTAKE_FEE), "and pays the fee now")
	assert_true(blank.contains("%d after Bloom" % LedgerScript.delivery_credit(0, true, false)),
		"and says what she is worth once she Blooms (A3): %s" % blank)
	assert_true(bloomed.contains("counts toward the quota"), "a pony with her mark says she counts: %s" % bloomed)
	assert_true(bloomed.contains("-300 debt"))


func test_a_named_stallion_is_he_at_the_counter() -> void:
	_menu.rows_provider = func() -> Array[Dictionary]:
		var rows: Array[Dictionary] = []
		rows.append({"uid": &"braeburn#000003", "name": "Braeburn", "stock": false,
			"credit": 480, "kind": "braeburn", "she": "he"})
		return rows
	_menu.open()
	var tile := _tile_words(_menu.row_nodes()[0])
	assert_true(tile.contains("Nine times he said Appleloosa"), "his own line, and he is a he: %s" % tile)
	assert_false(tile.contains("she"), "not she")
	_menu.confirm()
	assert_eq(_menu.drawn_lines()[1], "No, he stays here")


func test_the_pay_tab_shows_the_quota_and_the_collection_day() -> void:
	_menu.quota_provider = func() -> Dictionary:
		return {"delivered": 1, "quota": 2, "day": 4, "days_left": 2, "balance": 24000,
			"closed": false, "first": true}
	_menu.open()
	assert_eq(_menu.quota_card_text(), "", "not on the Deliver tab")
	_menu.set_tab(DepotMenu.Tab.PAY)
	var text := _menu.quota_card_text()
	assert_true(text.contains("1 of 2"), "the quota as a count: %s" % text)
	assert_true(text.contains("Requisition"), "the daily Requisition (OVERHAUL M3)")
	assert_true(text.contains("in 2 days"))
	assert_false(text.contains("--"), "no double hyphen")
	var bar := _menu.find_child("QuotaBar", true, false) as ProgressBar
	assert_not_null(bar, "the quota is a bar too")
	assert_eq(bar.value, 1.0)
	assert_eq(bar.max_value, 2.0)


func test_a_paid_balance_says_how_the_account_closes() -> void:
	var paid: Dictionary = DepotMenu.quota_lines({"delivered": 0, "quota": 2, "day": 7,
		"days_left": 1, "balance": 0, "closed": false})
	assert_true(String(paid["rule"]).contains("closes on collection day"))
	var closed: Dictionary = DepotMenu.quota_lines({"delivered": 3, "quota": 2, "day": 10,
		"days_left": 3, "balance": 0, "closed": true})
	assert_true(String(closed["rule"]).contains("Account closed"))
	assert_true(String(closed["headline"]).contains("Requisition met"))


## P8, playtest 2026-11-08 item 69: one press sends every Bloomed Drifter, and nobody else.
func test_deliver_all_sends_only_the_bloomed_drifters() -> void:
	_menu.rows_provider = func() -> Array[Dictionary]:
		return [
			{"uid": &"a", "name": "A", "stock": true, "bloomed": true, "credit": 300},
			{"uid": &"b", "name": "B", "stock": true, "blank": true, "credit": 0},
			{"uid": &"c", "name": "C", "stock": true, "bloomed": true, "credit": 300},
			{"uid": &"d", "name": "Rarity", "stock": false, "credit": 1200},
		] as Array[Dictionary]
	_menu.open()
	var sent: Array = []
	_menu.deliver_requested.connect(func(uid: StringName) -> void: sent.append(uid))
	assert_eq(_menu.bloomed_rows().size(), 2)
	_menu.deliver_all_bloomed()
	assert_eq(sent, [&"a", &"c"])


# --- A3: the first blank Drifter asks, once --------------------------------------------------

func _blank_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	rows.append({"uid": &"stock_shy#000001", "name": "Ash Puff", "stock": true, "credit": 0,
		"blank": true})
	rows.append({"uid": &"stock_shy#000002", "name": "Bay Leaf", "stock": true, "credit": 0,
		"blank": true})
	return rows


func test_the_first_blank_drifter_asks_once_with_what_waiting_is_worth() -> void:
	var asked := [false]
	_menu.rows_provider = _blank_rows
	_menu.blank_question_provider = func() -> bool: return not asked[0]
	_menu.blank_question_answered.connect(func() -> void: asked[0] = true)
	_menu.open()
	watch_signals(_menu)
	assert_true(_menu.confirm())
	assert_true(_menu.is_confirming(), "the first blank asks")
	var lines: Array[String] = _menu.drawn_lines()
	assert_true(lines[0].contains("Ash Puff") and lines[0].contains("%d bits" % LedgerScript.BLANK_INTAKE_FEE),
		lines[0])
	assert_true(lines[1].contains("Bloom"), "the other answer says to let her Bloom: %s" % lines[1])
	assert_eq(_menu.selected_index(), 1, "the cursor starts on waiting")
	_menu.confirm()
	assert_signal_not_emitted(_menu, "deliver_requested", "she stays")
	assert_true(asked[0], "the question has been answered")
	assert_true(_menu.confirm(), "the next blank press")
	assert_false(_menu.is_confirming(), "is not asked again")
	assert_signal_emitted(_menu, "deliver_requested", "and hands her over in one press")


## A5: Marigold always says the quota on the Deliver tab.
func test_marigold_states_the_quota_at_the_counter() -> void:
	_menu.quota_provider = func() -> Dictionary:
		return {"quota": 2, "day": 7, "delivered": 0, "balance": 25000}
	_menu.open()
	assert_eq(_menu.clerk_line(), "I need 2 color by dawn. You've brought 0!")
	_menu.rows_provider = func() -> Array[Dictionary]: return []
	_menu.refresh()
	assert_string_contains(_menu.clerk_line(), "I need 2 color by dawn")
