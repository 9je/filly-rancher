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
	assert_eq(JackpotScript.feed(1000, 200), 1006, "3 of every 100 staked")
	assert_eq(JackpotScript.feed(1000, 10), 1001, "at least 1")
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
	assert_eq(ranch.jackpot_pot(), before + 6, "a 200 spin feeds 6")
	assert_eq(int(ranch._game_state.story.get_var("jackpot", 0)), before + 6, "kept in the story, so it saves")
	ranch._game_state.story.set_var("jackpot", 9000)
	RiggedSlots.next = [5, 5, 5]
	var bits1: int = ranch._economy.bits
	ranch.play_slots(200)
	assert_eq(ranch._economy.bits - bits1, -200 + 9006, "the stake out, the whole pot in")
	assert_eq(ranch.jackpot_pot(), JackpotScript.SEED, "and the pot reseeds")
	assert_lt(bits0, bits1 + 9006)
