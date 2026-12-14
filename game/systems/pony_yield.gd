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


## One night kept: fed ponies level up and bond. Returns whether she grew.
static func grow_overnight(inst: PonyInstance) -> bool:
	if inst == null or inst.hunger >= FED_HUNGER:
		return false
	inst.level = mini(inst.level + 1, MAX_LEVEL)
	inst.bond = minf(inst.bond + BOND_STEP, BOND_MAX)
	return true
