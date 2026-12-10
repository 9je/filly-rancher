class_name Jackpot
extends RefCounted
## THE PROGRESSIVE JACKPOT (plan 2026-12-08 C5): one glowing number over the slot wall that
## every paid spin feeds. Three Rainbows on a line win it, on top of the line's own pay: the
## whole pot at the top stake, a share of it below (stake / TOP_STAKE), so a 10-bit spin cannot
## empty a pot the 200-bit spins built. The pot never drops below SEED: the house tops it up.
##
## Pure arithmetic; ranch.gd keeps the pot in the story (var "jackpot") so it saves.

## Where the pot starts, and where it goes back to after a win.
const SEED := 1000
## Of every paid spin's stake, this much goes into the pot (bits, rounded down, at least 1).
const FEED := 0.03
## The stake that wins the whole pot.
const TOP_STAKE := 200
## The symbol that wins it (Slots.SYMBOL_NAMES: 5 is the Rainbow).
const RAINBOW := 5


static func feed(pot: int, stake: int) -> int:
	if stake <= 0:
		return maxi(pot, SEED)
	return maxi(pot, SEED) + maxi(1, int(floor(float(stake) * FEED)))


static func hit(reels: Array) -> bool:
	if reels.size() < 3:
		return false
	for r in reels:
		if int(r) != RAINBOW:
			return false
	return true


## What a winning spin at `stake` takes from `pot`.
static func share(pot: int, stake: int) -> int:
	var frac := clampf(float(stake) / float(TOP_STAKE), 0.0, 1.0)
	return int(floor(float(maxi(pot, SEED)) * frac))


## The pot after `won` was taken from it: never below SEED.
static func after_win(pot: int, won: int) -> int:
	return maxi(SEED, pot - won)


## "12,345" for the sign.
static func sign_text(pot: int) -> String:
	var digits := str(maxi(0, pot))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return digits + out
