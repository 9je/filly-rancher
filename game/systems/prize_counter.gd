extends RefCounted
## THE PRIZE COUNTER AT THE CAGE WINDOW (plan 2026-12-08 C2: "this gives a win a target").
## Palace-only things the Market does not sell, each one something real in a system that
## already owns it:
##
##   CHARM  a lucky horseshoe: one extra rare sighting tomorrow (RareGate's daily cap, +1 on the
##          day after she buys it; Happenings asks extra_sightings()). Bought again once spent.
##   WEAR   a piece the player wears (systems/accessories.gd, LIST from PRIZE_FROM): bought once,
##          put on at once, and taken off or put back on from the counter after that.
##   DECOR  a decoration standing on the ranch (systems/decor.gd PRIZES, in their own spots).
##   PONY   the plinth prize: Trixie's contract. She goes into the saddlebag as a caught pony.
##
## This file only knows the shelf and the rules; ranch.gd (world/prize_desk.gd) moves the bits
## and hands over the prize. Preloaded by path, never by a class_name.

enum Kind { CHARM, WEAR, DECOR, PONY }

## The shelf, cheapest first; the plinth prize last. Prices against what a night at the tables
## pays (stakes 10, 50, 200; a 20x wheel pocket at 200 is 4,000): the charm is a couple of
## good spins, the plinth a run of luck.
const PRIZES: Array[Dictionary] = [
	{"id": &"lucky_charm", "name": "Lucky Horseshoe", "cost": 300, "kind": Kind.CHARM,
		"model": "res://assets/models/prize_horseshoe.glb"},
	{"id": &"dealer_visor", "name": "Dealer's Visor", "cost": 800, "kind": Kind.WEAR,
		"wear": &"dealer_visor", "model": "res://assets/models/dealer_visor.glb"},
	{"id": &"neon_star", "name": "Neon Star", "cost": 1500, "kind": Kind.DECOR,
		"decor": &"prize_neon_star", "model": "res://assets/models/prize_neon_star.glb"},
	{"id": &"top_hat", "name": "Top Hat", "cost": 2500, "kind": Kind.WEAR,
		"wear": &"top_hat", "model": "res://assets/models/top_hat.glb"},
	{"id": &"slot_machine", "name": "Slot Machine", "cost": 4000, "kind": Kind.DECOR,
		"decor": &"prize_slot", "model": "res://assets/models/pc_slot.glb"},
	{"id": &"prize_wheel", "name": "Little Wheel", "cost": 6500, "kind": Kind.DECOR,
		"decor": &"prize_wheel", "model": "res://assets/models/prize_wheel.glb"},
	{"id": &"trixie", "name": "Trixie's Contract", "cost": 20000, "kind": Kind.PONY,
		"pony": &"trixie", "plinth": true},
]

## The one-offs she has bought, by id (a story var, so it saves).
const VAR := "prizes"
## The cycle a bought charm works on (-1, or a spent one in the past, for none).
const CHARM_VAR := "lucky_charm_day"

## Why a purchase is refused, "" when it is not.
const OWNED := "owned"
const SHORT := "short"
const CHARM_WAITING := "charm_waiting"
const UNKNOWN := "unknown"


static func find(id: StringName) -> Dictionary:
	for p: Dictionary in PRIZES:
		if p.id == id:
			return p
	return {}


static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for p: Dictionary in PRIZES:
		out.append(p.id)
	return out


static func is_one_off(id: StringName) -> bool:
	var p := find(id)
	return not p.is_empty() and int(p.kind) != Kind.CHARM


## Whether she owns one-off `id`.
static func owns(story: Story, id: StringName) -> bool:
	return story != null and String(id) in (story.get_var(VAR, []) as Array)


## A charm bought and not yet spent: it works on a day at or after `today`.
static func charm_waiting(story: Story, today: int) -> bool:
	return story != null and int(story.get_var(CHARM_VAR, -1)) >= today


## The day the waiting charm works on, or -1.
static func charm_day(story: Story) -> int:
	return int(story.get_var(CHARM_VAR, -1)) if story != null else -1


## How many extra sightings the charm gives on cycle `cycle` (0 or 1).
static func extra_sightings(story: Story, cycle: int) -> int:
	return 1 if story != null and int(story.get_var(CHARM_VAR, -1)) == cycle else 0


## "" when she may buy `id` with `bits` on day `today`, else why not.
static func refusal(story: Story, id: StringName, bits: int, today: int) -> String:
	var p := find(id)
	if p.is_empty():
		return UNKNOWN
	if is_one_off(id) and owns(story, id):
		return OWNED
	if int(p.kind) == Kind.CHARM and charm_waiting(story, today):
		return CHARM_WAITING
	if bits < int(p.cost):
		return SHORT
	return ""


## Write the purchase down (after the bits have gone): a one-off joins the owned list, a charm
## is set for tomorrow.
static func record(story: Story, id: StringName, today: int) -> void:
	if story == null or find(id).is_empty():
		return
	if is_one_off(id):
		var list: Array = (story.get_var(VAR, []) as Array).duplicate()
		if not (String(id) in list):
			list.append(String(id))
		story.set_var(VAR, list)
	else:
		story.set_var(CHARM_VAR, today + 1)
