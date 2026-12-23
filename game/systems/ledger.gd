class_name Ledger
extends RefCounted
## THE COMPANY'S HOLD ON THE PLAYER, AS ARITHMETIC. A sponsorship balance that the ranch
## was bought with, a collection day every three cycles that adds upkeep and a service
## charge to it, a quota of ponies that has to be delivered between one collection day and
## the next, and a four rung ladder of collectors for the periods where neither happens.
## No scene, no clock, no RNG: the cycle number comes in as an argument, the same
## discipline game/systems/production.gd and game/systems/economy.gd are built under, so
## the whole of it is GUT testable in milliseconds (game/test/test_ledger.gd).
##
## --- THE PROMISE THIS CLASS EXISTS TO KEEP -------------------------------------------
##
## A player who never delivers a pony cannot pay the balance off. That is the premise of
## the whole phase: the ranch is not a business, it is a debt with a supply contract
## attached, and only coloured stock (the quota) can close it.
##
## THE MECHANISM WAS A HIDDEN FLOOR, AND IS NOW A VISIBLE RULE (P8; playtest 2026-11-08
## items 4 to 6). A 5,000 bit PRINCIPAL_FLOOR that bits could never go under kept the
## promise, but nothing on screen said so and the owner read it as a grind trap. Now bits pay
## the balance all the way down, and THE ACCOUNT CLOSES ONLY ON A COLLECTION DAY, AND ONLY
## WITH THE QUOTA MET: a balance at zero with the quota short stays open, and the Pay tab
## says so in as many words (quota_status()). The quota counts colored ponies only (a
## Bloomed Drifter or a named pony; a blank Drifter is a token intake fee, BLANK_INTAKE_FEE),
## so gems alone still never close it. And since the first collection day is the earliest it
## can close, the letter that explains the rules always arrives first (item 6).
## test_gems_alone_never_close_the_account asserts it.
##
## --- NOTHING IS EVER DELETED ----------------------------------------------------------
##
## A collector revokes a permit, padlocks a pen or recalls the beam. Every one of those is
## a note in this object that relieve() takes back the moment the balance is under the
## ceiling; the permit is still bought, the pen is still built, the ponies inside it are
## still hers, and NO PONY IS EVER TAKEN. (The one place after the fork where a collector
## reaches into a pen is the Resistance route, which is a later slice and is not here.)

## Preloaded by path rather than referenced through the global class_name, per the
## convention at the top of game/scripts/pony_rig.gd.
const EconomyScript := preload("res://systems/economy.gd")

enum Punishment { NONE, FEE, PERMIT_REVOKED, PEN_PADLOCKED, BEAM_RECALLED }

## The collector ladder, in the order the design doc names it. Index by `tier`, clamped at
## the end: the fourth failure and the fortieth both recall the beam.
const LADDER: Array[int] = [Punishment.FEE, Punishment.PERMIT_REVOKED,
	Punishment.PEN_PADLOCKED, Punishment.BEAM_RECALLED]

## What the ranch, the beam and the first pen cost, in bits, at a price the player never
## agreed to. Shown from minute one and never hidden.
const STARTING_BALANCE := 25000

## Cycles between collection days. OVERHAUL M3 (docs/ECONOMY.md rule 1): every day. It was
## three, and the quota of 2 ponies never rose, so a week asked nothing of a player after
## day 2 (econ_sim: met by day 2 in 99.8% of runs).
const PERIOD_CYCLES := 1

## THE DAILY REQUISITION, in Yield (systems/pony_yield.gd), due by the next dawn. Index =
## the day's cycle (Day 1 is cycle 0). Proven in tools/econ_sim_v2.py: no Drifter-only
## strategy meets day 6, and a hoarder loses her best to the Collectors.
## SUNNY ACRES (Phase 3, docs/CORE_LOOP.md): Days 1 and 2 are Act One and ask for nothing; the
## first Requisition is Day 3's (it was 12 on Day 2, judged at Day 3's dawn by a quota the
## screen no longer shows: a Collector for a rule nopony was told).
const QUOTA_BY_DAY: Array[int] = [0, 0, 30, 55, 90, 140, 220]
const STARTING_QUOTA := 0

## Over this, a collector calls whether or not the quota was met, and every punishment
## stands until the balance is back under it.
const CEILING := 40000

## THE COLOUR LOOP (P8, docs/sprint-plan-2026-11-08.md section 2.1): the Factory only wants
## colour. A blank Drifter (no mark yet) is taken for this token fee, paid into the purse; she
## credits nothing against the balance and does not count toward the quota.
const BLANK_INTAKE_FEE := 30

## Upkeep: a base, plus a charge per built plot and per open permit, times the rank
## multiplier. UPKEEP_BASE is 1800 for a pacing reason with a test on it: a fresh ranch is
## one free Paddock holding three ponies, three ponies at the best production rate earn
## 2700 bits in one collection period, and the first collection day has to charge more than
## that so the balance goes UP in the player's first hour even if she sells everything.
## OVERHAUL M3: billed daily now, so a third of the old three-day bill (1800/350/450).
const UPKEEP_BASE := 600
const UPKEEP_PER_PLOT := 117
const UPKEEP_PER_PERMIT := 150

## The service charge, as a fraction of the balance, with a floor so a nearly settled
## balance still visibly costs something to carry.
const INTEREST_RATE := 0.0133
const MIN_SERVICE_CHARGE := 25

## Credit for delivering one pony of the crowd, and the multiplier a NAMED pony's unit value
## is scaled by (DELIVERY_UNIT_BY_RARITY times this), so a legendary clears 4,000. The units
## are the gem values from before PS9 trimmed gem sales, kept here so a delivery is not cut
## twice (the repeat falloff is its trim). A named delivery is the best money in the game by a wide margin. That is
## deliberate, and it is the whole hinge of the story.
const DELIVERY_CREDIT_STOCK := 300
const DELIVERY_NAMED_MULTIPLIER := 40
const DELIVERY_UNIT_BY_RARITY := {
	PonyData.Rarity.COMMON: 5,
	PonyData.Rarity.UNCOMMON: 12,
	PonyData.Rarity.RARE: 30,
	PonyData.Rarity.LEGENDARY: 100,
}

## What the first rung of the ladder costs in bits.
const COLLECTOR_FEE := 500

## How long the beam is "recalled" for, in cycles.
const BEAM_RECALL_CYCLES := 1

## Emitted whenever `balance` actually moves. Carries the new total so a HUD can bind to it
## without a second read, matching Economy.bits_changed's rule.
signal changed(balance: int)

## Emitted by run_collection_day() with the summary it returns, so a HUD, a toast and a
## letter can all hang off one event.
signal collection_day(summary: Dictionary)

var balance := STARTING_BALANCE
var quota := STARTING_QUOTA
var delivered_this_period := 0
## OVERHAUL M3: the Yield delivered toward this day's Requisition (quota is counted in it).
var yield_this_period := 0.0
var periods_run := 0

## Every pony this ranch has ever shipped, across every period. Counted here rather than in
## the ranch because a delivered pony leaves no trace anywhere else by design, and the
## receipt letter counts her shipments back to her ("your 12th delivery!"). Saved, so a
## reload does not start the count over and hand her a first receipt on her twentieth pony.
var shipments := 0

## THE ACCOUNT IS CLOSED: a collection day found the balance paid and the quota met (see the
## class comment). From then on there is no upkeep and no service charge; the quota stands.
var closed := false

## Credit the last credit_delivery() could not take off a balance already at zero, for the
## caller to pay into the purse instead (a balance never goes below zero any more).
var last_overflow := 0

## How far up LADDER the next failure will reach. Raised by a failed collection day,
## lowered by one (not reset) by a good one, so recovering from a bad run takes as many
## good periods as the bad run took.
var tier := 0

## The punishment the collector will serve, taken exactly once by
## take_pending_punishment(). Separated from the collection day itself because the design
## doc puts the visit at dawn and the arithmetic at the cycle boundary.
var pending_punishment: int = Punishment.NONE

## THE CYCLE THE PENDING PUNISHMENT WAS ARMED ON, or -1 when nothing is armed. This is what
## makes "the letter arrives before the knock" true rather than a phrase in a doc comment.
##
## A COLLECTION DAY ALWAYS LANDS ON A DAWN: is_collection_cycle() only answers true at a
## cycle boundary and a cycle's first phase is DAWN by construction. So a caller that
## served the pending punishment at "the next DAWN" served it in the same breath as the
## bill: the letter and the knock in one frame, which is not the beat the spec describes.
## game/world/ranch.gd's _maybe_serve_collector() therefore requires the current cycle to be
## STRICTLY GREATER than this one, which puts the visit on the first dawn of a LATER cycle:
## the player reads the notice, has a cycle to ship or to pay, and then somebody calls.
##
## SAVED, like pending_punishment itself, so a session that quits between the notice and the
## visit comes back owing the same visit on the same dawn rather than one dawn early.
var pending_punishment_cycle := -1

## Permit unlock ids currently revoked, and plot slot ids currently padlocked. Plain
## Strings, and untyped Arrays, for GameState.unlocks' reason: these are assigned
## dynamically from the ranch and from tests, and a typed array would refuse an untyped
## literal at runtime rather than at parse time.
var revoked_permits: Array = []
var padlocked_slots: Array = []

## Cycle index the beam comes back at, or -1 when it was never recalled.
var beam_recalled_until := -1

## A REPEAT PAYS LESS (PS9, playtest 2026-11-05 item 69: the owner's money came from sending
## up every pony who was not one of a kind). Within one cycle the same kind is credited full,
## then 70%, 50%, and 35% from the fourth on; every Drifter is one kind (DRIFTER_KIND); a new
## cycle starts the count again. `repeats` is {kind: deliveries this cycle} for repeats_cycle.
const REPEAT_FALLOFF := [1.0, 0.7, 0.5, 0.35]
const DRIFTER_KIND := &"drifter"
var repeats := {}
var repeats_cycle := -1


## Which collection period `cycle` falls in.
## The Requisition due for the day that is `cycle` (Day 1 is cycle 0); past the table, its last.
static func quota_for_cycle(cycle: int) -> int:
	return QUOTA_BY_DAY[clampi(cycle, 0, QUOTA_BY_DAY.size() - 1)]


static func period_of(cycle: int) -> int:
	return int(floor(float(maxi(0, cycle)) / float(PERIOD_CYCLES)))


## Is `cycle` a collection day? Cycle zero is not: the day the player starts is the day she
## is handed the ranch, and billing her for it before she has walked out of the house would
## be a joke with no setup.
static func is_collection_cycle(cycle: int) -> bool:
	return cycle > 0 and cycle % PERIOD_CYCLES == 0


## Bits credited for delivering one pony. Stock is a flat rate; a named pony is her gem
## value times the multiplier.
## A DELIVERY PAYS HER TOO (PT9; playtest 2026-11-05: "i thought i was gonna get paid but it
## went to debt"). The full credit comes off the balance, as it always has (the story's pace of
## paying the debt is unchanged), and HANDLER_SHARE of it goes into her purse on top.
const HANDLER_SHARE := 0.25


static func handler_share(credit: int) -> int:
	return int(round(float(maxi(0, credit)) * HANDLER_SHARE))


static func delivery_credit(rarity: int, is_stock: bool, blank: bool = false) -> int:
	if blank:
		return 0
	if is_stock:
		return DELIVERY_CREDIT_STOCK
	var unit: int = int(DELIVERY_UNIT_BY_RARITY.get(rarity, 0))
	return unit * DELIVERY_NAMED_MULTIPLIER


## What delivering her would credit now, counting the repeats so far this cycle. Spends nothing.
## `blank`: a Drifter with no mark yet, who credits nothing (BLANK_INTAKE_FEE).
func quote_delivery(rarity: int, is_stock: bool, kind: StringName = &"", cycle: int = -1,
		blank: bool = false) -> int:
	var base: int = delivery_credit(rarity, is_stock, blank)
	if kind == &"" or cycle != repeats_cycle:
		return base
	var n: int = int(repeats.get(String(kind), 0))
	return int(round(float(base) * float(REPEAT_FALLOFF[mini(n, REPEAT_FALLOFF.size() - 1)])))


func upkeep_for(built_plots: int, open_permits: int, rank_multiplier: float = 1.0) -> int:
	var raw: int = UPKEEP_BASE + maxi(0, built_plots) * UPKEEP_PER_PLOT \
		+ maxi(0, open_permits) * UPKEEP_PER_PERMIT
	return int(round(float(raw) * maxf(0.0, rank_multiplier)))


func service_charge() -> int:
	if balance <= 0 or closed:
		return 0
	return maxi(MIN_SERVICE_CHARGE, int(round(float(balance) * INTEREST_RATE)))


## The most bits pay() will accept right now: the whole balance. Never negative.
func payable() -> int:
	return maxi(0, balance)


## WHETHER A COLLECTION DAY IS OWED FOR `cycle`: true only when `cycle` really is a
## collection cycle AND the period it falls in has not already been billed. Reads only
## `periods_run`, which travels with the save (to_dict()/from_dict()), so a caller can ask
## this instead of keeping its own runtime counter of the last cycle it billed.
##
## THIS IS THE WHOLE FIX FOR A BUG A RUNTIME COUNTER CANNOT SEE. game/world/ranch.gd used
## to guard run_collection_day() with a plain `var _last_collection_cycle := -1` that reset
## to -1 on every fresh process; a save loaded mid cycle (or a fresh process booting
## straight into one) had no way to tell "never billed" from "billed by the session that
## wrote this save", and re-billed the same period's upkeep and service charge, escalated
## the tier a second time, and threw away delivered_this_period's count. periods_run is
## the one number that already survives that boundary honestly, because it is part of the
## save.
func is_collection_day_due(cycle: int) -> bool:
	return is_collection_cycle(cycle) and period_of(cycle) > periods_run


## THE COLLECTION DAY. Adds the upkeep and the service charge, judges the period, arms the
## next collector, and starts the count again. Returns everything the ranch, the statement
## and the tests need, in one dictionary, so nothing has to ask this object a second
## question about a moment that has already passed.
func run_collection_day(cycle: int, built_plots: int, open_permits: int,
		rank_multiplier: float = 1.0) -> Dictionary:
	var delivered: int = delivered_this_period
	var given: float = yield_this_period
	var quota_met: bool = given + 0.001 >= float(quota)
	# THE ACCOUNT CLOSES HERE OR NOWHERE (class comment): paid down and the quota met.
	# Not on a day that asked for nothing (Day 1's Requisition is 0): the account closes on colour given.
	var closed_now: bool = not closed and balance <= 0 and quota_met and quota > 0
	if closed_now:
		closed = true
		balance = 0
	var upkeep: int = 0 if closed else upkeep_for(built_plots, open_permits, rank_multiplier)
	var charge: int = service_charge()
	balance += upkeep + charge

	var over_ceiling: bool = balance > CEILING
	var punishment: int = Punishment.NONE
	if quota_met and not over_ceiling:
		tier = maxi(0, tier - 1)
	else:
		punishment = LADDER[clampi(tier, 0, LADDER.size() - 1)]
		tier = mini(tier + 1, LADDER.size())
	pending_punishment = punishment
	pending_punishment_cycle = cycle if punishment != Punishment.NONE else -1

	delivered_this_period = 0
	yield_this_period = 0.0
	# Caught up in one bill: a clock that jumped several days (a test, a long-closed save)
	# is billed once, not once per day it skipped.
	periods_run = maxi(periods_run + 1, period_of(cycle))
	var was_quota := quota
	quota = quota_for_cycle(cycle)

	var summary := {
		"period": period_of(cycle),
		"upkeep": upkeep,
		"service_charge": charge,
		"delivered": delivered,
		"yield": given,
		"quota": was_quota,
		"shortfall": maxf(0.0, float(was_quota) - given),
		"next_quota": quota,
		"quota_met": quota_met,
		"over_ceiling": over_ceiling,
		"punishment": punishment,
		"balance": balance,
		"closed_now": closed_now,
		"closed": closed,
	}
	changed.emit(balance)
	collection_day.emit(summary)
	return summary


## THERE IS NOPONY LEFT TO OWE (world/open_house.gd): the account is shut, and so is every day after it.
func shut(cycle: int) -> void:
	closed = true
	balance = 0
	quota = 0
	tier = 0
	pending_punishment = Punishment.NONE
	pending_punishment_cycle = -1
	delivered_this_period = 0
	yield_this_period = 0.0
	periods_run = maxi(periods_run, period_of(cycle))


## One pony delivered. Returns her credit, counts her toward the quota, and takes the balance
## down by it, never below zero: what a paid-off balance cannot take is left in last_overflow
## for the caller to pay into the purse. `kind` and `cycle` price her as a repeat
## (REPEAT_FALLOFF); an empty kind is not counted.
##
## A BLANK DRIFTER (`blank`) is shipped and counted as a shipment, and that is all: no
## credit, no quota. The caller pays her BLANK_INTAKE_FEE into the purse.
func credit_delivery(rarity: int, is_stock: bool, kind: StringName = &"", cycle: int = -1,
		blank: bool = false, yield_points: float = -1.0) -> int:
	last_overflow = 0
	if blank:
		shipments += 1
		yield_this_period += maxf(0.0, yield_points) if yield_points >= 0.0 else 0.0
		return 0
	var credit: int = quote_delivery(rarity, is_stock, kind, cycle)
	if credit <= 0:
		return 0
	if kind != &"":
		if cycle != repeats_cycle:
			repeats = {}
			repeats_cycle = cycle
		repeats[String(kind)] = int(repeats.get(String(kind), 0)) + 1
	var applied: int = mini(credit, maxi(0, balance))
	last_overflow = credit - applied
	balance -= applied
	delivered_this_period += 1
	# Her Yield toward the day's Requisition; a caller with no Yield to give counts her as 1.
	yield_this_period += yield_points if yield_points >= 0.0 else 1.0
	shipments += 1
	changed.emit(balance)
	return credit


## WHAT THE PAY TAB SHOWS (P8 item 4): the quota as a bar and the collection day, as data.
## {delivered, quota, day (the collection day's number, Day 1 being cycle 0), days_left,
## balance, closed, first (no collection day has run yet)}.
func quota_status(cycle: int) -> Dictionary:
	var next_cycle: int = (period_of(cycle) + 1) * PERIOD_CYCLES
	return {
		"delivered": int(floor(yield_this_period + 0.001)),
		"ponies": delivered_this_period,
		"quota": quota,
		"next": quota_for_cycle(maxi(0, cycle) + 1),
		"day": next_cycle + 1,
		"days_left": maxi(0, next_cycle - maxi(0, cycle)),
		"balance": balance,
		"closed": closed,
		"first": periods_run == 0,
	}


## Pay bits against the balance. Returns what was actually taken, which is zero for a
## non positive amount and is capped at payable(). A caller must debit the wallet by the
## RETURN VALUE, never by what it asked for.
func pay(bits: int) -> int:
	if bits <= 0:
		return 0
	var taken: int = mini(bits, payable())
	if taken <= 0:
		return 0
	balance -= taken
	changed.emit(balance)
	return taken


## The punishment a collector should serve at this dawn, taken exactly once. A second call
## before the next collection day answers NONE, so a dawn that fires twice (a mid session
## load, a pinned clock) cannot serve one collector twice.
##
## WHEN it may be taken is the caller's question, not this one's: see
## pending_punishment_cycle and game/world/ranch.gd's _maybe_serve_collector().
func take_pending_punishment() -> int:
	var punishment: int = pending_punishment
	pending_punishment = Punishment.NONE
	pending_punishment_cycle = -1
	return punishment


## GIVE EVERYTHING BACK, once the balance is under the ceiling. Returns what was cleared,
## `{"permits": Array, "slots": Array, "beam": bool}`, so the caller can re-open the fences,
## unpadlock the pens and hand the horn back; or an EMPTY dictionary when there was nothing
## to give back or she is still over the ceiling, which is the caller's cue to do nothing
## and say nothing.
## THE RECALL IS CLEARED WHETHER OR NOT IT WAS STILL RUNNING, but it is only REPORTED when
## it was. beam_recalled_until is a cycle number that goes stale on its own clock: one cycle
## after the visit the horn is already back, and a note left sitting in this field would
## make the next relieve() announce it was handing back something the player has been using
## for the last twenty minutes. `cycle` is the world's current cycle; pass -1 (the default)
## from a caller that has no clock, which reads every recall as still running and is the
## safe way round, because it hands the horn back rather than forgetting to.
func relieve(cycle: int = -1) -> Dictionary:
	if balance > CEILING:
		return {}
	var recalled: bool = beam_is_recalled(cycle) if cycle >= 0 else beam_recalled_until >= 0
	if revoked_permits.is_empty() and padlocked_slots.is_empty() and beam_recalled_until < 0:
		return {}
	var given := {
		"permits": revoked_permits.duplicate(),
		"slots": padlocked_slots.duplicate(),
		"beam": recalled,
	}
	revoked_permits = []
	padlocked_slots = []
	beam_recalled_until = -1
	if given["permits"].is_empty() and given["slots"].is_empty() and not recalled:
		# Nothing was actually owed back: the only note on file was a recall that had
		# already expired, and it has now been tidied away. An empty answer is the caller's
		# cue to say nothing, which is right, because there is nothing to tell her.
		return {}
	return given


func beam_is_recalled(cycle: int) -> bool:
	return beam_recalled_until >= 0 and cycle < beam_recalled_until


## The Depot's statement, as lines. Made out to the player by name, because the Company
## knowing your name is part of the register.
func statement_lines(player_name: String, built_plots: int, open_permits: int,
		cycle: int) -> Array[String]:
	var next_cycle: int = (period_of(cycle) + 1) * PERIOD_CYCLES
	var lines: Array[String] = []
	lines.append("Cloudsdale Weather Corporation, Sponsorship Services")
	lines.append("Account: %s" % player_name)
	lines.append("Sponsorship balance: %d bits" % balance)
	lines.append("Upkeep next collection: %d bits" % upkeep_for(built_plots, open_permits))
	lines.append("  base %d, plots %d at %d, permits %d at %d" % [
		UPKEEP_BASE, built_plots, UPKEEP_PER_PLOT, open_permits, UPKEEP_PER_PERMIT])
	lines.append("Service charge next collection: %d bits" % service_charge())
	var days := next_cycle - cycle
	# "Collections passed: 0" read as a counter that never moved (item 62): before the
	# first one, the statement says when it comes instead.
	lines.append("%s collection: %s" % ["First" if periods_run == 0 else "Next",
		"tomorrow" if days <= 1 else "in %d days" % days])
	# "31 of 2" read as a broken counter (playtest 2026-11-05 item 62): say met or short.
	if delivered_this_period >= quota:
		lines.append("Quota met: %d delivered, %d needed" % [delivered_this_period, quota])
	else:
		lines.append("Quota: %d more to deliver (%d of %d)" % [quota - delivered_this_period,
			delivered_this_period, quota])
	if periods_run > 0:
		lines.append("Collections passed: %d" % periods_run)
	lines.append("The quota counts colored ponies: Bloomed Drifters and named ponies.")
	lines.append("Blank Drifters are taken for a %d bit intake fee and do not count." % BLANK_INTAKE_FEE)
	if closed:
		lines.append("Account closed. The quota stands. Thank you for choosing Cloudsdale!")
	else:
		lines.append("The account closes on a collection day, paid in full with the quota met.")
	return lines


func to_dict() -> Dictionary:
	return {
		"balance": balance,
		"quota": quota,
		"delivered_this_period": delivered_this_period,
		"yield_this_period": yield_this_period,
		"daily": true,
		"periods_run": periods_run,
		"shipments": shipments,
		"tier": tier,
		"pending_punishment": pending_punishment,
		"pending_punishment_cycle": pending_punishment_cycle,
		"revoked_permits": revoked_permits.duplicate(),
		"padlocked_slots": padlocked_slots.duplicate(),
		"beam_recalled_until": beam_recalled_until,
		"repeats": repeats.duplicate(),
		"repeats_cycle": repeats_cycle,
		"closed": closed,
	}


## Rebuild from a to_dict() dictionary, or from one JSON.parse_string handed back, which is
## the same thing with every number as a float. Every field is optional and falls back to a
## brand new ledger's value, which is what makes an older save load without a migration
## step; and every field is CLAMPED rather than trusted, so a hand edited file cannot
## produce a negative quota or a rung the ladder does not have.
static func from_dict(d: Dictionary) -> Ledger:
	var out := Ledger.new()
	out.balance = int(d.get("balance", STARTING_BALANCE))
	out.quota = maxi(0, int(d.get("quota", STARTING_QUOTA)))
	out.delivered_this_period = maxi(0, int(d.get("delivered_this_period", 0)))
	out.periods_run = maxi(0, int(d.get("periods_run", 0)))
	out.yield_this_period = maxf(0.0, float(d.get("yield_this_period", 0.0)))
	# A save from before the daily Requisition counted periods of three days.
	if not bool(d.get("daily", false)):
		out.periods_run *= 3
		out.quota = quota_for_cycle(out.periods_run)
	out.shipments = maxi(0, int(d.get("shipments", 0)))
	out.tier = clampi(int(d.get("tier", 0)), 0, LADDER.size())
	out.pending_punishment = clampi(int(d.get("pending_punishment", Punishment.NONE)),
		Punishment.NONE, Punishment.BEAM_RECALLED)
	# A save written before this field existed carries no arming cycle. -1 is the honest
	# answer for it and it is also the permissive one: any cycle is later than -1, so an
	# older save's armed collector calls at the very next dawn rather than never.
	out.pending_punishment_cycle = int(d.get("pending_punishment_cycle", -1))
	out.revoked_permits = _string_list(d.get("revoked_permits", []))
	out.padlocked_slots = _string_list(d.get("padlocked_slots", []))
	out.beam_recalled_until = int(d.get("beam_recalled_until", -1))
	out.repeats_cycle = int(d.get("repeats_cycle", -1))
	out.closed = bool(d.get("closed", false))
	var reps: Variant = d.get("repeats", {})
	if typeof(reps) == TYPE_DICTIONARY:
		for k in (reps as Dictionary):
			out.repeats[str(k)] = maxi(0, int(reps[k]))
	return out


static func _string_list(value: Variant) -> Array:
	var out: Array = []
	if typeof(value) != TYPE_ARRAY:
		return out
	for entry in (value as Array):
		out.append(str(entry))
	return out
