class_name SlotsRush
extends RefCounted
## RAINBOW RUSH (owner 2026-11-11: "i wanted 2 slot machines"). The high-stakes machine on the
## Palace's island: the same symbols and API as Slots (game/systems/slots.gd), a bigger Rainbow
## jackpot, and six free spins on two Stars. test_slots_rush pins the return: 98% on the
## lines, 99% with the jackpot (systems/jackpot.gd).
##
## TWO OF A KIND PAYS HERE TOO (owner 2026-12-24: "Rainbow Rush game we never win on"): it was three of a
## kind or nothing, a win in 12 spins. Nearly 1 in 3 now; the 1000 and 300 for 1 lines, once in 4096 each,
## came down to 250 and 100 to pay for it.
## THE FAST ONE. Three reels, a strip of sixteen symbols on each, and a paytable, with the whole
## of it enumerable: sixteen cubed is 4096 equally likely position triples, so the return to
## player is a fraction this file can WORK OUT rather than a number somebody measured once
## and typed onto a sign.
##
## THAT IS THE POINT OF THE FILE. The Spectra Palace publishes its house edge in the lobby
## (game/systems/casino_sign.gd) and the spec's promise is that the number on the sign is
## real. Here it is real by construction: return_to_player() walks the strip three deep and
## adds up what the paytable pays, so changing a symbol count or a pay changes the sign in
## the same edit, and there is no way to make the sign lie without the tests noticing.
##
## THE ARITHMETIC, IN UNITS OF THE STAKE, over all 4096 position triples:
##
##   three of a kind   216 apple at 3, 27 horseshoe at 5, 27 cloud at 8, 8 gem at 17,
##                     1 star at 100, 1 rainbow at 250                          = 1485
##   exactly two       351 horseshoe at 2, 351 cloud at 2, 168 gem at 3,
##                     45 rainbow at 8                                          = 2268
##                                                                        total = 3753
##
## 3753 / 4096 a line, and with the free spins two Stars buy, 3753 / 3826: 98.1 per cent back.
##
## STATIC ONLY, no state, no scene, no clock. spin() takes the caller's RandomNumberGenerator
## rather than owning one, the same discipline game/systems/needs.gd's tick() takes its delta
## by, so a gate can seed a hundred thousand spins and get the same hundred thousand back.
## Preload by path, never by the class_name.

enum Symbol { APPLE, HORSESHOE, CLOUD, GEM, STAR, RAINBOW }

## How many reels spin. Three, and named, because payout() indexes the array it is handed.
const REELS := 3

## Positions on one reel.
const REEL_SIZE := 16

## Positions given to each symbol ON EVERY REEL, indexed by Symbol. Sums to REEL_SIZE, which
## test_slots.gd asserts rather than trusts.
const STRIP_COUNTS: Array[int] = [6, 3, 3, 2, 1, 1]

## THE REAL STRIPS, one per reel, top to bottom, as Symbol values. Each holds STRIP_COUNTS exactly, and no
## symbol sits next to itself, wrapping round (playtest 2026-11-05: three apples stacked read as rigged).
## test_slots_rush.gd checks both.
const REEL_STRIPS: Array = [
	[0, 1, 0, 2, 0, 3, 1, 0, 2, 4, 0, 1, 5, 0, 2, 3],
	[0, 2, 0, 1, 3, 0, 5, 1, 0, 2, 0, 4, 1, 0, 3, 2],
	[0, 3, 2, 0, 1, 0, 4, 2, 0, 1, 0, 5, 3, 0, 1, 2],
]

## What three of a kind pays, as a multiple of the stake, indexed by Symbol.
const TRIPLE_PAYS: Array[int] = [3, 5, 8, 17, 100, 250]

## Exactly two rainbows on a line that is not a triple.
const TWO_RAINBOW_PAY := 8

## What exactly two of a symbol pays, anywhere on the line, indexed by Symbol; 0 for none. Two
## Stars pay in free spins instead.
const PAIR_PAYS: Array[int] = [0, 2, 2, 3, 0, TWO_RAINBOW_PAY]

## One rainbow on its own pays nothing.
const ONE_RAINBOW_PAY := 0

## Player facing, so no dashes.
const SYMBOL_NAMES: Array[String] = ["Apple", "Horseshoe", "Cloud", "Gem", "Star", "Rainbow"]


## Reel `reel`'s symbols, in strip order, top to bottom. An index off the machine answers the
## first reel rather than erroring.
static func reel_strip(reel: int) -> Array[int]:
	var out: Array[int] = []
	for symbol in REEL_STRIPS[clampi(reel, 0, REELS - 1)]:
		out.append(int(symbol))
	return out


## Every symbol one reel holds, counted rather than ordered: the multiset every reel shares.
## What the enumeration walks, since the order on a strip changes nothing about the odds.
static func strip() -> Array[int]:
	var out: Array[int] = []
	for symbol in STRIP_COUNTS.size():
		for i in STRIP_COUNTS[symbol]:
			out.append(symbol)
	return out


## Three symbols, one per reel, each drawn uniformly over ITS OWN strip's positions. Uniform
## over POSITIONS and not over symbols, and every strip holds STRIP_COUNTS, which is what makes
## the enumeration in return_to_player() correct.
static func spin(rng: RandomNumberGenerator) -> Array[int]:
	var out: Array[int] = []
	for i in REELS:
		out.append(int(REEL_STRIPS[i][rng.randi_range(0, REEL_SIZE - 1)]))
	return out


## Chips handed back to the player for this line, THE STAKE INCLUDED. A loss returns 0. That
## contract is shared by every game in the casino, so the settle at ranch.gd is always the
## same two lines: take the stake, then put this back if it is above zero.
static func payout(reels: Array[int], stake: int) -> int:
	if stake <= 0 or reels.size() != REELS:
		return 0
	if reels[0] == reels[1] and reels[1] == reels[2]:
		return TRIPLE_PAYS[reels[0]] * stake
	return PAIR_PAYS[pair_of(reels)] * stake if pair_of(reels) >= 0 else 0


## The symbol exactly two reels share, or -1.
static func pair_of(reels: Array[int]) -> int:
	if reels[0] == reels[1] and reels[1] == reels[2]:
		return -1
	if reels[0] == reels[1] or reels[0] == reels[2]:
		return reels[0]
	return reels[1] if reels[1] == reels[2] else -1


## The exact long run return per unit staked, by walking every one of the REEL_SIZE cubed
## equally likely position triples of the three real strips. 4096 iterations, so this is cheap enough to call from a
## sign that is being drawn.
##
## THE STAR BONUS IS IN IT (P9, playtest 2026-11-10 item 50: "slots are a pure money sink
## while blackjack feels fair"). Two Stars on a line win FREE_SPINS spins at that stake, and
## a free spin can win more, so a spin is worth base + p * FREE_SPINS * itself:
## rtp = base / (1 - p * FREE_SPINS). With p = 45 / 4096 that lifts 91.6 to 98.1 per cent.
static func return_to_player() -> float:
	var total := 0
	var bonus := 0
	for a in reel_strip(0):
		for b in reel_strip(1):
			for c in reel_strip(2):
				total += payout([a, b, c], 1)
				bonus += bonus_spins([a, b, c])
	var n := float(REEL_SIZE * REEL_SIZE * REEL_SIZE)
	return (float(total) / n) / (1.0 - float(bonus) / n)


## Free spins this line wins: FREE_SPINS for exactly two Stars (three is the Star triple and
## pays as one), else none.
static func bonus_spins(reels: Array) -> int:
	if reels.size() != REELS:
		return 0
	var stars := 0
	for symbol in reels:
		if int(symbol) == Symbol.STAR:
			stars += 1
	return FREE_SPINS if stars == 2 else 0


## Free spins two Stars win (item 50).
const FREE_SPINS := 6


## What the house keeps, per unit staked. This is the number on the lobby sign.
static func house_edge() -> float:
	return 1.0 - return_to_player()


## One line per winning combination, for the machine's own paytable panel.
##
## "RETURNS n FOR 1", NOT "PAYS n TO 1", AND THE DIFFERENCE IS THE PLAYER'S MONEY.
## TRIPLE_PAYS and TWO_RAINBOW_PAY are TOTAL RETURN multipliers: payout() hands back the
## whole of `pay * stake`, the stake included. "n to 1" is the other convention, the one a
## racecourse uses, where the winner takes n PLUS her stake back; printing these constants
## that way overstated every line on the wall by one stake (an "Apple Apple Apple pays 4 to
## 1" that actually returns 4x, a net 3 to 1). "for 1" is the total return wording, and it
## is already this project's own precedent: RaceCard.odds_text() prints its decimal odds,
## which are total return by the same contract, as "%.2f for 1".
##
## game/test/test_published_payouts.gd parses the number back out of every line here, the
## Wheel's rules and Blackjack's placard and applies it to a stake, so no wording on any
## wall in the Palace can drift from what the dealer actually pays again.
static func paytable_lines() -> Array[String]:
	var lines: Array[String] = []
	for symbol in SYMBOL_NAMES.size():
		lines.append("%s %s %s returns %d for 1"
			% [SYMBOL_NAMES[symbol], SYMBOL_NAMES[symbol], SYMBOL_NAMES[symbol],
				TRIPLE_PAYS[symbol]])
	for symbol in SYMBOL_NAMES.size():
		if PAIR_PAYS[symbol] > 0:
			lines.append("Two %ss anywhere returns %d for 1" % [SYMBOL_NAMES[symbol], PAIR_PAYS[symbol]])
	lines.append("Two Stars anywhere win %d free spins" % FREE_SPINS)
	return lines


## The three symbols as one readable line, for the machine's window and for a toast.
static func line_text(reels: Array[int]) -> String:
	var names: Array[String] = []
	for symbol in reels:
		names.append(SYMBOL_NAMES[symbol] if symbol >= 0 and symbol < SYMBOL_NAMES.size()
			else "?")
	return " ".join(names)
