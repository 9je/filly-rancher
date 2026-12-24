extends GutTest
## GEM DIG (playtest 2026-12-21 N60): the odds, the money, the felt.

const DigScript := preload("res://systems/gem_dig.gd")
const MenuScene := preload("res://ui/gem_dig_menu.tscn")
const MenuScript := preload("res://ui/gem_dig_menu.gd")
const RanchScript := preload("res://world/ranch.gd")
const GameStateScript := preload("res://systems/game_state.gd")
const CasinoMenuScript := preload("res://ui/casino_menu.gd")
const CasinoSignScript := preload("res://systems/casino_sign.gd")
const PalaceInteriorScript := preload("res://world/palace_interior.gd")
const InteractionScript := preload("res://world/interaction.gd")

const STARTING := 100000

var ranch: RanchScript


func before_each() -> void:
	ranch = autofree(RanchScript.new())
	ranch._game_state = autofree(GameStateScript.new())
	ranch._economy = preload("res://systems/economy.gd").new(STARTING)
	ranch.set_casino_seed(42)


func _bits() -> int:
	return ranch._current_chips()


# --- the odds

func test_every_way_of_playing_gives_the_house_the_same_one_in_a_hundred() -> void:
	for bugs in range(DigScript.MIN_BUGS, DigScript.MAX_BUGS + 1):
		for dug in range(1, DigScript.gems(bugs) + 1):
			var back := DigScript.chance(bugs, dug) * DigScript.multiplier(bugs, dug)
			assert_between(back, 0.98, DigScript.RETURN + 1e-9, "%d parasprites, %d gems" % [bugs, dug])


func test_whole_bits_never_pay_more_than_the_fair_price() -> void:
	for bugs in range(DigScript.MIN_BUGS, DigScript.MAX_BUGS + 1):
		for dug in range(1, DigScript.most(bugs) + 1):
			for stake: int in [10, 50, 200]:
				var back := DigScript.chance(bugs, dug) * float(DigScript.payout(stake, bugs, dug)) / float(stake)
				assert_lte(back, 1.0 + 1e-6, "%d bugs, %d gems, %d" % [bugs, dug, stake])


func test_the_multiplier_always_climbs() -> void:
	for bugs in [1, 3, 5, 10, 20]:
		for dug in range(1, DigScript.gems(bugs) + 1):
			assert_gt(DigScript.multiplier(bugs, dug), DigScript.multiplier(bugs, dug - 1) if dug > 1 else 1.0)


func test_the_beds_are_dealt_fairly() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60
	var seen: Array[int] = []
	seen.resize(DigScript.TILES)
	seen.fill(0)
	var rounds := 20000
	for i in rounds:
		var bugs := DigScript.deal(rng, 5)
		assert_eq(bugs.size(), 5) if i == 0 else null
		for b in bugs:
			seen[b] += 1
	for b in DigScript.TILES:
		assert_almost_eq(float(seen[b]) / float(rounds), 0.2, 0.015, "bed %d" % b)


func test_a_long_sit_returns_what_the_sign_says() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	var staked := 0
	var back := 0
	for i in 60000:
		var bugs := DigScript.deal(rng, 3)
		staked += 100
		# Three gems then out: beds 0, 1, 2 are as good as any.
		if not (0 in bugs or 1 in bugs or 2 in bugs):
			back += DigScript.payout(100, 3, 3)
	assert_almost_eq(float(back) / float(staked), DigScript.RETURN, 0.015)


# --- the money

func _gem_bed() -> int:
	for b in DigScript.TILES:
		if not (b in ranch._dig_bugs) and not (b in ranch._dig_open):
			return b
	return -1


func test_a_round_takes_the_stake_climbs_and_pays_once() -> void:
	assert_true(bool(ranch.play_gem_dig(100, 3)["ok"]))
	assert_eq(_bits(), STARTING - 100)
	assert_false(bool(ranch.play_gem_dig(100, 3)["ok"]), "one round at a time")
	assert_false(bool(ranch.cash_out_gem_dig()["ok"]), "nothing dug yet, nothing to take")
	for i in 3:
		var r: Dictionary = ranch.dig_gem(_gem_bed())
		assert_true(bool(r["gem"]))
	assert_false(bool(ranch.dig_gem(ranch._dig_open[0])["ok"]), "a bed is dug once")
	var paid: Dictionary = ranch.cash_out_gem_dig()
	assert_eq(int(paid["won"]), DigScript.payout(100, 3, 3))
	assert_eq(_bits(), STARTING - 100 + int(paid["won"]))
	assert_false(bool(ranch.cash_out_gem_dig()["ok"]))


func test_a_parasprite_ends_it() -> void:
	ranch.play_gem_dig(100, 5)
	var r: Dictionary = ranch.dig_gem(ranch._dig_bugs[0])
	assert_true(bool(r["ok"]))
	assert_false(bool(r["gem"]))
	assert_eq(_bits(), STARTING - 100)
	assert_false(bool(ranch.dig_gem(0)["ok"]), "the round is over")


func test_the_top_of_the_ladder_pays_by_itself_and_stays_sane() -> void:
	for bugs in range(DigScript.MIN_BUGS, DigScript.MAX_BUGS + 1):
		assert_lte(DigScript.multiplier(bugs, DigScript.most(bugs)), DigScript.TOP)
	assert_eq(DigScript.most(1), 24, "one parasprite: the whole garden")
	ranch.play_gem_dig(10, 20)
	for i in DigScript.most(20):
		ranch.dig_gem(_gem_bed())
	assert_eq(_bits(), STARTING - 10 + DigScript.payout(10, 20, DigScript.most(20)))
	assert_eq(ranch._dig_stake, 0)


func test_walking_away_takes_what_is_dug_or_hands_the_stake_back() -> void:
	ranch.play_gem_dig(100, 3)
	assert_eq(ranch.settle_open_gem_dig(), 100, "nothing dug: the stake")
	assert_eq(_bits(), STARTING)
	ranch.play_gem_dig(100, 3)
	ranch.dig_gem(_gem_bed())
	assert_eq(ranch.settle_open_gem_dig(), DigScript.payout(100, 3, 1))
	assert_eq(ranch.settle_open_gem_dig(), 0)


func test_a_stake_she_has_not_got_and_a_silly_garden_are_refused() -> void:
	assert_false(bool(ranch.play_gem_dig(STARTING + 1, 3)["ok"]))
	assert_false(bool(ranch.play_gem_dig(100, 0)["ok"]))
	assert_false(bool(ranch.play_gem_dig(100, 25)["ok"]))
	assert_eq(_bits(), STARTING)


# --- the felt

func _menu() -> CanvasLayer:
	var menu: CanvasLayer = MenuScene.instantiate()
	add_child_autofree(menu)
	menu.set("can_open", func() -> bool: return true)
	menu.set("chips_provider", func() -> int: return _bits())
	ranch.gem_dig_menu = menu
	menu.dig_requested.connect(func(stake: int, bugs: int) -> void: ranch.play_gem_dig(stake, bugs))
	menu.bed_picked.connect(func(bed: int) -> void: ranch.dig_gem(bed))
	menu.cash_out_requested.connect(func() -> void: ranch.cash_out_gem_dig())
	menu.walked_away.connect(func() -> void: ranch.settle_open_gem_dig())
	menu.open()
	return menu


func test_a_round_played_through_the_felt() -> void:
	var menu := _menu()
	assert_false(menu.button_enabled(&"bed:0"), "no digging before the stake is down")
	assert_true(menu.activate(&"go"))
	assert_true(menu.live())
	assert_false(menu.button_enabled(&"go"), "nothing dug, nothing to take")
	assert_false(menu.button_enabled(&"bugs:up"), "the garden is set")
	var bed := _gem_bed()
	assert_true(menu.activate(StringName("bed:%d" % bed)))
	assert_eq(menu.dug(), 1)
	assert_false(menu.button_enabled(StringName("bed:%d" % bed)))
	assert_true(menu.button_enabled(&"go"))
	assert_true(menu.activate(&"go"), "the same button takes it")
	assert_false(menu.live())
	assert_eq(_bits(), STARTING - menu.chip_value() + DigScript.payout(menu.chip_value(), 3, 1))


func test_losing_shows_every_parasprite() -> void:
	var menu := _menu()
	menu.activate(&"go")
	var bugs: Array = ranch._dig_bugs.duplicate()
	menu.activate(StringName("bed:%d" % bugs[0]))
	assert_false(menu.live())
	assert_eq(menu.shown_bugs(), bugs)


func test_the_number_of_parasprites_is_hers_to_set() -> void:
	var menu := _menu()
	assert_eq(menu.bugs(), DigScript.START_BUGS)
	menu.activate(&"bugs:up")
	assert_eq(menu.bugs(), 4)
	for i in 40:
		menu.activate(&"bugs:up")
	assert_eq(menu.bugs(), DigScript.MAX_BUGS)
	for i in 40:
		menu.activate(&"bugs:down")
	assert_eq(menu.bugs(), DigScript.MIN_BUGS)


func test_closing_mid_round_settles_it() -> void:
	var menu := _menu()
	menu.activate(&"go")
	menu.close()
	assert_eq(ranch._dig_stake, 0)
	assert_eq(_bits(), STARTING)


# --- the ways in

func test_the_lobby_the_sign_and_the_hall_know_it() -> void:
	assert_true(CasinoMenuScript.LOBBY_ROWS[CasinoMenuScript.Row.GEM_DIG].begins_with("Gem Dig: "))
	assert_eq(CasinoMenuScript.ROOM_ART.size(), CasinoMenuScript.LOBBY_ROWS.size())
	assert_has(CasinoSignScript.lines(), CasinoSignScript.edge_line("Gem Dig", DigScript.house_edge()))
	assert_has(PalaceInteriorScript.STATIONS, &"gem_dig")
	assert_eq(InteractionScript.prompt_for(InteractionScript.candidate(
		InteractionScript.Kind.PALACE_STATION, 1.0, "gem_dig"), "E"), "E: play Gem Dig")


func test_the_arrows_walk_the_garden_as_it_lies() -> void:
	var menu := _menu()
	menu.activate(&"go")
	menu.focus_on(&"bed:12")
	menu.switch_tab(1)
	assert_eq(menu.focused_id(), &"bed:13")
	menu.move_selection(1)
	assert_eq(menu.focused_id(), &"bed:18")
	menu.move_selection(-1)
	menu.switch_tab(-1)
	assert_eq(menu.focused_id(), &"bed:12")
