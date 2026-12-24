class_name Wheel
extends RefCounted
## THE BIG WHEEL. One wheel of seventy three equal segments, each painted with a payout tier,
## 1x, 3x, 5x, 17x or 23x; the player stakes chips on as many tiers as she likes, the pointer
## stops on one segment, and a bet on that segment's tier is paid. Every other bet is lost.
## The owner asked for it by name (2026-11-05: "closer to the rust wheel with different
## payout levels"); it replaced a colour and number roulette nobody understood at a glance.
##
## THE CONVENTION, which the felt prints: A TIER OF n PAYS n TO 1. A winning bet hands back
## n times the stake PLUS the stake itself, so 10 chips on 3x come back as 40. That is the
## Rust wheel's own convention and it is the honest reading of a big "3x" painted on a
## segment: you win three times what you put down.
##
## THE ARITHMETIC. A tier of n with c segments returns c (n + 1) / 73 of every chip staked on
## it, over the long run, and every tier here comes to 72 / 73: 98.6 per cent, whichever she
## backs.
##
##   1x   36 segments   36 x 2      3x   18 segments   18 x 4      5x   12 segments   12 x 6
##   17x   4 segments    4 x 18     23x   3 segments    3 x 24                 every one = 72
##
## WHY SEVENTY THREE (owner 2026-12-24, "all games are unfair"). It was forty five segments with
## 10x and 20x on top, and the house kept 6.7 on three of the five tiers. A painted wheel only
## returns 99 on every bet if 1 / (n + 1) over the tiers sums to just over 1, and 1, 3, 5, 10, 20
## sum to 1.055: no count of segments fixes that, so the top two tiers moved. Each c is a divisor
## of 72 and the five add up to 73, which is the whole trick; under 67 segments one segment is
## already more than 1.5 per cent.
##
## Static only; spin() takes the caller's RandomNumberGenerator. Preload by path.

## Named for the rungs of the first wheel; TEN pays 17 and TWENTY pays 23 now (MULTIPLIERS).
enum Tier { ONE, THREE, FIVE, TEN, TWENTY }

## How many tiers there are, and so how long a bets array is.
const TIERS := 5

## What each tier pays TO ONE, indexed by Tier.
const MULTIPLIERS: Array[int] = [1, 3, 5, 17, 23]

## Equal segments round the wheel.
const SEGMENTS := 73

## THE WHEEL, clockwise from segment 0, as Tier values. Every other segment is a 1x, no two
## neighbors are alike, the three 23x sit a third of the wheel apart and the four 17x near the
## quarters. test_wheel.gd counts it.
const LAYOUT: Array[int] = [4, 0, 1, 0, 1, 0, 2, 0, 1, 0, 3, 0, 2, 0, 1, 0, 1, 0, 2, 0, 1, 0, 2, 0, 4,
	0, 1, 0, 3, 0, 1, 0, 2, 0, 1, 0, 2, 0, 1, 0, 1, 0, 2, 0, 1, 0, 3, 0, 2, 0,
	4, 0, 1, 0, 1, 0, 2, 0, 1, 0, 2, 0, 1, 0, 3, 0, 1, 0, 2, 0, 1, 0, 2]

## Player facing tier labels.
const TIER_LABELS: Array[String] = ["1x", "3x", "5x", "17x", "23x"]


## The tier painted on `segment`, or -1 for a segment that is not on the wheel.
static func tier_of(segment: int) -> int:
	if segment < 0 or segment >= SEGMENTS:
		return -1
	return LAYOUT[segment]


## How many segments carry `tier`.
static func segment_count(tier: int) -> int:
	var count := 0
	for painted: int in LAYOUT:
		if painted == tier:
			count += 1
	return count


## Where the pointer stops: 0 to SEGMENTS - 1, uniform.
static func spin(rng: RandomNumberGenerator) -> int:
	return rng.randi_range(0, SEGMENTS - 1)


## Chips staked across every tier. A negative entry counts as nothing, the same way payout()
## treats it.
static func total_staked(bets: Array) -> int:
	var total := 0
	for i: int in mini(bets.size(), TIERS):
		total += maxi(0, int(bets[i]))
	return total


## A fresh, empty bets array: one stake per tier, all zero.
static func empty_bets() -> Array[int]:
	var out: Array[int] = []
	out.resize(TIERS)
	out.fill(0)
	return out


## Chips handed back, THE STAKE INCLUDED; 0 when every bet lost. See Slots.payout() for the
## contract every game in this Palace shares. `bets[t]` is the stake on Tier t; only the
## winning tier's bet comes back, at (multiplier + 1) times. A segment that is not on the
## wheel pays nothing rather than erroring: it arrives from a caller, and a caller that has
## drifted should cost a spin, not the game.
static func payout(bets: Array, segment: int) -> int:
	var tier: int = tier_of(segment)
	if tier < 0 or tier >= bets.size():
		return 0
	var stake: int = int(bets[tier])
	if stake <= 0:
		return 0
	return (MULTIPLIERS[tier] + 1) * stake


## The long run return per chip staked on `tier`: c (n + 1) / SEGMENTS.
static func tier_return(tier: int) -> float:
	if tier < 0 or tier >= TIERS:
		return 0.0
	return float(segment_count(tier) * (MULTIPLIERS[tier] + 1)) / float(SEGMENTS)


static func tier_edge(tier: int) -> float:
	return 1.0 - tier_return(tier)


## WHAT THE LOBBY SIGN PRINTS: the worst tier on the wheel, though they are all alike today.
static func house_edge() -> float:
	var worst := 0.0
	for tier: int in TIERS:
		worst = maxf(worst, tier_edge(tier))
	return worst


## The kindest tier's edge: the sign prints a range if it ever differs from the worst.
static func best_edge() -> float:
	var best := 1.0
	for tier: int in TIERS:
		best = minf(best, tier_edge(tier))
	return best


## The felt's own rules, for the rules card and test_published_payouts.gd, which reads every
## "n to 1" here back against payout(). Player facing, so no dashes.
static func rules_lines() -> Array[String]:
	var lines: Array[String] = [
		"%d segments. Stake on any tiers you like; the pointer picks one segment." % SEGMENTS,
	]
	for tier: int in TIERS:
		lines.append("%s pays %d to 1, on %d of %d segments."
			% [TIER_LABELS[tier], MULTIPLIERS[tier], segment_count(tier), SEGMENTS])
	lines.append("The house keeps %.1f bits of every 100 on every tier." % (house_edge() * 100.0))
	return lines
