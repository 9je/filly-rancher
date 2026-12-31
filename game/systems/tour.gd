class_name Tour
extends RefCounted
## THE FIRST FEW STEPS ARE HANDHELD (owner playtest 2026-12-20, D2: "You start and you just
## kind of talk to ponies randomly ... the first couple things should be a little more
## handheld, and then it's free explore after that ... just to figure out where your main
## locations are"). After the Mayor's welcome (encounters/scenes/mayor_intro.gd) Tumble walks
## the new steward round the places that matter, one at a time, the compass on each:
##   1. your pens            2. Sunny Acres Homes (the Depot)            3. the Market
## then the first pony: find her, win her, walk her home, take her to Sunny Acres. Once one
## pony has been placed the tour is over and the friends loop (Objective._friends_loop) runs
## on its own: free roam.
##
## Each place has a line for when the step starts (Tumble's bark, pointing the way) and one
## for arriving (a three-second camera beat on the place, her line in the bottom bar).
## A pure table plus two lookups, so the order reads and tests in one place. The ranch keeps
## the story flags (tour_on from the intro, one per place, tour_done after the first placing).

const ON := "tour_on"
const DONE := "tour_done"
## The flag for "Tumble has pointed at the first pony" (the bark once, near her).
const PONY_SEEN := "tour_pony"

const STEPS: Array[Dictionary] = [
	{"id": &"tour_pens", "flag": "tour_pens", "goal": &"pens", "icon": PlaceSign.Icon.FENCE,
		"words": "See your pens", "go": "Pens first! Follow me!",
		"beat": "Your pens! Ponies stay here till they find a home."},
	{"id": &"tour_depot", "flag": "tour_depot", "goal": &"depot", "icon": PlaceSign.Icon.HOUSE,
		"words": "Visit Sunny Acres Homes", "go": "Now Sunny Acres!",
		"beat": "Sunny Acres Homes! Every pony gets a family."},
	{"id": &"tour_market", "flag": "tour_market", "goal": &"market", "icon": PlaceSign.Icon.COIN,
		"words": "Visit the Market", "go": "The Market's this way!",
		"beat": "The Market! Bits buy treats and bigger pens."},
]
## After the places: Tumble's lines for the first pony.
const FIND_GO := "Let's find you a pony!"
const FIND_NEAR := "Ooh, her! Watch what she does!"
const FINISHED := "Look at her go! The valley's all yours."
## How close counts as arrived at a place (flat metres to its guide marker).
const ARRIVE_M := 9.0
## How close to the first pony Tumble points her out.
## (14 till 2026-12-26: told to watch from there, you stood and watched nothing. Her show begins at 7.)
const PONY_NEAR_M := 8.0


## True while the tour runs: started by the intro, not yet finished.
static func active(flags: Array) -> bool:
	return flags.has(ON) and not flags.has(DONE)


## The place step due now, or {} when every place has been visited (or no tour).
static func step(flags: Array) -> Dictionary:
	if not active(flags):
		return {}
	for s: Dictionary in STEPS:
		if not flags.has(String(s["flag"])):
			return s
	return {}


## The step with this objective id, or {}.
static func by_id(id: StringName) -> Dictionary:
	for s: Dictionary in STEPS:
		if StringName(s["id"]) == id:
			return s
	return {}


## It is also over on the morning of Day 3 for whoever has been to every place and kept her pony: until 2026-12-25 it
## never ended without sending somepony, and the trail said "Find her a home at Sunny Acres" for ever.
static func over_by_itself(flags: Array, deliveries: int, day: int) -> bool:
	return deliveries == 0 and day >= 2 and active(flags) and step(flags).is_empty()


## The tour ends once a pony has been placed (story deliveries).
static func finished_by(deliveries: int) -> bool:
	return deliveries >= 1
