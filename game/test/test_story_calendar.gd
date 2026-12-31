extends GutTest
## One new thing a day (systems/story_calendar.gd).

const Cal := preload("res://systems/story_calendar.gd")
const Turns := preload("res://world/kept_turns.gd")

var yes := func(_id: StringName) -> bool: return true
var no := func(_id: StringName) -> bool: return false


func _finish(st: Story, id: StringName) -> void:
	st.set_flag(Cal.of(id).done)


func test_a_story_a_day_and_the_places_in_a_line_of_their_own() -> void:
	var st := Story.new()
	var got: Array[StringName] = []
	var opened := {}
	for day in 22:
		for place in [false, true]:
			var ask := func() -> StringName: return Cal.new_place(st, day, yes, no) if place else Cal.new_day(st, day, yes, no)
			var id: StringName = ask.call()
			assert_eq(ask.call(), &"", "once a day")
			if id == &"":
				continue
			got.append(id)
			opened[id] = day
			assert_eq(day, int(Cal.of(id).day), String(id))
			assert_eq(Cal.of(id).has("place"), place)
			_finish(st, id)
	assert_eq(got.size(), Cal.ORDER.size(), "each has its morning")
	assert_eq(got[0], &"strays")
	assert_eq(got[-1], &"magic_duel")
	# "i really wanna get new areas ... so it feels bigger" (owner 2026-12-27): from Day 2, and never long to the next.
	var days: Array = Cal.ORDER.filter(func(s: Dictionary) -> bool: return s.has("place")).map(func(s: Dictionary) -> int: return int(s.day))
	assert_eq(days[0], 1)
	assert_gte(days.filter(func(d: int) -> bool: return d < 7).size(), 4, "four of them in the first week")


func test_no_new_one_while_three_lie_about_nor_a_place_while_two_do() -> void:
	var st := Story.new()
	for day in 12:
		Cal.new_day(st, day, yes, no)
	assert_eq(Cal.unfinished(st, no), [&"strays", &"vanishing_cabinet", &"want_it"] as Array[StringName], "the oldest first")
	assert_eq(Cal.new_place(st, 11, yes, no), &"tide_beach", "stories lying about hold no place up")
	_finish(st, &"want_it")
	assert_eq(Cal.new_day(st, 12, yes, no), &"rainbow_run")
	assert_eq(Cal.new_day(st, 13, yes, no), &"")
	assert_eq(Cal.new_place(st, 12, yes, no), &"appleloosa")
	assert_eq(Cal.new_place(st, 13, yes, no), &"", "two wait")
	_finish(st, &"tide_beach")
	_finish(st, &"strays")
	assert_eq(Cal.new_place(st, 14, yes, no), &"deep_everfree")


func test_what_has_begun_stays_and_what_can_not_be_finished_holds_nothing_up() -> void:
	var st := Story.new()
	st.set_flag("apple_met")
	assert_true(Cal.is_open(st, &"appleloosa"), "a save from before")
	assert_false(Cal.is_open(st, &"rainbow_run"))
	assert_true(Cal.is_open(st, &"late_cart"), "not one of these")
	st = Story.new()
	_after_cabinet(st)


func _after_cabinet(st: Story) -> void:
	var gone := func(id: StringName) -> bool: return id == &"vanishing_cabinet"
	st.set_flag("stray_down")
	assert_eq(Cal.new_day(st, 5, yes, gone), &"want_it", "Trixie went up: hers is no morning")
	assert_false(Cal.unfinished(st, gone).has(&"vanishing_cabinet"))


func test_somepony_you_have_not_met_does_not_take_the_morning() -> void:
	var st := Story.new()
	assert_eq(Cal.new_day(st, 5, func(id: StringName) -> bool: return id == &"recital", no), &"recital")


func test_met_at_noon_begins_that_day_and_still_only_one() -> void:
	var st := Story.new()
	assert_eq(Cal.new_day(st, 1, no, no), &"", "you know nopony yet")
	assert_eq(Cal.new_day(st, 1, yes, no), &"strays")
	st.set_flag("stray_down")
	assert_eq(Cal.new_day(st, 1, yes, no), &"")


func test_two_new_things_are_enough_for_a_day() -> void:
	var st := Story.new()
	st.set_var(Cal.key(&"recital"), 6)
	assert_true(Turns.may(st, "tail", 6))
	st.set_var("tail_n", 1)
	st.set_var("tail_day", 6)
	assert_false(Turns.may(st, "show", 6), "not a third")
	assert_true(Turns.may(st, "tail", 6), "one begun goes on")
	assert_true(Turns.may(st, "show", 7))


func test_the_cards_are_short() -> void:
	for s in Cal.ORDER:
		assert_lte(String(s.card).length(), 26, String(s.id))


## The order v0.1.11 shipped with, before the doll, the see-saw and Las Pegasus moved everything after them on (2026-12-25).
const OLD := [&"strays", &"vanishing_cabinet", &"recital", &"tide_beach", &"mail_round", &"deep_everfree", &"spike_hoard",
	&"appleloosa", &"rainbow_run", &"crystal_caves", &"ursa_night", &"cloudsdale", &"swarm_day", &"canterlot", &"hurricane",
	&"rainboom_day", &"pinkie_day", &"cider_race"]


func test_a_game_begun_on_the_old_calendar_gets_the_rest_and_the_new_ones_once_each() -> void:
	for upto in range(1, 20):
		var st := Story.new()
		for i in mini(upto, OLD.size()):
			st.set_var(Cal.key(OLD[i]), i + 1)
			st.set_flag(Cal.of(OLD[i]).begun[0])
			_finish(st, OLD[i])
		st.set_var("cal_day", upto)
		var got: Array[StringName] = []
		for day in range(upto + 1, upto + 40):
			for id: StringName in [Cal.new_day(st, day, yes, no), Cal.new_place(st, day, yes, no)]:
				if id == &"":
					continue
				assert_false(got.has(id) or OLD.slice(0, upto).has(id), "%s twice, saved on day %d" % [id, upto])
				got.append(id)
				_finish(st, id)
		assert_eq(got.size(), Cal.ORDER.size() - mini(upto, OLD.size()), "saved on day %d: all the rest comes" % upto)
		assert_true(got.has(&"want_it") and got.has(&"see_saw") and got.has(&"las_pegasus"), "and the new ones, saved on day %d" % upto)
