extends GutTest
## OVERHAUL M5: the daily Pony Show's arithmetic (game/systems/pony_show.gd).

const PonyShowScript := preload("res://systems/pony_show.gd")


func _drifter(marked: bool, level := 0, happiness := 0.8) -> PonyInstance:
	var p := PonyInstance.new()
	p.data_id = &"drifter"
	p.stock = {"v": PonyLook.VERSION, "coat": 0}
	if marked:
		p.stock["mark"] = {"shape": 0}
	p.level = level
	p.happiness = happiness
	return p


func test_category_rotates_coat_spirit_speed() -> void:
	var want := [PonyShow.Category.COAT, PonyShow.Category.SPIRIT, PonyShow.Category.SPEED,
		PonyShow.Category.COAT, PonyShow.Category.SPIRIT, PonyShow.Category.SPEED,
		PonyShow.Category.COAT]
	for d in 7:
		assert_eq(PonyShowScript.category_for(d + 1), want[d], "day %d" % (d + 1))
	assert_eq(PonyShowScript.category_for(0), PonyShow.Category.COAT, "a day before Day 1 is Day 1")


func test_a_blank_drifter_cannot_show_her_coat() -> void:
	var blank := _drifter(false)
	assert_false(PonyShowScript.eligible(blank, PonyShow.Category.COAT))
	assert_eq(PonyShowScript.score(blank, PonyShow.Category.COAT), 0)
	assert_eq(PonyShowScript.place_for(0, 1), PonyShowScript.UNPLACED)
	assert_true(PonyShowScript.eligible(blank, PonyShow.Category.SPIRIT))
	assert_gt(PonyShowScript.score(blank, PonyShow.Category.SPIRIT), 0)


func test_care_raises_every_category() -> void:
	for cat in 3:
		var fresh := PonyShowScript.score(_drifter(true, 0), cat)
		var kept := PonyShowScript.score(_drifter(true, 3), cat)
		assert_gt(kept, fresh, "category %d" % cat)


func test_spirit_follows_happiness() -> void:
	assert_gt(PonyShowScript.score(_drifter(true, 0, 1.0), PonyShow.Category.SPIRIT),
		PonyShowScript.score(_drifter(true, 0, 0.2), PonyShow.Category.SPIRIT))


func test_day_one_is_won_by_a_fresh_bloom() -> void:
	var r: Dictionary = PonyShowScript.judge(_drifter(true, 0), 1)
	assert_eq(int(r["category"]), PonyShow.Category.COAT)
	assert_eq(int(r["place"]), 1)
	assert_eq(int(r["purse"]), 60)


func test_day_six_needs_a_pony_kept_for_days() -> void:
	# Day 6 is Speed. A fresh Drifter places nowhere; one kept three nights wins.
	assert_eq(PonyShowScript.category_for(6), PonyShow.Category.SPEED)
	assert_eq(int(PonyShowScript.judge(_drifter(true, 0), 6)["place"]), PonyShowScript.UNPLACED)
	assert_eq(int(PonyShowScript.judge(_drifter(true, 3, 0.9), 6)["place"]), 1)
	# And Day 7's Coat wants her kept three nights too.
	assert_eq(int(PonyShowScript.judge(_drifter(true, 1), 7)["place"]), PonyShowScript.UNPLACED)
	assert_eq(int(PonyShowScript.judge(_drifter(true, 2), 7)["place"]), 3)
	assert_eq(int(PonyShowScript.judge(_drifter(true, 3), 7)["place"]), 1)


func test_rivals_rise_with_the_day_and_are_new_each_day() -> void:
	var prev: Array[int] = PonyShowScript.rival_scores(1)
	assert_true(prev[0] > prev[1] and prev[1] > prev[2], "best first")
	for d in range(2, 9):
		var now: Array[int] = PonyShowScript.rival_scores(d)
		assert_gt(now[0], prev[0])
		prev = now
		for name: String in PonyShowScript.rival_names(d):
			assert_false(name in PonyShowScript.rival_names(d - 1), "%s twice in a row" % name)


## However late it is, a pony kept as well as can be wins, and one not kept does not.
func test_the_best_pony_can_always_win() -> void:
	for d in range(6, 61):
		assert_eq(int(PonyShowScript.judge(_drifter(true, PonyYield.MAX_LEVEL, 1.0), d)["place"]), 1, "day %d" % d)
		assert_gt(int(PonyShowScript.judge(_drifter(true, 0, 0.5), d)["place"]), 1, "day %d" % d)
	assert_eq(PonyShowScript.purse(1, 40), PonyShowScript.purse(1, PonyShowScript.RIVALS_PEAK), "it stops when they do")


func test_placing_and_ties() -> void:
	var r: Array[int] = PonyShowScript.rival_scores(2)
	assert_eq(PonyShowScript.place_for(r[0], 2), 1, "a tie goes to her")
	assert_eq(PonyShowScript.place_for(r[0] - 1, 2), 2)
	assert_eq(PonyShowScript.place_for(r[2], 2), 3, "ties the third rival, beaten by two")
	assert_eq(PonyShowScript.place_for(r[2] - 1, 2), 4)
	assert_eq(PonyShowScript.place_for(r[1] - 1, 2), 3)


func test_purse_first_half_quarter() -> void:
	assert_eq(PonyShowScript.purse(1, 3), 100)
	assert_eq(PonyShowScript.purse(2, 3), 50)
	assert_eq(PonyShowScript.purse(3, 3), 25)
	assert_eq(PonyShowScript.purse(4, 3), 0)


func test_bond_bump_is_small_and_capped() -> void:
	var p := _drifter(true)
	assert_almost_eq(PonyShowScript.apply_bond(p, 1), 0.05, 0.0001)
	assert_almost_eq(p.bond, 1.05, 0.0001)
	assert_eq(PonyShowScript.apply_bond(p, 4), 0.0, "unplaced: nothing")
	p.bond = PonyYield.BOND_MAX - 0.01
	PonyShowScript.apply_bond(p, 1)
	assert_almost_eq(p.bond, PonyYield.BOND_MAX, 0.0001, "capped")


func test_no_em_dashes_in_any_name() -> void:
	for s: String in PonyShowScript.CATEGORY_NAMES + PonyShowScript.CATEGORY_HINTS \
			+ PonyShowScript.RIVAL_NAMES:
		assert_false(s.contains("—") or s.contains("–"), s)
