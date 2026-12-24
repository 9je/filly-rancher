class_name Jackpot
extends RefCounted
## THE PROGRESSIVE JACKPOT (plan 2026-12-08 C5): one glowing number over the slot wall that
## every paid spin feeds. Three Rainbows on a line win it, on top of the line's own pay: the
## whole pot at the top stake, a share of it below (stake / TOP_STAKE), so a 10-bit spin cannot
## empty a pot the 200-bit spins built. The pot never drops below SEED: the house tops it up.
##
## ONE IN A HUNDRED (owner 2026-12-24, "all games are unfair"): it took 3, plus a whole bit off a
## 10 spin, and gave them back once in 4000 spins. The other 2 are in the common pays now. In the
## long run the pot hands back the 1.0 it was fed and up to 0.13 of the house's reseed.
##
## Arithmetic only; ranch.gd keeps the pot in the story (var "jackpot") so it saves.

## Where the pot starts, and where it goes back to after a win.
const SEED := 1000
## Bits of every 100 staked that go into the pot.
const FEED_PER_100 := 1
## The stake that wins the whole pot.
const TOP_STAKE := 200
## The symbol that wins it (Slots.SYMBOL_NAMES: 5 is the Rainbow).
const RAINBOW := 5


## Hundredths of a bit staked but not yet in the pot, so ten 10 spins feed exactly 1.
static var _owed := 0


static func feed(pot: int, stake: int) -> int:
	if stake <= 0:
		return maxi(pot, SEED)
	_owed += stake * FEED_PER_100
	var whole := _owed / 100
	_owed -= whole * 100
	return maxi(pot, SEED) + whole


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
