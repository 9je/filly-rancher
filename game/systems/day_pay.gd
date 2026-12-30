extends RefCounted
## WHAT A GAME YOU CAN PLAY EVERY DAY PAYS (zap apples, the cart run, the boat trip). The day pays for your best go of it:
## the first pays in full, a better one later pays what it is better by, and any other the little a repeat is worth.
## (Till 2026-12-30 the first go used up the day: one apple, 5 bits, and then a bit each till tomorrow.)
## `key` is the game's: `<key>_paid` is the day it last paid for, `<key>_paid_had` the most that day's goes were worth.


## `full` is what this go is worth as a first one, `again` as a repeat.
static func take(read: Callable, keep: Callable, key: String, day: int, full: int, again: int) -> int:
	var had := int(read.call(key + "_paid_had", 0)) if int(read.call(key + "_paid", -1)) >= day else 0
	var first := int(read.call(key + "_paid", -1)) < day
	keep.call(key + "_paid", maxi(day, int(read.call(key + "_paid", -1))))
	keep.call(key + "_paid_had", maxi(had, full))
	return full if first else maxi(full - had, again)
