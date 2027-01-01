extends GutTest
## D2 (owner playtest 2026-12-20): "the first couple things should be a little more handheld,
## and then it's free explore". After the Mayor's welcome the friends loop's first steps are the
## tour (systems/tour.gd): pens, Sunny Acres, the Market, each with the compass on it, then the
## first pony; the first pony placed ends it and the loop runs free.

const ObjectiveScript := preload("res://systems/objective.gd")
const GuideScript := preload("res://systems/guide.gd")
const TourScript := preload("res://systems/tour.gd")


func _state(flags: Array, extra := {}) -> Dictionary:
	var s := {"chapter": 0, "path": "", "flags": flags, "friends": true, "bag": 0, "penned": 0,
		"pens": 1, "bits": 0, "permit_cost": 0, "deliveries": 0}
	s.merge(extra, true)
	return s


func test_the_places_come_one_at_a_time_in_order() -> void:
	var f := ["has_scoop", TourScript.ON]
	var o := ObjectiveScript.current(_state(f))
	assert_eq(o.get("id"), &"tour_pens")
	assert_eq(o.get("goal"), &"pens")
	f.append("tour_pens")
	o = ObjectiveScript.current(_state(f))
	assert_eq(o.get("id"), &"tour_depot")
	assert_eq(o.get("goal"), &"depot")
	f.append("tour_depot")
	o = ObjectiveScript.current(_state(f))
	assert_eq(o.get("id"), &"tour_market")
	assert_eq(o.get("goal"), &"market")
	f.append("tour_market")
	o = ObjectiveScript.current(_state(f))
	assert_eq(o.get("id"), &"find", "then the first pony, the friends loop's own step")


func test_no_tour_without_the_intro_or_after_it_is_done() -> void:
	assert_eq(ObjectiveScript.current(_state(["has_scoop"])).get("id"), &"find", "an old save: no tour")
	assert_eq(ObjectiveScript.current(_state(["has_scoop", TourScript.ON, TourScript.DONE])).get("id"),
		&"find", "free roam once done")
	assert_false(TourScript.active([TourScript.ON, TourScript.DONE]))
	assert_true(TourScript.active([TourScript.ON]))


func test_the_first_placing_ends_it() -> void:
	assert_false(TourScript.finished_by(0))
	assert_true(TourScript.finished_by(1))


## The compass goes where the tour is, even with mail or news waiting.
func test_the_compass_follows_the_tour() -> void:
	var s := {"has_scoop": true, "mail": true, "news": true, "objective_goal": &"depot", "tour": true}
	assert_eq(GuideScript.pick(s), &"depot")
	s["tour"] = false
	assert_ne(GuideScript.pick(s), &"depot", "outside the tour the mail and news come first as before")


## Few words: a card under eight words, Tumble's lines short and dash-free.
func test_the_words_are_few() -> void:
	for st: Dictionary in TourScript.STEPS:
		assert_lt(String(st["words"]).split(" ").size(), 8, String(st["words"]))
		for k: String in ["go", "beat"]:
			var w := String(st[k])
			assert_lte(w.split(" ").size(), 10, w)
			assert_false(w.contains("—"), "no em dash: " + w)


## C2 (owner playtest 2026-12-20): the old sky landing played instead of the wall smash. In
## the valley sky_events never drops Derpy; the Market plays the wall smash, but not on
## the tour itself (N10, 2026-12-21: "happened really early"): after it.
func test_no_sky_landing_in_the_valley() -> void:
	var sky := preload("res://world/sky_events.gd")
	assert_false(sky.derpy_allowed(false, true), "never in the valley")
	assert_true(sky.derpy_allowed(false, false), "the old map keeps it")
	assert_false(sky.derpy_allowed(true, false))
	var src := FileAccess.get_file_as_string("res://world/ranch.gd")
	assert_false(src.contains("_tour_derpy"), "the tour's Market stop does not play Derpy")
	assert_true(src.contains("not _game_state.story.has_flag(TourScript.DONE)"), "she waits for the tour to end")


func test_the_tour_is_over_on_day_three_for_whoever_kept_her() -> void:
	var f := [TourScript.ON, "tour_pens", "tour_depot"]
	assert_false(TourScript.over_by_itself(f, 0, 3), "one place is still to be seen")
	f.append("tour_market")
	assert_false(TourScript.over_by_itself(f, 0, 1))
	assert_true(TourScript.over_by_itself(f, 0, 2))
	assert_false(TourScript.over_by_itself(f, 1, 2), "sent: Tumble says so herself")


## Running after a pony through the market in the middle of her game set off Tumble's look at it (the soak bots, 2026-12-31).
func test_a_stop_waits_for_the_game_you_are_in() -> void:
	var src := FileAccess.get_file_as_string("res://world/ranch.gd")
	var tick := src.substr(src.find("func _tour_tick"), src.find("func _tour_beat") - src.find("func _tour_tick"))
	assert_true(tick.find("at_a_game()") > 0 and tick.find("at_a_game()") < tick.find("_tour_beat("))
