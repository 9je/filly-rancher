extends GutTest
## THE FORM GUIDE. The whole field of six with each runner's live odds, and a stake. She
## enters one of her penned ponies on the rail and may back ANY runner to win (plan
## 2026-12-08 C1; this reverses the 2026-08-31 "your pony is your bet" rule).
##
## The odds are PUSHED IN with the rows, not worked out here: ranch.gd builds each field and
## asks RaceCard for the price, so this file never sees a PonyInstance and cannot compute a
## number that disagrees with the one the race settles at.

const RaceMenuScene := preload("res://ui/race_menu.tscn")
const RaceCardScript := preload("res://systems/race_card.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")
const PaintScript := preload("res://ui/casino_paint.gd")
## The file already preloads the SCENE as RaceMenuScene; the SCRIPT is what carries
## CARDS_VISIBLE and the Tab enum.
const RaceMenuScript := preload("res://ui/race_menu.gd")

const COMPANY: Array[String] = ["Quarterly Dividend", "Stock Option", "Fully Vested",
	"Gross Margin", "Overtime"]

var _menu: RaceMenu = null
var _chips := 500
var _ponies: Array[Dictionary] = []


func _two_ponies() -> Array[Dictionary]:
	return [
		{"uid": &"a#000001", "name": "Bramble", "happiness": 0.5,
			"odds": 7.25, "chance": 0.1297},
		{"uid": &"b#000002", "name": "Pip", "happiness": 0.9,
			"odds": 4.10, "chance": 0.2293},
	]


## The six lanes `uid` would run in: her pony (or the house runner) on the rail, then the
## Company's five at fixed prices.
func _field(uid: StringName) -> Array[Dictionary]:
	var rail := {"lane": 0, "uid": uid, "name": "Petty Cash", "player": false, "house": true,
		"happiness": 0.5, "odds": 5.5, "chance": 0.17}
	for e: Dictionary in _ponies:
		if StringName(e["uid"]) == uid:
			rail = {"lane": 0, "uid": uid, "name": e["name"], "player": true,
				"happiness": e["happiness"], "odds": e["odds"], "chance": e["chance"]}
	var out: Array[Dictionary] = [rail]
	for i in COMPANY.size():
		out.append({"lane": i + 1, "uid": &"", "name": COMPANY[i], "player": false,
			"happiness": 0.5, "odds": 4.0 + float(i), "chance": 0.2 - 0.02 * float(i)})
	return out


func before_each() -> void:
	InputDeviceScript.reset()
	_chips = 500
	_ponies = _two_ponies()
	_menu = RaceMenuScene.instantiate()
	add_child_autofree(_menu)
	_menu.can_open = func() -> bool: return true
	_menu.chips_provider = func() -> int: return _chips
	_menu.entrants_provider = func() -> Array[Dictionary]: return _ponies
	_menu.field_provider = func(uid: StringName) -> Array[Dictionary]: return _field(uid)
	_menu.open()


func test_it_opens_on_the_form_guide() -> void:
	assert_eq(_menu.tab(), RaceMenu.Tab.ENTER)


func test_there_are_two_tabs() -> void:
	var seen := {}
	_menu.move_selection(1)  # off the rail card, where left and right swap her pony instead
	for i in 6:
		seen[_menu.tab()] = true
		_menu.switch_tab(1)
	assert_eq(seen.size(), 2, "two tabs: the form guide and the card")


## C1: THE WHOLE FIELD IS ON THE GUIDE, her pony on the rail and the Company's five, each with
## her own price.
func test_the_guide_shows_the_whole_field_with_every_price() -> void:
	var lines: Array[String] = _menu.form_lines()
	assert_eq(lines.size(), 6, "six lanes")
	assert_true(lines[0].contains("Bramble"), "her first pony runs on the rail")
	assert_true(lines[0].contains(RaceCardScript.odds_text(7.25)), lines[0])
	for i in COMPANY.size():
		assert_true(lines[i + 1].contains(COMPANY[i]))
		assert_true(lines[i + 1].contains(RaceCardScript.odds_text(4.0 + float(i))), lines[i + 1])


func test_a_stake_row_and_a_bet_button_sit_under_the_field() -> void:
	var drawn: Array[String] = _menu.drawn_lines()
	assert_eq(_menu.row_count(), 8, "six runners, the stake, and Place bet (P9 item 46)")
	assert_true(drawn[drawn.size() - 1].to_lower().contains("stake"))


## THE FRIEND'S BUG (plan C1: "could only bet on Cheerilee"): a Company runner can be backed.
func test_a_company_runner_can_be_backed() -> void:
	_menu.set_stake_index(1)
	_menu.move_selection(3)
	watch_signals(_menu)
	assert_true(_menu.confirm())
	assert_signal_not_emitted(_menu, "race_requested", "picking a runner is not a bet")
	assert_eq(_menu.picked_lane(), 3)
	assert_true(_menu.place_bet())
	assert_signal_emitted_with_parameters(_menu, "race_requested",
		[&"a#000001", _menu.stakes()[1], 3])


func test_backing_her_own_pony_still_works() -> void:
	_menu.on_stage_hit(0)
	assert_eq(_menu.picked_lane(), RaceCardScript.PLAYER_LANE)
	watch_signals(_menu)
	assert_true(_menu.place_bet())
	assert_signal_emitted_with_parameters(_menu, "race_requested",
		[&"a#000001", _menu.stakes()[0], RaceCardScript.PLAYER_LANE])
	assert_eq(_menu.selected_entrant_uid(), &"a#000001")


## Left and right on the rail card swap which of her ponies runs; the field follows.
func test_the_rail_card_swaps_which_pony_she_enters() -> void:
	assert_eq(_menu.entry_uid(), &"a#000001")
	assert_eq(_menu.selected_index(), 0)
	_menu.switch_tab(1)
	assert_eq(_menu.tab(), RaceMenu.Tab.ENTER, "left and right swap her runner, not the tab")
	assert_eq(_menu.entry_uid(), &"b#000002")
	assert_true(_menu.form_lines()[0].contains("Pip"))
	_menu.on_stage_hit(4)
	watch_signals(_menu)
	assert_true(_menu.place_bet())
	assert_signal_emitted_with_parameters(_menu, "race_requested",
		[&"b#000002", _menu.stakes()[0], 4])


func test_the_swap_arrows_exist_only_with_more_than_one_pony() -> void:
	assert_eq(_menu.swap_rects().size(), 2)
	_ponies = [_two_ponies()[0]]
	_menu.refresh()
	assert_eq(_menu.swap_rects().size(), 0)
	_menu.switch_tab(1)
	assert_eq(_menu.tab(), RaceMenu.Tab.CARD, "with one pony, left and right turn the tab")


## C1: NOBODY PENNED IS STILL A BET. The house runner takes the rail and the field is all
## Company; the bet goes out with an empty uid.
func test_with_no_penned_ponies_she_can_still_back_a_company_field() -> void:
	_ponies = []
	_menu.refresh()
	assert_eq(_menu.entry_uid(), &"")
	var lines: Array[String] = _menu.form_lines()
	assert_eq(lines.size(), 6)
	assert_true(lines[0].contains("Petty Cash"))
	_menu.on_stage_hit(2)
	watch_signals(_menu)
	assert_true(_menu.place_bet())
	assert_signal_emitted_with_parameters(_menu, "race_requested", [&"", _menu.stakes()[0], 2])


func test_without_a_field_it_says_so_and_bets_nothing() -> void:
	_menu.field_provider = Callable()
	_menu.refresh()
	watch_signals(_menu)
	assert_false(_menu.confirm())
	assert_signal_not_emitted(_menu, "race_requested")
	assert_true("\n".join(_menu.drawn_lines()).contains("pen"))


func test_the_stake_row_can_be_moved_with_left_and_right_and_with_confirm() -> void:
	_menu.move_selection(6)
	assert_eq(_menu.selected_index(), 6, "one past the last runner is the stake row")
	assert_eq(_menu.stake_index(), 0)
	_menu.switch_tab(1)
	assert_eq(_menu.tab(), RaceMenu.Tab.ENTER)
	assert_eq(_menu.stake_index(), 1)
	watch_signals(_menu)
	assert_true(_menu.confirm())
	assert_eq(_menu.stake_index(), 2, "confirm on the stake row steps it too")
	assert_signal_not_emitted(_menu, "race_requested")


func test_an_empty_purse_cannot_back_anybody() -> void:
	_chips = 0
	_menu.refresh()
	watch_signals(_menu)
	assert_false(_menu.confirm())
	assert_false(_menu.place_bet())
	assert_signal_not_emitted(_menu, "race_requested")


func test_the_card_tab_says_any_runner_can_be_backed() -> void:
	_menu.set_tab(RaceMenu.Tab.CARD)
	var drawn: String = "\n".join(_menu.drawn_lines())
	assert_true(drawn.contains("%.1f" % (RaceCardScript.TAKEOUT * 100.0)))
	assert_true(drawn.to_lower().contains("any runner"))


func test_the_table_furniture_is_on_this_panel_too() -> void:
	var drawn: String = "\n".join(_menu.drawn_lines())
	assert_true(drawn.contains(str(_chips)), "her bits are on the screen")
	assert_true(drawn.to_lower().contains("stake"))


func test_nothing_it_draws_carries_a_dash() -> void:
	for tab: int in [RaceMenu.Tab.ENTER, RaceMenu.Tab.CARD]:
		_menu.set_tab(tab)
		for line in _menu.drawn_lines():
			assert_false(line.contains("--") or line.contains("—"), line)


## ALL SIX CARDS ON THE STAGE AT ONCE, NONE OVERLAPPING: no runner hides below a scroll.
func test_the_six_cards_stack_on_the_stage_without_overlapping() -> void:
	var stage := Rect2(Vector2.ZERO, _menu.stage_size())
	assert_eq(RaceMenuScript.CARDS_VISIBLE, 6)
	for i: int in 6:
		assert_true(_menu.is_card_visible(i))
		assert_true(stage.encloses(_menu.card_rect(i)), "card %d leaves the stage" % i)
		if i > 0:
			assert_false(_menu.card_rect(i - 1).intersects(_menu.card_rect(i)),
				"cards %d and %d overlap" % [i - 1, i])
	assert_lte(_menu.stage_size().y, 800.0, "the guide still fits the screen")


func test_the_focus_walks_the_cards_and_then_the_stake() -> void:
	assert_eq(String(_menu.focused_id()), "entrant:0")
	_menu.move_selection(_menu.cards().size())
	assert_eq(String(_menu.focused_id()), "stake:%d" % _menu.stake_index())


## Playtest 2026-12-07 item 9: a click on a stake chip must never pick a runner.
func test_a_stake_click_never_picks_a_runner() -> void:
	_menu.on_stage_hit(3)
	assert_eq(_menu.picked_index(), 3, "the card clicked is the one picked")
	_menu.on_stage_hit(6 + 1)
	assert_eq(_menu.picked_index(), 3, "a stake chip leaves the pick alone")
	assert_eq(_menu.stake_index(), 1)
	for r: Rect2 in _menu.swap_rects():
		assert_true(_menu.card_rect(0).encloses(r), "the swap arrows sit on the rail card")
