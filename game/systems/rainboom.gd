class_name Rainboom
extends RefCounted
## RAINBOOM, the Palace's crash game, as arithmetic (plan 2026-12-08 C3). A pegasus climbs, the
## multiplier rises from 1.00x, and at a point drawn before she leaves the ground she breaks
## the sound barrier and the round is over. Cash out before that and the stake comes back
## times the multiplier; be there when it happens and it does not come back at all.
##
## THE CRASH POINT. One uniform draw u in [0, 1):
##
##     crash = max(1.0, (1 - EDGE) / (1 - u)),  capped at MAX_CRASH
##
## For any x > 1 (and under the cap), P(crash >= x) = P(1 - u <= (1 - EDGE) / x)
## = (1 - EDGE) / x. A player who cashes out at x is paid x times her stake with exactly that
## chance, so her expected return is x * (1 - EDGE) / x = 1 - EDGE at EVERY target. That is the
## whole proof that the sign's one number is true of every way of playing it: there is no
## "safe" target and no "greedy" target, the house keeps EDGE of every stake. The flat part,
## u < EDGE, is the round that busts before she is off the ground; with the board rounding
## down to the cent, every crash under 1.01x shows (and settles) as 1.00x, about 2 rounds in
## 100 (1 - 0.99 / 1.01). Nothing cashes out at 1.00x, so the edge holds at every cent.
## P(crash < 2x) = 1 - 0.99 / 2 = 0.505.
##
## THE CAP. MAX_CRASH (100x) is where she always booms. It only changes anything for a player
## waiting past 100x, who could never be paid more than that anyway: P(crash >= 100) is
## under one round in a hundred, and nobody cashing out below the cap is touched by it.
##
## THE CLIMB. multiplier_at(t) = exp(GROWTH * t): 2x at 6.3 s, 5x at 14.6 s, 10x at 21 s, so
## the typical round (median crash about 1.98x) is over in ten seconds or so with the launch
## and the boom. The menu draws with this; the settle never trusts the drawing (the ranch
## checks cashed_at <= crash itself).
##
## Static only, no state. The generator is handed in, so the ranch's seeded casino generator
## decides every round and a gate can replay one. Player facing text: no dashes.

## The house's share of every stake, the number the House rules page prints.
const HOUSE_EDGE := 0.01

## She always booms here.
const MAX_CRASH := 100.0

## How fast the multiplier climbs: multiplier_at(t) = exp(GROWTH * t).
const GROWTH := 0.11

## The lowest cash out there is: the multiplier on the ground.
const START := 1.0


static func house_edge() -> float:
	return HOUSE_EDGE


## Where this round ends, from one draw of `rng`. Rounded DOWN to the cent the board shows,
## so the number she sees at the boom is the number that settled (rounding down only moves the
## boom earlier, never later, so a cash out the board showed as in time was in time).
static func crash_point(rng: RandomNumberGenerator) -> float:
	return crash_from_uniform(rng.randf())


## The formula on its own, for the tests and for anyone checking the sign with a pencil.
static func crash_from_uniform(u: float) -> float:
	var x: float = (1.0 - HOUSE_EDGE) / maxf(1e-9, 1.0 - clampf(u, 0.0, 1.0))
	x = clampf(x, START, MAX_CRASH)
	return floorf(x * 100.0 + 1e-6) / 100.0


## Bits handed back for cashing out at `cashed_at` in a round that crashes at `crash`, THE
## STAKE INCLUDED; 0 when she was still on board at the boom or the cash out is not a real
## multiplier. Nothing cashes out AT 1.00x: that
## is the ground, and a 1.00x crash is the round that never left it (otherwise cashing out at
## lift off would be a free refund and the edge on that bust would vanish).
static func payout(stake: int, cashed_at: float, crash: float) -> int:
	if stake <= 0 or cashed_at <= START or cashed_at > crash:
		return 0
	return worth(stake, cashed_at)


## What `stake` is worth at multiplier `at`: to the nearest bit, but never past the fair price
## (stake * at / (1 - HOUSE_EDGE)), the same as the races. Rounding 10.5 up to 11 would pay a
## player who cashes 10 out at 1.05x every round more than she stakes.
static func worth(stake: int, at: float) -> int:
	var due: float = float(stake) * at
	return mini(roundi(due), floori(due / (1.0 - HOUSE_EDGE) + 1e-6))


## The multiplier `t` seconds after lift off.
static func multiplier_at(t: float) -> float:
	return exp(GROWTH * maxf(0.0, t))


## Seconds after lift off at which the multiplier reaches `m`.
static func time_to(m: float) -> float:
	return log(maxf(START, m)) / GROWTH
