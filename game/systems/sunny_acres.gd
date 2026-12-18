class_name SunnyAcres
extends RefCounted
## ACT ONE'S DEPOT: SUNNY ACRES HOMES (docs/CORE_LOOP.md, "The Depot arc"; Phase 3). On Days 1
## and 2 the Depot is a bright little station that finds lost ponies a family. No debt, no
## quota, no "Requisition", no "shipment", no "Collectors", no "Factory" reaches the screen;
## the money is a thank-you gift. The ledger still keeps the debt underneath (the save has it)
## so Day 3 can reveal it. Pure and static: every Act One string and rule lives here, so the
## ranch, the HUD and the counter ask one place.

## The last day cycle of Act One (Day 1 is cycle 0, Day 2 is cycle 1).
const LAST_CYCLE := 1

## What the building, its sign and its counter are called in Act One.
const NAME := "Sunny Acres Homes"
const SHORT_NAME := "Sunny Acres"

## THE FAMILIES (warm, made-up Ponyville surnames; none of the show's own families, so a canon
## pony is never "adopted" by the Apples). One is drawn per placed pony by her uid, so the same
## pony always went to the same family, in every save and on every machine.
const FAMILIES: Array[String] = [
	"the Honeycombs", "the Buttercups", "the Meadowbrooks", "the Cloverfields",
	"the Puddingtons", "the Sweetwaters", "the Haylofts", "the Daisydales",
	"the Thistledowns", "the Sugarbakers", "the Willowbys", "the Marmalades",
	"the Tulipsons", "the Peppermints", "the Bramblings", "the Sunbonnets",
]

## THE FAMILY YARD (Day 2: the first pony you placed, happy in her new home). Written in the
## OLD map's frame and moved with the homestead by RnlLayout.home(), like every homestead spot.
## On the old map: the grass east of the road from the plaza down to the town street, just
## north of the first town house's own yard (playtest/2026-12-15/sunny r3old top-down; at z 24
## its picket ring touched that house's fence, r7old).
const YARD_AT := Vector3(9.5, 0.0, 20.5)
## In the RnL valley: beside the town houses at the plaza's north-west corner, where the dirt
## road from the ranch comes into town, so she is seen on the way in (gate toward the road).
const YARD_AT_VALLEY := Vector3(-33.0, 0.0, -30.0)
## Which way the yard's gate faces (toward the road).
const YARD_FACING := Vector3(-1.0, 0.0, 0.0)
## How far she wanders in her yard.
const YARD_ROAM := 1.6
## The yard's picket ring, in metres across.
const YARD_SIZE := 6.0


## True on Days 1 and 2. A negative cycle (no clock yet) counts as Day 1.
static func is_act_one(cycle: int) -> bool:
	return cycle <= LAST_CYCLE


static func yard_spot() -> Vector3:
	if RnlLayout.active:
		return YARD_AT_VALLEY
	return RnlLayout.home(YARD_AT)


## The family a pony with `uid` went to: stable per uid.
static func family_for(uid: String) -> String:
	if uid.is_empty():
		return FAMILIES[0]
	return FAMILIES[posmod(hash(uid), FAMILIES.size())]


## "The Honeycombs", capitalised for the front of a line or a tag.
static func family_title(uid: String) -> String:
	var f := family_for(uid)
	return f.substr(0, 1).to_upper() + f.substr(1)


## The toast after a placement batch: one family's thanks, or several.
static func gift_toast(count: int, gift: int, family: String) -> String:
	if count <= 1:
		return "A thank-you gift from %s: +%d bits." % [family, gift]
	return "%d ponies found homes. Thank-you gifts: +%d bits." % [count, gift]


## Should the yard pony stand in her yard on `cycle`? From the dawn after she was placed, and
## at once if she was placed on Day 2, but only in Act One (Act Two's empty yard is Phase 5's).
## Day 3 on (Act One over): the yard still stands, and nopony is in it.
static func yard_empty(cycle: int, placed_cycle: int) -> bool:
	return placed_cycle >= 0 and placed_cycle < cycle and not is_act_one(cycle)


static func yard_shows(cycle: int, placed_cycle: int) -> bool:
	if placed_cycle < 0 or not is_act_one(cycle):
		return false
	return cycle > placed_cycle or placed_cycle >= LAST_CYCLE
