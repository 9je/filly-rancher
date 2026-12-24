extends GutTest
## THE PENS AT NIGHT (world/night_pens.gd, night_heist.gd): who sees what, and who is in there.

const Pens := preload("res://world/night_pens.gd")
const Night := preload("res://world/night_heist.gd")


func test_a_guard_sees_ahead_and_not_behind() -> void:
	var at := Vector2(5, 10)
	assert_true(Pens.sees(at, Vector2(0, 1), Vector2(5, 14)))
	assert_false(Pens.sees(at, Vector2(0, -1), Vector2(5, 14)), "behind him")
	assert_false(Pens.sees(at, Vector2(0, 1), Vector2(5, 10 + Pens.SEES + 0.5)), "too far")
	assert_true(Pens.sees(at, Vector2(0, -1), Vector2(5.4, 10.4)), "you are standing on him")


func test_the_counters_hide_a_pony() -> void:
	assert_false(Pens.sees(Vector2(-5, 10), Vector2(1, 0), Vector2(0.9, 10)))
	assert_false(Pens.clear(Vector2(-4, 10), Vector2(4, 10)))
	assert_true(Pens.clear(Vector2(-4, 16.1), Vector2(4, 16.1)), "the way across between them")


func test_every_job_makes_it_lighter() -> void:
	var worst := Pens.guard_count({"party": 0, "hole": false})
	assert_eq(worst, 4)
	assert_eq(Pens.guard_count({"party": 3, "hole": true}), 2)
	assert_lte(Pens.guard_count({"party": 0, "hole": true}), worst)
	assert_eq(Pens.guard_count({"party": 0, "hole": false, "pack": true}), 3)
	assert_lte(worst, Pens.ROUNDS.size())


func test_no_round_goes_through_a_counter() -> void:
	for r: Dictionary in Pens.ROUNDS:
		var w: Array = r.way
		for i in w.size() - (0 if r.get("ring", false) else 1):
			assert_true(Pens.clear(w[i], w[(i + 1) % w.size()]), str(r))


func test_nopony_you_sent_or_own_is_in_there() -> void:
	var w := Night.who(["lyra"], ["bonbon"])
	assert_eq(w.size(), Night.MOST)
	assert_false(w.has(&"lyra"))
	assert_false(w.has(&"bonbon"))
	for id in Night.WHO:
		assert_true(ResourceLoader.exists("res://data/ponies/%s.tres" % id), id)


func test_everypony_has_a_place_to_sleep() -> void:
	var at := {}
	for i in Night.MOST:
		at[Night.bed(i)] = true
	assert_eq(at.size(), Night.MOST)
