extends GutTest
## CLOUD DROP (plan 2026-12-08 C4): the table's maths and its measured edge, the ranch's
## stake-first order and its settle, a close mid fall, the menu's fall along the drawn path,
## and its place in the lobby, the hall and on the House rules page.

const CloudDropScript := preload("res://systems/cloud_drop.gd")
const RanchScript := preload("res://world/ranch.gd")
const GameStateScript := preload("res://systems/game_state.gd")
const CasinoMenuScript := preload("res://ui/casino_menu.gd")
const CasinoSignScript := preload("res://systems/casino_sign.gd")
const PalaceInteriorScript := preload("res://world/palace_interior.gd")
const InteractionScript := preload("res://world/interaction.gd")
const MenuScene := preload("res://ui/cloud_drop_menu.tscn")
const MenuScript := preload("res://ui/cloud_drop_menu.gd")

const DROPS := 400000
const STARTING := 5000
const STAKE := 50


# --- the maths ---------------------------------------------------------------------------------

func test_the_table_is_symmetric_and_its_chances_sum_to_one() -> void:
	var n: int = CloudDropScript.bucket_count()
	assert_eq(n, CloudDropScript.MULTIPLIERS.size())
	var total := 0.0
	for k: int in n:
		total += CloudDropScript.chance(k)
		assert_eq(CloudDropScript.MULTIPLIERS[k], CloudDropScript.MULTIPLIERS[n - 1 - k], "bucket %d" % k)
	assert_almost_eq(total, 1.0, 1e-9)
	assert_eq(CloudDropScript.chance(0), 1.0 / 4096.0, "an edge is one drop in 4096")
	assert_eq(CloudDropScript.MULTIPLIERS[0], 25.0, "25x at the edges")
	assert_eq(CloudDropScript.MULTIPLIERS[6], 0.2, "0.2x in the middle")


## THE PAYOUT TABLE, SUMMED: 3973.2 bits back on every 4096 staked, so the house keeps 2.998.
func test_the_payout_table_sums_to_a_three_point_edge() -> void:
	var back := 0.0
	for k: int in CloudDropScript.bucket_count():
		back += float(CloudDropScript._choose(CloudDropScript.ROWS, k)) * CloudDropScript.MULTIPLIERS[k]
	assert_almost_eq(back, 3973.2, 1e-6)
	assert_almost_eq(CloudDropScript.house_edge(), 1.0 - 3973.2 / 4096.0, 1e-9)
	assert_almost_eq(CloudDropScript.house_edge(), 0.03, 0.0005)


## THE EDGE, MEASURED: 400k seeded drops of 100 bits. One standard error of the return is
## about 0.18 points (the 25x edges carry most of the spread), so a 0.6 point band is ~3 sigma.
func test_the_empirical_edge_over_many_seeded_drops() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261209
	var paid := 0
	var counts: Array[int] = []
	counts.resize(CloudDropScript.bucket_count())
	for i in DROPS:
		var d: Dictionary = CloudDropScript.drop(rng)
		counts[int(d["bucket"])] += 1
		paid += CloudDropScript.payout(100, int(d["bucket"]))
	var edge: float = 1.0 - float(paid) / float(100 * DROPS)
	assert_almost_eq(edge, CloudDropScript.house_edge(), 0.006, "measured edge %.4f" % edge)
	assert_almost_eq(float(counts[6]) / DROPS, 924.0 / 4096.0, 0.003, "the middle is 22.6%")


func test_the_payout() -> void:
	assert_eq(CloudDropScript.payout(10, 6), 2, "0.2x on 10")
	assert_eq(CloudDropScript.payout(50, 0), 1250, "25x on 50")
	assert_eq(CloudDropScript.payout(200, 12), 5000)
	assert_eq(CloudDropScript.payout(50, 4), 60, "1.2x")
	assert_eq(CloudDropScript.payout(0, 0), 0)
	assert_eq(CloudDropScript.payout(50, 13), 0, "no such bucket")


func test_a_path_is_one_step_per_row() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var d: Dictionary = CloudDropScript.drop(rng)
	assert_eq((d["path"] as Array).size(), CloudDropScript.ROWS)
	for i in 200:
		var e: Dictionary = CloudDropScript.drop(rng)
		assert_eq(int(e["bucket"]), CloudDropScript.bucket_of(e["path"]))
	assert_eq(CloudDropScript.bucket_of([1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 1]), 4)


# --- the ranch ---------------------------------------------------------------------------------

func _ranch() -> RanchScript:
	var ranch: RanchScript = autofree(RanchScript.new())
	ranch._game_state = autofree(GameStateScript.new())
	ranch._economy = preload("res://systems/economy.gd").new(STARTING)
	ranch.set_casino_seed(42)
	return ranch


func test_the_stake_comes_out_before_the_drop_and_the_landing_pays_the_drawn_bucket() -> void:
	var ranch := _ranch()
	var d: Dictionary = ranch.play_cloud_drop(STAKE)
	assert_true(bool(d["ok"]))
	assert_eq(ranch._economy.bits, STARTING - STAKE, "stake first")
	var paid: Dictionary = ranch.settle_cloud_drop(int(d["id"]))
	assert_true(bool(paid["ok"]))
	assert_eq(int(paid["bucket"]), int(d["bucket"]))
	assert_eq(int(paid["won"]), CloudDropScript.payout(STAKE, int(d["bucket"])))
	assert_eq(ranch._economy.bits, STARTING - STAKE + int(paid["won"]))
	assert_false(bool(ranch.settle_cloud_drop(int(d["id"]))["ok"]), "a coin pays once")


func test_several_coins_at_once_up_to_the_limit() -> void:
	var ranch := _ranch()
	for i in CloudDropScript.MAX_IN_FLIGHT:
		assert_true(bool(ranch.play_cloud_drop(10)["ok"]))
	var before: int = ranch._economy.bits
	assert_false(bool(ranch.play_cloud_drop(10)["ok"]), "the board is full")
	assert_eq(ranch._economy.bits, before, "and the refused drop took nothing")
	assert_eq(ranch.settle_open_cloud_drops(), CloudDropScript.MAX_IN_FLIGHT)
	assert_true(bool(ranch.play_cloud_drop(10)["ok"]), "room again")


func test_a_stake_she_cannot_cover_is_refused() -> void:
	var ranch := _ranch()
	assert_false(bool(ranch.play_cloud_drop(STARTING + 1)["ok"]))
	assert_false(bool(ranch.play_cloud_drop(0)["ok"]))
	assert_eq(ranch._economy.bits, STARTING)


## CLOSING MID FALL settles every coin where it was drawn to land: never a silent loss of the
## stake, and never a refund of a fall she could already see going wrong.
func test_closing_mid_fall_lands_every_coin_as_drawn() -> void:
	var ranch := _ranch()
	var a: Dictionary = ranch.play_cloud_drop(STAKE)
	var b: Dictionary = ranch.play_cloud_drop(10)
	var owed: int = CloudDropScript.payout(STAKE, int(a["bucket"])) \
		+ CloudDropScript.payout(10, int(b["bucket"]))
	assert_eq(ranch.settle_open_cloud_drops(), 2)
	assert_eq(ranch._economy.bits, STARTING - STAKE - 10 + owed)
	assert_eq(ranch.settle_open_cloud_drops(), 0, "nothing left on the board")


# --- the menu ----------------------------------------------------------------------------------

func _menu() -> MenuScript:
	var menu: MenuScript = MenuScene.instantiate()
	add_child_autofree(menu)
	menu.can_open = func() -> bool: return true
	menu.chips_provider = func() -> int: return STARTING
	assert_true(menu.open())
	return menu


func test_the_menu_asks_and_the_coin_follows_the_path_it_was_given() -> void:
	var menu := _menu()
	watch_signals(menu)
	assert_true(menu.activate(&"go"), "Drop")
	assert_signal_emitted_with_parameters(menu, "drop_requested", [menu.chip_value()])
	var path: Array = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
	menu.show_drop(7, path, 12, 50)
	assert_true(menu.animating())
	# Halfway down it is right of the middle and below the chute.
	var mid: Vector2 = MenuScript.ball_point(path, MenuScript.total_seconds() * 0.5)
	assert_gt(mid.x, MenuScript.MID_X)
	menu.advance(MenuScript.total_seconds() + 0.01)
	assert_signal_emitted_with_parameters(menu, "ball_landed", [7])
	assert_eq(menu.history()[0], 12)
	var end: Vector2 = MenuScript.ball_point(path, MenuScript.total_seconds())
	assert_true(MenuScript.bucket_rect(12).grow(2.0).has_point(end), "it lands in bucket 12")
	menu.show_paid(7, 1250)
	assert_eq(menu.last_won(), 1250)


func test_closing_the_menu_lands_every_coin_in_flight() -> void:
	var menu := _menu()
	watch_signals(menu)
	menu.show_drop(1, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], 0, 10)
	menu.show_drop(2, [1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0], 6, 10)
	menu.advance(0.5)
	menu.close()
	assert_signal_emit_count(menu, "ball_landed", 2)
	assert_false(menu.animating())


func test_the_menu_refuses_a_sixth_coin() -> void:
	var menu := _menu()
	for i in MenuScript.MAX_IN_FLIGHT:
		menu.show_drop(i, [0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1], 6, 10)
	assert_false(menu.can_drop())
	assert_false(menu.activate(&"go"))


func test_nothing_the_menu_draws_carries_a_dash() -> void:
	var menu := _menu()
	for line: String in menu.drawn_lines():
		assert_false(line.contains("--") or line.contains(String.chr(0x2014)), line)


# --- its place in the Palace -------------------------------------------------------------------

func test_the_lobby_has_a_cloud_drop_tile_with_its_own_art() -> void:
	var row: int = CasinoMenuScript.Row.CLOUD_DROP
	assert_true(CasinoMenuScript.LOBBY_ROWS[row].begins_with("Cloud Drop: "))
	assert_eq(CasinoMenuScript.ROOM_ART[row], 7)
	assert_eq(CasinoMenuScript.LOBBY_ROWS.size(), 7)
	assert_eq(CasinoMenuScript.LOBBY_ROWS.size(), CasinoMenuScript.ROOM_ART.size())
	assert_eq(CasinoMenuScript.Row.RULES, CasinoMenuScript.LOBBY_ROWS.size() - 1,
		"house rules stays the last tile")


func test_the_hall_has_a_cloud_drop_station_with_a_prompt() -> void:
	assert_has(PalaceInteriorScript.STATIONS, &"cloud_drop")
	var line: String = InteractionScript.prompt_for(InteractionScript.candidate(
		InteractionScript.Kind.PALACE_STATION, 1.0, "cloud_drop"), "E")
	assert_eq(line, "E: play Cloud Drop")


func test_the_house_rules_page_prints_its_edge() -> void:
	var line: String = CasinoSignScript.edge_line("Cloud Drop", CloudDropScript.house_edge())
	assert_has(CasinoSignScript.lines(), line)
	assert_eq(line, "Cloud Drop: the house keeps 3.0 bits of every 100 wagered.")
	assert_lte(line.length(), 62)
