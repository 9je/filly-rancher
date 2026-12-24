extends RefCounted
## GEM DIG, the Palace's garden of gems, as arithmetic (playtest 2026-12-21 N60 "MORE CASINO
## GAMES"; N63 "Roobet / stake inspired games"). Twenty five flower beds. She picks how many
## hide a parasprite, then digs: every gem lifts the multiplier, she can stop and take it at any
## time, and one parasprite eats the lot.
##
## THE BEDS ARE DEALT FIRST, off the casino's seeded generator, before she touches one. Nothing
## moves afterwards, and the end of a round shows every bed, so she can see it was fair.
##
## THE PRICE. The chance of `d` gems in a row with `m` parasprites is C(25-m, d) / C(25, d), so a
## fair price is one over that. multiplier() pays RETURN of it, cut to the hundredth, whatever m
## and however long she digs: the house keeps one bit in a hundred, and no way of playing is
## better or worse than another. Whole bits are paid: the nearest, but
## never past the fair price.
##
## Static only, no state. Preloaded by path. Player facing text: no dashes.

const SIDE := 5
const TILES := SIDE * SIDE
## What comes back of every bit staked, in the long run.
const RETURN := 0.99
## The dearest a gem may get, in stakes (most()).
const TOP := 500.0
const MIN_BUGS := 1
const MAX_BUGS := 20
const START_BUGS := 3


static func gems(bugs: int) -> int:
	return TILES - bugs


## The chance that the first `dug` beds all hold gems.
static func chance(bugs: int, dug: int) -> float:
	if dug < 0 or dug > gems(bugs):
		return 0.0
	var p := 1.0
	for i in dug:
		p *= float(TILES - bugs - i) / float(TILES - i)
	return p


## What a bit is worth after `dug` gems; 1 before the first.
static func multiplier(bugs: int, dug: int) -> float:
	var p := chance(bugs, dug)
	if dug <= 0 or p <= 0.0:
		return 1.0 if dug == 0 else 0.0
	return floorf(RETURN / p * 100.0 + 1e-6) / 100.0


## How far a round goes: the last gem whose price is at most TOP, or every gem there is. The one
## that reaches it pays by itself, at its true price, so stopping there costs her nothing in the
## odds; past it a single round (52067x) could pay more than the ranch is worth.
static func most(bugs: int) -> int:
	var n := 1
	while n < gems(bugs) and multiplier(bugs, n + 1) <= TOP:
		n += 1
	return n


static func house_edge() -> float:
	return 1.0 - RETURN


static func payout(stake: int, bugs: int, dug: int) -> int:
	if stake <= 0 or dug <= 0:
		return 0
	var p := chance(bugs, dug)
	if p <= 0.0:
		return 0
	return mini(roundi(float(stake) * multiplier(bugs, dug)), floori(float(stake) / p + 1e-6))


## The beds that hide a parasprite: `bugs` different ones, every set as likely as any other.
static func deal(rng: RandomNumberGenerator, bugs: int) -> Array[int]:
	var beds: Array[int] = []
	for i in TILES:
		beds.append(i)
	var out: Array[int] = []
	for i in clampi(bugs, MIN_BUGS, MAX_BUGS):
		var j := rng.randi_range(i, TILES - 1)
		var held := beds[i]
		beds[i] = beds[j]
		beds[j] = held
		out.append(beds[i])
	out.sort()
	return out
