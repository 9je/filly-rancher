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
## IT DROPS AT THREE GAMES (owner 2026-12-26, Q32: "we need to add more throughout"), once each in:
##
##   either slot machine   three Rainbows                       4096 spins      stake / 200 of the pot
##   Cloud Drop            either edge                          2048 drops      stake / 1000
##   Blackjack             dealt the Ace and Queen of Hearts    1326 hands      stake / 1000
##
## THE HOUSE PAYS NOT A BIT MORE FOR THE OTHER TWO. What those tables always paid for it (25 for 1, 3 to 2) is their
## share of a pot that stands at SEED. What comes on top is that share of what the pot has GROWN by, all of it bits she
## fed in herself at the slots, and it goes down by exactly that (drop()), so never under SEED and with no reseed.
## Back of every 100 staked, before and after, whatever is in the pot, the house's own bits only:
##
##                    before     after
##   Spectra Slots    98.01      98.01   on the lines, and 1.0 fed in and handed back
##   Rainbow Rush     98.09      98.09   the same
##   Cloud Drop       99.42      99.42
##   Blackjack        98.66      98.66
##
## In the long run every bit fed in comes back out, as it did; some of it at another table now. (Counting those bits as
## well, a pot of 4,321 makes Cloud Drop 99.58 and Blackjack 98.91. A fifth of the pot at Cloud Drop's top stake and
## not all of it, which would have been 101 at 9,000: it takes 12,900 in it to play there for nothing, and at the slots
## it has always taken 15,600. And a pot kept lower by the others is topped up a little oftener after a small spin
## wins a share of it: never past the 0.13 above.)
##
## Arithmetic only; ranch.gd keeps the pot in the story (var "jackpot") so it saves.

## Where the pot starts, and where it goes back to after a win.
const SEED := 1000
## Bits of every 100 staked that go into the pot.
const FEED_PER_100 := 1
## The stake that wins the whole pot.
const TOP_STAKE := 200
## The same at the other two games (blackjack_menu.gd's TABLE_MAX).
const SIDE_TOP := 1000
## Its two cards there (Blackjack's card numbers): the Ace of Hearts, the Queen of Hearts.
const ROYAL: Array[int] = [0, 11]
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


## Dealt the two cards that take it.
static func royal(cards: Array) -> bool:
	return cards.size() == 2 and ROYAL[0] in cards and ROYAL[1] in cards


## What a drop at another game adds to the table's own pay, and takes from the pot: `stake` / SIDE_TOP of what
## it has grown by. 0 for a pot nopony has fed.
static func drop(pot: int, stake: int) -> int:
	return int(floor(float(maxi(0, pot - SEED)) * clampf(float(stake) / float(SIDE_TOP), 0.0, 1.0)))


## "12,345" for the sign.
static func sign_text(pot: int) -> String:
	var digits := str(maxi(0, pot))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return digits + out
