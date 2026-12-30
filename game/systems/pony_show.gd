class_name PonyShow
extends RefCounted
## THE DAILY PONY SHOW (OVERHAUL M5, docs/DEPTH.md "Daytime with full pens and no money"), as
## arithmetic: today's category, what each of her ponies scores in it, the three town rivals'
## scores, where she places, and what that place pays. The stand in town (ranch.gd) and the
## menu (game/ui/show_menu.gd) only show and settle what this file decides.
##
## ONE SCALE FOR ALL THREE CATEGORIES, so the rivals can be one number a day:
##   Coat   = 40 + 10 x level             (a blank Drifter cannot enter: no coat to show)
##   Spirit = 10 + 40 x happiness + 10 x level
##   Speed  = 10 x RaceCard.rating + 10 x level   (the rating already adds level form)
## CARE IS THE COMMON TERM (10 a level), which is the point of the show: the economy rewards
## keeping ponies, and the show is a daily thing a kept pony can win.
##
## THE RIVALS RISE WITH THE DAY: the best rival scores RIVAL_BASE + RIVAL_STEP x (day - 1), the
## other two RIVAL_GAP and twice it below. Day 1 (28) is won by a fresh Bloom (Coat 40) or a
## contented fresh pony (Spirit 42 at happiness 0.8); Day 6 (63) wants a pony kept three
## nights (Coat 70). Ties go to her.
##
## Static only. Preload by path.

const RaceCardScript := preload("res://systems/race_card.gd")
const PonyYieldScript := preload("res://systems/pony_yield.gd")

enum Category { COAT, SPIRIT, SPEED }

const CATEGORY_NAMES: Array[String] = ["Coat", "Spirit", "Speed"]
## The icon each category wears (game/assets/ui/icons/).
const CATEGORY_ICONS: Array[String] = ["drifter_bloom", "suit_hearts", "gallop_shoes"]
## What the judge looks at, in three words or fewer.
const CATEGORY_HINTS: Array[String] = ["Bloomed or named", "Happy and kept", "Fast and kept"]

const CARE_PER_LEVEL := 10
const COAT_BASE := 40
const SPIRIT_BASE := 10
const SPIRIT_PER_HAPPY := 40
const SPEED_PER_RATING := 10.0

const RIVAL_BASE := 28
const RIVAL_STEP := 7
const RIVAL_GAP := 6
## The rivals are at their best on this day, and so is the purse. The best coat there is (kept five nights) scores 90;
## the rivals rose 7 a day for ever, so from Day 10 nopony could win a Coat day and from Day 13 none could even place.
const RIVALS_PEAK := 9

## 1st pays PURSE_BASE + PURSE_PER_DAY x day; 2nd half of it, 3rd a quarter.
const PURSE_BASE := 40
const PURSE_PER_DAY := 20
## A placed pony's lasting bond bump, by place (1st, 2nd, 3rd), capped at PonyYield.BOND_MAX.
const BOND_BUMP: Array[float] = [0.05, 0.03, 0.02]

## Fourth is unplaced.
const UNPLACED := 4

## The town's entrants. A fresh three every day, and nopony asks after yesterday's.
const RIVAL_NAMES: Array[String] = ["Sugar Plum", "Daisy Chain", "Tiddlywink", "Button Nose",
	"Peach Fizz", "Dewdrop", "Clementine", "Marzipan", "Bluebell", "Cocoa Puff", "Pebble",
	"Honeysuckle", "Sprinkles", "Toffee", "Lark", "Gumdrop", "Parsnip", "Moonbeam", "Wren",
	"Juniper", "Fiddlesticks"]


## Today's category: Coat on Day 1, then Spirit, then Speed, round again.
static func category_for(day: int) -> int:
	return posmod(maxi(day, 1) - 1, 3)


static func category_name(category: int) -> String:
	return CATEGORY_NAMES[clampi(category, 0, 2)]


## Can she enter today's category at all? Only Coat refuses anypony: a blank Drifter.
static func eligible(inst: PonyInstance, category: int) -> bool:
	if inst == null:
		return false
	if category == Category.COAT:
		return not inst.is_stock() or inst.is_marked()
	return true


## Her score in `category`, or 0 when she cannot enter it.
static func score(inst: PonyInstance, category: int) -> int:
	if not eligible(inst, category):
		return 0
	var care: int = CARE_PER_LEVEL * inst.level
	match category:
		Category.COAT:
			return COAT_BASE + care
		Category.SPIRIT:
			return SPIRIT_BASE + int(round(SPIRIT_PER_HAPPY * clampf(inst.happiness, 0.0, 1.0))) + care
		Category.SPEED:
			var e: Dictionary = RaceCardScript.entrant_from(inst)
			var r: float = RaceCardScript.rating(float(e["speed"]), float(e["stamina"]),
				float(e["spirit"]), float(e["happiness"]))
			return int(round(SPEED_PER_RATING * r)) + care
	return 0


## The three rivals' scores for `day`, best first.
static func rival_scores(day: int) -> Array[int]:
	var top: int = RIVAL_BASE + RIVAL_STEP * (clampi(day, 1, RIVALS_PEAK) - 1)
	return [top, top - RIVAL_GAP, top - 2 * RIVAL_GAP]


## The three rivals' names for `day`: three in a row off the list, never yesterday's.
static func rival_names(day: int) -> Array[String]:
	var out: Array[String] = []
	var n := RIVAL_NAMES.size()
	for i in 3:
		out.append(RIVAL_NAMES[posmod((maxi(day, 1) - 1) * 3 + i, n)])
	return out


## Where `points` places against `day`'s rivals: 1, 2, 3, or UNPLACED. Ties go to her; a pony
## who cannot enter (0 points) places nowhere.
static func place_for(points: int, day: int) -> int:
	if points <= 0:
		return UNPLACED
	var above := 0
	for r: int in rival_scores(day):
		if r > points:
			above += 1
	return mini(above + 1, UNPLACED)


## What `place` pays on `day`, in bits.
static func purse(place: int, day: int) -> int:
	var first: int = PURSE_BASE + PURSE_PER_DAY * clampi(day, 1, RIVALS_PEAK)
	match place:
		1:
			return first
		2:
			return first / 2
		3:
			return first / 4
	return 0


## The bond a placed pony gains (before the cap).
static func bond_bump(place: int) -> float:
	return BOND_BUMP[place - 1] if place >= 1 and place <= 3 else 0.0


## Apply the bump to her, capped by PonyYield.BOND_MAX. Returns what she actually gained.
static func apply_bond(inst: PonyInstance, place: int) -> float:
	if inst == null:
		return 0.0
	var before: float = inst.bond
	inst.bond = minf(inst.bond + bond_bump(place), PonyYieldScript.BOND_MAX)
	return inst.bond - before


## "1st", "2nd", "3rd", or "" for unplaced.
static func place_word(place: int) -> String:
	match place:
		1:
			return "1st"
		2:
			return "2nd"
		3:
			return "3rd"
	return ""


## The whole day's result for one entrant, settled but not applied: {"day", "category",
## "score", "place", "purse", "rivals": [{"name", "score"}]}.
static func judge(inst: PonyInstance, day: int) -> Dictionary:
	var category := category_for(day)
	var points := score(inst, category)
	var place := place_for(points, day)
	var rivals: Array[Dictionary] = []
	var names := rival_names(day)
	var scores := rival_scores(day)
	for i in 3:
		rivals.append({"name": names[i], "score": scores[i]})
	return {"day": day, "category": category, "score": points, "place": place,
		"purse": purse(place, day), "rivals": rivals}
