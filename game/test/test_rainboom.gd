extends GutTest
## RAINBOOM (plan 2026-12-08 C3): the crash point's maths, the payout, the ranch's stake-first
## order and its own check of a cash out against the crash, the menu's round, and its place in
## the lobby, the hall and on the House rules page.

const RainboomScript := preload("res://systems/rainboom.gd")
const RanchScript := preload("res://world/ranch.gd")
const GameStateScript := preload("res://systems/game_state.gd")
const CasinoMenuScript := preload("res://ui/casino_menu.gd")
const CasinoSignScript := preload("res://systems/casino_sign.gd")
const PalaceInteriorScript := preload("res://world/palace_interior.gd")
const InteractionScript := preload("res://world/interaction.gd")
const RainboomMenuScene := preload("res://ui/rainboom_menu.tscn")
const RainboomMenuScript := preload("res://ui/rainboom_menu.gd")

const DRAWS := 200000
const STARTING := 500
const STAKE := 50


# --- the maths ---------------------------------------------------------------------------------

## THE EDGE, MEASURED. Cashing out at a fixed target x pays x with chance (1 - edge) / x, so
## every target returns 1 - edge. 200k seeded draws per target, within half a point of 1%.
## Targets 1.5x and 2x: the sampling error grows with the target (one standard error is 0.16
## points at 1.5x, 0.22 at 2x, 0.31 at 3x), so a half point bound is a real test only low down.
func test_the_empirical_edge_is_one_percent_at_every_target() -> void:
	for target: float in [1.5, 2.0]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 20261209
		var paid := 0
		for i in DRAWS:
			paid += RainboomScript.payout(100, target, RainboomScript.crash_point(rng))
		var edge: float = 1.0 - float(paid) / float(100 * DRAWS)
		assert_almost_eq(edge, 0.01, 0.005, "the edge cashing out at %.1fx is %.4f" % [target, edge])
	assert_eq(RainboomScript.house_edge(), 0.01)


func test_the_crash_distribution_matches_the_theory() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var under_two := 0
	var at_one := 0
	var over_ten := 0
	var out_of_range := 0
	for i in DRAWS:
		var c: float = RainboomScript.crash_point(rng)
		if c < 1.0 or c > RainboomScript.MAX_CRASH:
			out_of_range += 1
		if c < 2.0:
			under_two += 1
		if c <= 1.0:
			at_one += 1
		if c >= 10.0:
			over_ten += 1
	assert_eq(out_of_range, 0, "every crash is between 1x and the cap")
	assert_almost_eq(float(under_two) / DRAWS, 1.0 - 0.99 / 2.0, 0.005, "P(crash < 2x) = 0.505")
	assert_almost_eq(float(at_one) / DRAWS, 1.0 - 0.99 / 1.01, 0.003,
		"about 2 rounds in 100 boom at 1.00x (under 1.01x, shown to the cent)")
	assert_almost_eq(float(over_ten) / DRAWS, 0.099, 0.003, "P(crash >= 10x) = 0.099")


func test_the_formula_at_its_corners() -> void:
	assert_eq(RainboomScript.crash_from_uniform(0.0), 1.0, "u = 0 busts on the pad")
	assert_eq(RainboomScript.crash_from_uniform(0.5), 1.98, "u = 0.5 is the median, 1.98x")
	assert_eq(RainboomScript.crash_from_uniform(0.999999), RainboomScript.MAX_CRASH, "capped")


func test_the_payout() -> void:
	assert_eq(RainboomScript.payout(50, 2.0, 3.1), 100)
	assert_eq(RainboomScript.payout(50, 2.4, 2.4), 120, "in time at the very cent")
	assert_eq(RainboomScript.payout(50, 2.41, 2.4), 0, "a cent too late")
	assert_eq(RainboomScript.payout(50, 1.0, 5.0), 0, "nothing cashes out on the pad")
	assert_eq(RainboomScript.payout(0, 2.0, 5.0), 0)


## THE ROUNDING IS NOT A MONEY MACHINE: 10 at 1.05x is 10.5, and paying 11 would beat the house.
func test_no_target_and_no_stake_returns_more_than_it_costs() -> void:
	for stake: int in [10, 50, 200]:
		for cent: int in range(101, 1000):
			var x: float = float(cent) / 100.0
			var back: float = (1.0 - RainboomScript.HOUSE_EDGE) / x * float(RainboomScript.payout(stake, x, x)) / float(stake)
			if back > 1.0 + 1e-6:
				fail_test("%d at %.2fx returns %.4f" % [stake, x, back])
				return
	pass_test("every target returns 100 or less")


func test_the_climb_is_ten_to_twenty_seconds_for_ordinary_rounds() -> void:
	assert_almost_eq(RainboomScript.time_to(2.0), 6.3, 0.1)
	assert_almost_eq(RainboomScript.time_to(10.0), 20.9, 0.2)
	assert_almost_eq(RainboomScript.multiplier_at(RainboomScript.time_to(3.3)), 3.3, 1e-4)


# --- the ranch ---------------------------------------------------------------------------------

func _ranch() -> RanchScript:
	var ranch: RanchScript = autofree(RanchScript.new())
	ranch._game_state = autofree(GameStateScript.new())
	ranch._economy = preload("res://systems/economy.gd").new(STARTING)
	ranch.set_casino_seed(42)
	return ranch


func test_the_stake_comes_out_before_she_flies_and_a_cash_out_in_time_pays() -> void:
	var ranch := _ranch()
	var round_: Dictionary = {}
	for i in 50:
		round_ = ranch.play_rainboom(STAKE)
		if float(round_["crash"]) >= 1.5:
			break
		ranch.rainboom_crashed()
	assert_true(bool(round_["ok"]))
	var before: int = ranch._economy.bits
	assert_false(bool(ranch.play_rainboom(STAKE)["ok"]), "one round at a time")
	assert_eq(ranch._economy.bits, before, "and the refused second round took nothing")
	var paid: Dictionary = ranch.cash_out_rainboom(1.5)
	assert_true(bool(paid["ok"]))
	assert_eq(int(paid["won"]), 75)
	assert_eq(ranch._economy.bits, before + 75)
	assert_false(bool(ranch.cash_out_rainboom(1.5)["ok"]), "a round pays once")


func test_cashing_out_after_the_crash_is_refused_and_loses_the_stake() -> void:
	var ranch := _ranch()
	var round_: Dictionary = ranch.play_rainboom(STAKE)
	assert_eq(ranch._economy.bits, STARTING - STAKE, "stake first")
	var late: Dictionary = ranch.cash_out_rainboom(float(round_["crash"]) + 0.01)
	assert_false(bool(late["ok"]))
	assert_eq(int(late["won"]), 0)
	assert_eq(ranch._economy.bits, STARTING - STAKE)
	assert_eq(ranch._rainboom_stake, 0, "the round is over")


func test_a_boom_with_her_on_board_loses_and_an_unflown_round_refunds() -> void:
	var ranch := _ranch()
	ranch.play_rainboom(STAKE)
	assert_true(ranch.rainboom_crashed())
	assert_eq(ranch._economy.bits, STARTING - STAKE)
	assert_false(ranch.rainboom_crashed(), "nothing left to lose")
	ranch.play_rainboom(STAKE)
	assert_eq(ranch.refund_open_rainboom(), STAKE)
	assert_eq(ranch._economy.bits, STARTING - STAKE)


func test_a_stake_she_cannot_cover_is_refused() -> void:
	var ranch := _ranch()
	assert_false(bool(ranch.play_rainboom(STARTING + 1)["ok"]))
	assert_false(bool(ranch.play_rainboom(0)["ok"]))
	assert_eq(ranch._economy.bits, STARTING)


# --- the menu ----------------------------------------------------------------------------------

func _menu() -> RainboomMenuScript:
	var menu: RainboomMenuScript = RainboomMenuScene.instantiate()
	add_child_autofree(menu)
	menu.can_open = func() -> bool: return true
	menu.chips_provider = func() -> int: return STARTING
	assert_true(menu.open())
	return menu


func test_the_menu_climbs_to_the_crash_and_booms() -> void:
	var menu := _menu()
	watch_signals(menu)
	assert_true(menu.activate(&"go"), "Launch")
	assert_signal_emitted_with_parameters(menu, "launch_requested", [menu.chip_value()])
	menu.show_launch(2.5, 50)
	menu.advance(RainboomMenuScript.LIFTOFF_SECONDS + 0.01)
	assert_eq(menu.phase(), RainboomMenuScript.Phase.FLYING)
	menu.advance(RainboomScript.time_to(2.0))
	assert_almost_eq(menu.multiplier(), 2.0, 0.02)
	assert_true(menu.go_caption().begins_with("Cash out"))
	menu.advance(10.0)
	assert_eq(menu.phase(), RainboomMenuScript.Phase.BOOM)
	assert_eq(menu.multiplier(), 2.5, "the board stops at the crash")
	assert_signal_emitted(menu, "crash_seen")
	assert_eq(menu.history()[0], 2.5)


func test_the_menu_cashes_out_at_the_board_multiplier() -> void:
	var menu := _menu()
	menu.show_launch(5.0, 50)
	menu.advance(RainboomMenuScript.LIFTOFF_SECONDS + 0.01)
	menu.advance(RainboomScript.time_to(1.8))
	watch_signals(menu)
	assert_true(menu.activate(&"go"))
	assert_signal_emitted_with_parameters(menu, "cash_out_requested", [menu.board_multiplier()])
	menu.show_cash_out(menu.board_multiplier(), 90)
	assert_false(menu.can_cash_out(), "once")
	menu.advance(30.0)
	assert_signal_not_emitted(menu, "crash_seen", "she was off before the boom")


func test_nothing_the_menu_draws_carries_a_dash() -> void:
	var menu := _menu()
	for line: String in menu.drawn_lines():
		assert_false(line.contains("--") or line.contains(String.chr(0x2014)), line)


# --- its place in the Palace -------------------------------------------------------------------

func test_the_lobby_has_a_rainboom_tile_with_its_own_art() -> void:
	var row: int = CasinoMenuScript.Row.RAINBOOM
	assert_true(CasinoMenuScript.LOBBY_ROWS[row].begins_with("Rainboom: "))
	assert_eq(CasinoMenuScript.ROOM_ART[row], 6)
	assert_eq(CasinoMenuScript.LOBBY_ROWS.size(), CasinoMenuScript.ROOM_ART.size())
	assert_eq(CasinoMenuScript.Row.RULES, CasinoMenuScript.LOBBY_ROWS.size() - 1,
		"house rules stays the last tile")


func test_the_hall_has_a_rainboom_station_with_a_prompt() -> void:
	assert_has(PalaceInteriorScript.STATIONS, &"rainboom")
	var line: String = InteractionScript.prompt_for(InteractionScript.candidate(
		InteractionScript.Kind.PALACE_STATION, 1.0, "rainboom"), "E")
	assert_eq(line, "E: play Rainboom")


func test_the_house_rules_page_prints_its_edge() -> void:
	assert_has(CasinoSignScript.lines(), CasinoSignScript.edge_line("Rainboom", 0.01))


# --- N63: auto cash out --------------------------------------------------------------------------

func test_auto_cashes_out_at_exactly_the_number_set_whatever_the_frame() -> void:
	var menu := _menu()
	menu.set_auto(true, 2.37)
	menu.show_launch(2.40, 50)
	menu.advance(RainboomMenuScript.LIFTOFF_SECONDS + 0.01)
	watch_signals(menu)
	# One huge frame that passes the auto and the boom together: the auto was first.
	menu.advance(30.0)
	assert_signal_emitted_with_parameters(menu, "cash_out_requested", [2.37])


func test_auto_never_fires_past_the_boom() -> void:
	var menu := _menu()
	menu.set_auto(true, 3.0)
	menu.show_launch(2.99, 50)
	menu.advance(RainboomMenuScript.LIFTOFF_SECONDS + 0.01)
	watch_signals(menu)
	menu.advance(30.0)
	assert_signal_not_emitted(menu, "cash_out_requested")
	assert_signal_emitted(menu, "crash_seen")


func test_auto_pays_through_the_ranch() -> void:
	var ranch := _ranch()
	var menu := _menu()
	ranch.rainboom_menu = menu
	menu.cash_out_requested.connect(func(at: float) -> void: ranch.cash_out_rainboom(at))
	menu.set_auto(true, 1.5)
	var tries := 0
	while tries < 40:
		tries += 1
		var before: int = ranch._economy.bits
		var r: Dictionary = ranch.play_rainboom(10)
		menu.advance(RainboomMenuScript.LIFTOFF_SECONDS + 0.01)
		menu.advance(60.0)
		if float(r["crash"]) >= 1.5:
			assert_eq(menu.cashed_at(), 1.5)
			assert_eq(ranch._economy.bits, before - 10 + 15)
			return
		ranch.rainboom_crashed()
		menu.advance(5.0)
	fail_test("no round reached 1.5x")


func test_the_number_is_stepped_typed_and_bounded() -> void:
	var menu := _menu()
	assert_false(menu.auto_on())
	menu.activate(&"auto_more")
	assert_true(menu.auto_on(), "touching the number turns it on")
	assert_almost_eq(menu.auto_at(), 2.5, 0.001)
	menu.activate(&"auto_less")
	menu.activate(&"auto_less")
	assert_almost_eq(menu.auto_at(), 1.9, 0.001)
	for g in ["1", "2", ".", "5"]:
		assert_true(menu.type_auto(g))
	assert_almost_eq(menu.auto_at(), 12.5, 0.001)
	menu.set_auto(true, 9999.0)
	assert_eq(menu.auto_at(), RainboomMenuScript.AUTO_MAX)
	menu.show_launch(5.0, 50)
	menu.activate(&"auto")
	assert_true(menu.auto_on(), "fixed once she is flying")
