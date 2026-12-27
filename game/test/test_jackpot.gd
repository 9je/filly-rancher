extends GutTest
## THE PROGRESSIVE JACKPOT (plan 2026-12-08 C5): every paid spin feeds it, three Rainbows take
## it (all of it at the top stake, a share below), it never drops under its seed, it saves,
## and the hall's sign shows it.

const JackpotScript := preload("res://systems/jackpot.gd")
const RanchScript := preload("res://world/ranch.gd")
const GameStateScript := preload("res://systems/game_state.gd")
const EconomyScript := preload("res://systems/economy.gd")


class RiggedSlots:
	extends RefCounted
	static var next: Array[int] = [0, 1, 2]

	static func spin(_rng: RandomNumberGenerator) -> Array[int]:
		return next

	static func payout(_reels: Array[int], _stake: int) -> int:
		return 0

	static func bonus_spins(_reels: Array) -> int:
		return 0

	static func line_text(_reels: Array[int]) -> String:
		return ""


class FakeMenu:
	extends CanvasLayer
	var rules: GDScript
	var free_spins := 0
	var bonus_won := 0


func test_the_arithmetic() -> void:
	assert_eq(JackpotScript.feed(1000, 200), 1002, "1 of every 100 staked")
	var pot := 1000
	for i in 100:
		pot = JackpotScript.feed(pot, 10)
	assert_eq(pot, 1010, "and 1 of every 100 at the smallest stake too")
	assert_true(JackpotScript.hit([5, 5, 5]))
	assert_false(JackpotScript.hit([5, 5, 4]))
	assert_eq(JackpotScript.share(5000, 200), 5000, "the top stake takes it all")
	assert_eq(JackpotScript.share(5000, 50), 1250, "a quarter stake, a quarter")
	assert_eq(JackpotScript.after_win(5000, 5000), JackpotScript.SEED, "never below the seed")
	assert_eq(JackpotScript.sign_text(12345), "12,345")


func _ranch() -> RanchScript:
	var ranch: RanchScript = autofree(RanchScript.new())
	ranch._game_state = autofree(GameStateScript.new())
	ranch._economy = EconomyScript.new(10000)
	return ranch


func test_spins_feed_the_pot_and_three_rainbows_take_it() -> void:
	var ranch := _ranch()
	var menu := FakeMenu.new()
	menu.rules = RiggedSlots
	autofree(menu)
	ranch.slots_menu = menu
	RiggedSlots.next = [0, 1, 2]
	var before := ranch.jackpot_pot()
	var bits0: int = ranch._economy.bits
	ranch.play_slots(200)
	assert_eq(ranch.jackpot_pot(), before + 2, "a 200 spin feeds 2")
	assert_eq(int(ranch._game_state.story.get_var("jackpot", 0)), before + 2, "kept in the story, so it saves")
	ranch._game_state.story.set_var("jackpot", 9000)
	RiggedSlots.next = [5, 5, 5]
	var bits1: int = ranch._economy.bits
	ranch.play_slots(200)
	assert_eq(ranch._economy.bits - bits1, -200 + 9002, "the stake out, the whole pot in")
	assert_eq(ranch.jackpot_pot(), JackpotScript.SEED, "and the pot reseeds")
	assert_lt(bits0, bits1 + 9002)


## THE MACHINES AND THE POT TOGETHER (owner 2026-12-24, "all games are unfair"): about 99 back of
## every 100, never more than 100. A win comes once in 4096 lines and takes stake / TOP_STAKE of the
## pot; in the long run the pot hands back what it was fed, and the house's reseed is at most SEED a
## win at the top stake.
func test_the_machines_and_the_jackpot_return_ninety_nine() -> void:
	for path: String in ["res://systems/slots.gd", "res://systems/slots_rush.gd"]:
		var rules: GDScript = load(path)
		var bonus := 0
		for a: int in rules.reel_strip(0):
			for b: int in rules.reel_strip(1):
				for c: int in rules.reel_strip(2):
					bonus += rules.bonus_spins([a, b, c])
		var lines: float = 1.0 / (1.0 - float(bonus) / 4096.0)
		var fed: float = float(JackpotScript.FEED_PER_100) / 100.0
		var reseed: float = lines / 4096.0 * float(JackpotScript.SEED) / float(JackpotScript.TOP_STAKE)
		var least: float = float(rules.return_to_player()) + fed
		assert_between(least, 0.985, 0.995, path)
		assert_between(least + reseed, 0.985, 0.995, path + " with the reseed")


# --- the other two games it drops at (owner 2026-12-26, Q32) ----------------------------------------

const CloudDropScript := preload("res://systems/cloud_drop.gd")
const BlackjackRoundScript := preload("res://systems/blackjack_round.gd")


## The house pays for a drop at another table exactly what it paid before there was one: what comes on top is a share of
## what she fed in, and goes out of the pot to the bit. So a pot nopony has fed adds nothing, and no pot goes under SEED.
func test_a_drop_elsewhere_costs_the_house_nothing() -> void:
	for pot: int in [1000, 1003, 1500, 4321, 25000]:
		for stake: int in [10, 50, 200, 500, 1000, 5000]:
			var extra := JackpotScript.drop(pot, stake)
			assert_between(extra, 0, pot - JackpotScript.SEED, "%d on a pot of %d" % [stake, pot])
	assert_eq(JackpotScript.drop(JackpotScript.SEED, 1000), 0)
	assert_eq(JackpotScript.drop(4321, 200), 664, "a fifth of what it has grown by")
	assert_eq(JackpotScript.drop(4321, 1000), 3321, "all of it")


## Whatever she could have built it up to in a week of spins, no table with the pot in it pays more than it takes.
func test_no_pot_she_will_see_makes_a_table_pay_her_to_sit_there() -> void:
	var grown := 9000 - JackpotScript.SEED
	var edges := 2.0 / 4096.0 * float(grown) / float(JackpotScript.SIDE_TOP)
	assert_lt(CloudDropScript.expected_return() + edges, 1.0)
	var royal := 2.0 / (52.0 * 51.0) * float(grown) / float(JackpotScript.SIDE_TOP)
	assert_lt(1.0 - 0.0134 + royal, 1.0)


func test_either_edge_of_cloud_drop_takes_its_share() -> void:
	var ranch := _ranch()
	for bucket: int in [0, CloudDropScript.ROWS]:
		ranch._game_state.story.set_var("jackpot", 4321)
		ranch._cloud_drops[7] = {"stake": 200, "bucket": bucket}
		var bits: int = ranch._economy.bits
		assert_eq(int(ranch.settle_cloud_drop(7)["won"]), 5000 + 664)
		assert_eq(ranch._economy.bits - bits, 5664, "25 for 1, and a fifth of what was fed")
		assert_eq(ranch.jackpot_pot(), 4321 - 664)
	ranch._cloud_drops[8] = {"stake": 200, "bucket": 1}
	assert_eq(int(ranch.settle_cloud_drop(8)["won"]), 1600, "the next bucket in: its own pay and no more")
	assert_eq(ranch.jackpot_pot(), 4321 - 664)


func test_the_ace_and_queen_of_hearts_take_theirs() -> void:
	assert_true(JackpotScript.royal([11, 0]))
	assert_true(JackpotScript.royal([0, 11]))
	assert_false(JackpotScript.royal([0, 12]), "the King will not do")
	assert_false(JackpotScript.royal([13, 24]), "nor diamonds")
	assert_false(JackpotScript.royal([0, 11, 3]))
	var ranch := _ranch()
	var rng: RandomNumberGenerator = ranch.get("_casino_rng")
	var done := {}
	for s in 60000:
		rng.seed = s
		var hand: RefCounted = BlackjackRoundScript.deal(rng, 1000)
		var royal := JackpotScript.royal(hand.get("player"))
		if int(hand.get("ending")) != BlackjackRoundScript.Ending.PLAYER_BLACKJACK or done.has(royal):
			continue
		done[royal] = true
		ranch._game_state.story.set_var("jackpot", 4321)
		rng.seed = s
		assert_eq(int(ranch.play_blackjack(1000)["won"]), 2500 + (3321 if royal else 0))
		assert_eq(ranch.jackpot_pot(), JackpotScript.SEED if royal else 4321)
		if done.size() == 2:
			break
	assert_eq(done.size(), 2, "both hands were dealt")


# --- what she sees ------------------------------------------------------------------------------------

## The figure over the slots came down, and the room went up, while the reels were still turning.
func test_the_hall_waits_for_the_reels() -> void:
	var ranch := _ranch()
	var menu: CanvasLayer = preload("res://ui/slots_menu.tscn").instantiate()
	add_child_autofree(menu)
	menu.set("can_open", func() -> bool: return true)
	menu.set("chips_provider", func() -> int: return ranch._economy.bits)
	assert_true(menu.open())
	ranch.slots_menu = menu
	ranch._set_jackpot(9000)
	assert_eq(int(menu.get("pot")), 9000)
	var rng: RandomNumberGenerator = ranch.get("_casino_rng")
	var rules: GDScript = menu.get("rules")
	for s in 200000:
		rng.seed = s
		if rules.spin(rng) == [5, 5, 5]:
			rng.seed = s
			break
	var had: int = ranch._economy.bits
	ranch.play_slots(200)
	assert_eq(ranch._economy.bits - had, -200 + 30000 + 9002)
	assert_eq(int(menu.get("pot")), 9000, "the reels are turning: nopony knows")
	assert_eq(int(menu.shown_chips()), had - 200)
	var tween: Tween = menu.get("_tween")
	for i in 80:
		if not tween.is_valid():
			break
		tween.custom_step(0.05)
		if menu.show_holds():
			break
	assert_eq(int(menu.get("pot")), JackpotScript.SEED)
	assert_true(menu.show_holds(), "the board is up")
	assert_eq(int(menu.held_back()), 39002, "and not a bit of it has landed yet")
	assert_eq(int(menu.shown_chips()), had - 200)
	menu.confirm()
	assert_eq(int(menu.held_back()), 0, "a press sees it counted")
	assert_eq(int(menu.shown_chips()), ranch._economy.bits)
	assert_eq(ranch._economy.bits - had, -200 + 39002, "and does not bet")
	menu.close()
	assert_false((menu.get("_win_show") as Control).visible)
