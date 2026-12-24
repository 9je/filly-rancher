extends RefCounted
## CLOUD DROP, the Palace's plinko board, as arithmetic (plan 2026-12-08 C4). A bit-coin falls
## through ROWS rows of cloud pegs; at every peg it goes left or right, and the bucket it lands
## in pays the stake times that bucket's multiplier.
##
## THE PATH IS DRAWN FIRST. One fair coin per row off the casino's seeded generator decides the
## whole fall before the coin leaves the chute; the board only animates it. The bucket is the
## number of rights, so it is binomial: P(bucket k) = C(ROWS, k) / 2^ROWS. With 12 rows that is
## 1, 12, 66, 220, 495, 792, 924, 792, ... in 4096: the middle is common, the edges are one drop
## in 4096 each.
##
## THE TABLE AND THE EDGE. MULTIPLIERS is symmetric, 0.2x in the middle to 25x at either edge.
## The expected return is sum(P(k) * MULTIPLIERS[k]) = 4072.2 / 4096 = 0.99419, so the house
## keeps 0.58 bits of every 100 (printed as 0.6). The 1.3x buckets (24 drops in 100) were 1.2x
## until 2026-12-24: the common win is the one that grew. house_edge() WORKS IT OUT from the table
## rather than quoting it, so changing a bucket changes the House rules page in the same edit.
## Every multiplier is a whole tenth, so every stake the table offers (10, 50, 200) pays a whole
## number of bits and no rounding moves the edge.
##
## Static only, no state. Preloaded by path. Player facing text: no dashes.

const ROWS := 12

## How many coins can be on the board at once (each with its own stake).
const MAX_IN_FLIGHT := 5

## What each bucket pays, stake included, left to right (ROWS + 1 of them).
const MULTIPLIERS: Array[float] = [25.0, 8.0, 4.0, 2.0, 1.3, 0.6, 0.2, 0.6, 1.3, 2.0, 4.0,
	8.0, 25.0]


static func bucket_count() -> int:
	return ROWS + 1


## The chance of landing in bucket `k`: C(ROWS, k) / 2^ROWS.
static func chance(k: int) -> float:
	if k < 0 or k > ROWS:
		return 0.0
	return float(_choose(ROWS, k)) / float(1 << ROWS)


## The share of every stake the house keeps, from the table itself.
static func house_edge() -> float:
	return 1.0 - expected_return()


static func expected_return() -> float:
	var r := 0.0
	for k: int in bucket_count():
		r += chance(k) * MULTIPLIERS[k]
	return r


static func multiplier(k: int) -> float:
	return MULTIPLIERS[clampi(k, 0, ROWS)]


## One drop: a 0 (left) or 1 (right) per row off `rng`, and the bucket it ends in.
## Returns {"path": Array[int], "bucket": int}.
static func drop(rng: RandomNumberGenerator) -> Dictionary:
	var path: Array[int] = []
	var rights := 0
	for r: int in ROWS:
		var step: int = 1 if rng.randf() < 0.5 else 0
		path.append(step)
		rights += step
	return {"path": path, "bucket": rights}


## Where a path ends: the number of rights in it.
static func bucket_of(path: Array) -> int:
	var rights := 0
	for step: Variant in path:
		rights += 1 if int(step) == 1 else 0
	return rights


## Bits handed back for `stake` landing in bucket `k`, THE STAKE INCLUDED (0.2x on 10 is 2).
static func payout(stake: int, k: int) -> int:
	if stake <= 0 or k < 0 or k > ROWS:
		return 0
	return roundi(float(stake) * MULTIPLIERS[k])


static func _choose(n: int, k: int) -> int:
	var out := 1
	for i: int in k:
		out = out * (n - i) / (i + 1)
	return out
