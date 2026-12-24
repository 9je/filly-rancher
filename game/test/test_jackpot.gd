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
