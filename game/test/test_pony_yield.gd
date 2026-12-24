extends GutTest
## OVERHAUL M3: Yield = base x (1 + 0.6 level) x bond; ponies grow overnight when fed.


func _drifter(marked: bool) -> PonyInstance:
	var p := PonyInstance.new()
	p.data_id = &"drifter"
	p.stock = {"v": PonyLook.VERSION, "coat": 0}
	if marked:
		p.stock["mark"] = {"shape": 0}
	return p


func test_blank_drifter_yields_one() -> void:
	var p := _drifter(false)
	assert_eq(PonyYield.of(p), PonyYield.BLANK)
	p.level = 4
	assert_eq(PonyYield.of(p), PonyYield.BLANK, "a blank does not grow in Yield")


func test_bloomed_drifter_grows_with_level_and_bond() -> void:
	var p := _drifter(true)
	assert_true(p.is_marked())
	assert_almost_eq(PonyYield.of(p), 4.0 * PonyYield.FRESH_SHARE, 0.001, "fresh: half her colour")
	p.level = 2
	p.bond = 1.3
	assert_almost_eq(PonyYield.of(p), 4.0 * 2.2 * 1.3, 0.001)


func test_grow_overnight_only_when_fed() -> void:
	var p := _drifter(true)
	p.hunger = 0.9
	assert_false(PonyYield.grow_overnight(p))
	assert_eq(p.level, 0)
	p.hunger = 0.2
	assert_true(PonyYield.grow_overnight(p))
	assert_eq(p.level, 1)
	assert_almost_eq(p.bond, 1.15, 0.001)
	for i in 10:
		PonyYield.grow_overnight(p)
	assert_eq(p.level, PonyYield.MAX_LEVEL)
	assert_almost_eq(p.bond, PonyYield.BOND_MAX, 0.001)


func test_level_and_bond_survive_a_save() -> void:
	var p := _drifter(true)
	p.uid = &"u1"
	p.level = 3
	p.bond = 1.45
	var q := PonyInstance.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	assert_eq(q.level, 3)
	assert_almost_eq(q.bond, 1.45, 0.001)


## OVERHAUL M3 rule 2: a missed Requisition, and the Collectors take the most colourful first.
func test_collectors_take_the_highest_yield_until_the_shortfall_is_covered() -> void:
	var R := preload("res://world/ranch.gd")
	assert_eq(R.pick_owed([4.0, 30.0, 1.0, 12.0], 10.0), [1] as Array[int], "one loved pony covers it")
	assert_eq(R.pick_owed([4.0, 6.0, 1.0], 9.0), [1, 0] as Array[int], "best first, then the next")
	assert_eq(R.pick_owed([4.0], 50.0), [0] as Array[int], "all there is, when it is not enough")
	assert_eq(R.pick_owed([4.0, 6.0], 0.0), [] as Array[int], "nothing owed, nobody taken")


func test_the_depot_says_what_a_night_is_worth() -> void:
	var p := PonyInstance.new()
	p.data_id = &"scootaloo"
	var now := PonyYield.points(p)
	var then := PonyYield.rested_points(p)
	assert_eq(now, 9)
	assert_string_contains(DepotMenu.price_text({"colour": now, "rested": then, "credit": 10}), "%d after a night" % then)
	p.hunger = 0.0
	PonyYield.grow_overnight(p)
	assert_eq(PonyYield.points(p), then, "and that is what she is worth in the morning")
	assert_eq(PonyYield.rested_points(p), 0)
