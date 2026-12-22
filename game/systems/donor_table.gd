class_name DonorTable
extends Resource
## The pony models a generated pony can be built from: the 38 SFM ReVAmped bodies, which
## share one skeleton and one body template (AUDIT.md section 5). Written by
## tools/make_donors.py from the converted .glb files; never edited by hand.
##
## Each row: `id` (the .glb basename), `race` (earth, pegasus, unicorn: what the model
## natively has), `mane`/`mane2`/`tail` (material names per color role), `hide` (canon
## signature accessories, never shown), `eye_from` (borrow another donor's eye texture),
## `foal` (foal-proportioned body).

const PATH := "res://data/donors.tres"
const MODEL_DIR := "res://assets/converted/ponies/"

@export var donors: Array[Dictionary] = []

static var _cached: DonorTable


static func load_table() -> DonorTable:
	if _cached == null:
		var res: Resource = load(PATH)
		_cached = res as DonorTable if res is DonorTable else DonorTable.new()
	return _cached


func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for d: Dictionary in donors:
		out.append(StringName(d.get("id", "")))
	return out


func find(id: StringName) -> Dictionary:
	for d: Dictionary in donors:
		if StringName(d.get("id", "")) == id:
			return d
	return {}


## Donors that can wear `race`: any donor makes an earth pony (horn and wings hidden);
## unicorns and pegasi need a donor that natively has the part.
## P9 item 51: bodies that are not whole once their canon signature is hidden. Kerfuffle's
## prosthetic hind leg is part of her "clothes" surface, which `hide` takes away, so a pony
## built on her (the owner's pegasus) stood on three legs, the near hind cut off at the thigh.
## Kept in the table (her own canon model still loads) but never worn as a body.
##
## THE LIST KEEPS HER PLACE (Lane A review, 2026-11-11): taking her out of for_race() shifted
## every index after her, so saved player looks and every seeded Drifter on that list would
## have changed body. for_race() is unchanged; whole() swaps her for the next body at the
## point a body is chosen.
const NOT_WHOLE: Array[StringName] = [&"kerfuffle"]


## `id`, or if it is NOT_WHOLE the next whole body after it in `pool` (wrapping).
static func whole(id: StringName, pool: Array[StringName]) -> StringName:
	if not (id in NOT_WHOLE) or pool.is_empty():
		return id
	var i := pool.find(id)
	for k in range(1, pool.size() + 1):
		var c: StringName = pool[(i + k) % pool.size()]
		if not (c in NOT_WHOLE):
			return c
	return id


func for_race(race: StringName, foal: bool = false) -> Array[StringName]:
	var out: Array[StringName] = []
	for d: Dictionary in donors:
		if bool(d.get("foal", false)) != foal:
			continue
		if race == &"earth" or StringName(d.get("race", "")) == race:
			out.append(StringName(d.get("id", "")))
	return out


## HAIR WITHOUT A BODY (N2): the Mane Six's own manes and tails, refitted to the donor rig by
## tools/hair/build_hair.py. Never in `donors`, so no pony is ever built on one and every saved
## or seeded index into that list keeps its place. All five name their materials alike; the
## streaked ones have locks (Applejack, her hair ties) in the second mane color, tail included.
const HAIR_DIR := "res://assets/models/hair/"
const HAIR_ONLY: Array[StringName] = [&"twilight", &"rainbowdash", &"fluttershy", &"rarity",
	&"applejack"]
const HAIR_STREAKED: Array[StringName] = [&"twilight", &"rainbowdash", &"applejack"]


## The row for a grafted part's donor: a body's, or a hair-only one's. {} if there is none.
func part_row(id: StringName) -> Dictionary:
	if id in HAIR_ONLY:
		return {"id": id, "mane": PackedStringArray(["mane"]), "tail": PackedStringArray(["tail"]),
			"mane2": PackedStringArray(["mane2", "tail2"] if id in HAIR_STREAKED else [])}
	return find(id)


## The file a part comes from.
static func part_path(id: StringName) -> String:
	return HAIR_DIR + String(id) + ".glb" if id in HAIR_ONLY else model_path(id)


static func model_path(id: StringName) -> String:
	return MODEL_DIR + String(id) + ".glb"
