class_name PonyYield
extends RefCounted
## HOW MUCH COLOUR SHE WOULD MAKE (OVERHAUL M3, docs/ECONOMY.md rule 3). The Factory's daily
## Requisition is counted in Yield, and the most colourful ponies are the ones you love:
##
##   Yield = base (by rarity; a Bloomed Drifter 4) x (1 + LEVEL_MULT x level) x bond
##   a blank (unBloomed) Drifter yields BLANK.
##
## Numbers proven in tools/econ_sim_v2.py (RULES yield_base, level_mult, bond_max).

const BLANK := 1.0
const DRIFTER := 4.0
## By PonyData.Rarity: common, uncommon, rare, legendary.
const BY_RARITY: Array[float] = [6.0, 10.0, 18.0, 40.0]
const LEVEL_MULT := 0.6
const MAX_LEVEL := 5
const BOND_STEP := 0.15
const BOND_MAX := 2.0
## A pony grows overnight only if she was fed: hunger below this (0 full, 1 starving).
const FED_HUNGER := 0.75
## What a pony not yet kept a night is worth to the Requisition, as a share of her colour.
const FRESH_SHARE := 0.5


static func base_of(inst: PonyInstance) -> float:
	if inst == null:
		return 0.0
	if inst.is_stock():
		return DRIFTER if inst.is_marked() else BLANK
	var data: PonyData = inst.data()
	var r: int = data.rarity if data != null else 0
	return BY_RARITY[clampi(r, 0, BY_RARITY.size() - 1)]


static func of(inst: PonyInstance) -> float:
	if inst == null:
		return 0.0
	if inst.is_stock() and not inst.is_marked():
		return BLANK
	var y := base_of(inst) * (1.0 + LEVEL_MULT * inst.level) * inst.bond
	# NEW ARRIVALS GIVE HALF (OVERHAUL M3, optimizer_7: days 2-4 were met in minutes by catching
	# named ponies and handing them straight over). The Factory wants ponies who have settled:
	# a pony not yet kept a night (level 0) counts for FRESH_SHARE of her colour.
	if inst.level <= 0:
		y *= FRESH_SHARE
	return y


## Whole points, as the Depot shows them.
static func points(inst: PonyInstance) -> int:
	return int(round(of(inst)))


## What she will be worth once she has slept here a night, fed; 0 if she has already (owner 2026-12-24: "why is
## scootaloo only worth 5 color": nothing said that a pony just come counts for half).
static func rested_points(inst: PonyInstance) -> int:
	if inst == null or inst.level > 0 or inst.is_stock() and not inst.is_marked():
		return 0
	return int(round(base_of(inst) * (1.0 + LEVEL_MULT) * minf(inst.bond + BOND_STEP, BOND_MAX)))


## One night kept: fed ponies level up and bond. Returns whether she grew.
static func grow_overnight(inst: PonyInstance) -> bool:
	if inst == null or inst.hunger >= FED_HUNGER:
		return false
	inst.level = mini(inst.level + 1, MAX_LEVEL)
	inst.bond = minf(inst.bond + BOND_STEP, BOND_MAX)
	return true


# --- KNACKS (OVERHAUL M5, docs/DEPTH.md): a pony kept KNACK_LEVEL fed nights gains her race's.
const KNACK_LEVEL := 3
const GREEN_HOOF := &"green_hoof"
const CLOUD_CATCHER := &"cloud_catcher"
const SPARK := &"spark"
const KNACK_BY_RACE := {&"earth": GREEN_HOOF, &"pegasus": CLOUD_CATCHER, &"unicorn": SPARK}
## Green Hoof: her hunger rises at this share of the usual rate.
const GREEN_HOOF_HUNGER := 0.6
## Cloud Catcher: every this-many gems, one comes as two.
const CLOUD_CATCHER_EVERY := 4


static func knack(inst: PonyInstance) -> StringName:
	if inst == null or inst.level < KNACK_LEVEL:
		return &""
	return KNACK_BY_RACE.get(PonyTraits.race_of(inst), &"")
