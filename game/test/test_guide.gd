extends GutTest
## THE GUIDE (game/systems/guide.gd): the one place the game wants her to go next, and the
## trail of motes that leads there (game/world/guide_trail.gd). Owner playtest 2026-10-25:
## "idk what to do anymore", "cant find the market", "build area hard to find".

const GuideScript := preload("res://systems/guide.gd")
const TrailScript := preload("res://world/guide_trail.gd")


func _state(over: Dictionary = {}) -> Dictionary:
	var s := {
		"has_scoop": true, "mail": false, "news": false, "bag": 0, "bag_full": false,
		"pen_room": 0, "gems": 0, "tasks": [] as Array,
	}
	s.merge(over, true)
	return s


func _task(id: String, done := false) -> Dictionary:
	return {"id": id, "done": done, "paid": false}


func test_nothing_to_do_points_nowhere() -> void:
	assert_eq(GuideScript.pick(_state()), &"")


func test_before_the_scoop_only_somebody_with_news_is_pointed_at() -> void:
	assert_eq(GuideScript.pick(_state({"has_scoop": false})), &"")
	assert_eq(GuideScript.pick(_state({"has_scoop": false, "news": true})), &"talk")
	assert_eq(GuideScript.pick(_state({"has_scoop": false, "mail": true,
		"tasks": [_task("tutorial_catch")]})), &"", "no chores before she can do them")


func test_the_first_task_points_at_a_wild_pony() -> void:
	assert_eq(GuideScript.pick(_state({"tasks": [_task("tutorial_catch"), _task("tutorial_pen"),
		_task("tutorial_sell")]})), &"catch")


func test_a_pony_in_the_bag_and_room_in_a_pen_points_at_the_pens_while_she_is_learning() -> void:
	var tasks := [_task("tutorial_catch", true), _task("tutorial_pen")]
	assert_eq(GuideScript.pick(_state({"bag": 1, "pen_room": 3, "tasks": tasks})), &"pens")
	assert_eq(GuideScript.pick(_state({"bag": 1, "pen_room": 3})), &"",
		"after the lessons one pony in the bag is her business")


func test_a_full_bag_always_points_at_the_pens() -> void:
	assert_eq(GuideScript.pick(_state({"bag": 12, "bag_full": true, "news": true})), &"pens")


## THE FIRST CATCH FIRST (PS1, playtest 2026-11-05 item 16: "The start doesn't show where to
## go for a first catch"). In a real new game the welcome letter and four townsfolk's news are
## all waiting when she gets the Scoop, and the trail went to each of them before a pony
## (render, build/ps_evidence/item16/). Until her first catch, the trail goes to a pony.
func test_the_first_catch_beats_the_mail_and_the_news() -> void:
	var tasks := [_task("tutorial_catch"), _task("tutorial_pen"), _task("tutorial_sell")]
	assert_eq(GuideScript.pick(_state({"mail": true, "news": true, "tasks": tasks})), &"catch")


func test_mail_beats_news_and_news_beats_the_later_lessons() -> void:
	var tasks := [_task("tutorial_catch", true), _task("tutorial_pen")]
	assert_eq(GuideScript.pick(_state({"mail": true, "news": true, "tasks": tasks})), &"mail")
	assert_eq(GuideScript.pick(_state({"news": true, "tasks": tasks})), &"talk")


func test_the_first_pony_you_pen_is_seen_home_before_the_mail() -> void:
	var s := _state({"mail": true, "news": true, "objective_goal": &"depot", "friends": true, "sent_none": true})
	assert_eq(GuideScript.pick(s), &"depot", "a letter cut in between the pen and Sunny Acres, the one time the round is learned")
	s["sent_none"] = false
	assert_eq(GuideScript.pick(s), &"mail")


func test_gems_and_the_sell_lesson_point_at_the_market() -> void:
	var tasks := [_task("tutorial_catch", true), _task("tutorial_pen", true), _task("tutorial_sell")]
	assert_eq(GuideScript.pick(_state({"tasks": tasks})), &"catch",
		"no gems yet: more ponies make gems")
	assert_eq(GuideScript.pick(_state({"gems": 2, "tasks": tasks})), &"market")


func test_the_trail_lies_between_her_and_the_goal() -> void:
	var trail: GuideTrail = TrailScript.new()
	add_child_autofree(trail)
	trail.point(Vector3.ZERO, Vector3(30, 0, 0))
	var motes := trail.mote_positions()
	assert_gt(motes.size(), 4)
	for m: Vector3 in motes:
		assert_between(m.x, 0.5, 30.0)
		assert_almost_eq(m.z, 0.0, 0.6)


## FS1.5 (rendered 2026-11-06): the far motes shrank to specks on the grass at play distance.
## Along the run they grow, so the far end reads as well as the near.
func test_the_far_motes_are_drawn_bigger_than_the_near() -> void:
	var trail: GuideTrail = TrailScript.new()
	add_child_autofree(trail)
	trail.point(Vector3.ZERO, Vector3(30, 0, 0))
	var sizes := trail.mote_sizes()
	assert_gt(sizes.size(), 6)
	# Halves, not ends: each mote also pulses (0.5x to 1x), which averages out over a half.
	var half := sizes.size() / 2
	var near := 0.0
	var far := 0.0
	for i in half:
		near += sizes[i] / half
		far += sizes[sizes.size() - 1 - i] / half
	assert_gt(far, near * 1.25, "the far half (%.2f) well over the near (%.2f)" % [far, near])


func test_the_trail_ends_short_of_a_goal_close_by_and_goes_when_she_arrives() -> void:
	var trail: GuideTrail = TrailScript.new()
	add_child_autofree(trail)
	trail.point(Vector3.ZERO, Vector3(5, 0, 0))
	for m: Vector3 in trail.mote_positions():
		assert_lt(m.x, 5.0)
	trail.point(Vector3.ZERO, Vector3(1.5, 0, 0))
	assert_eq(trail.mote_positions().size(), 0, "she is there")
	trail.point(Vector3.ZERO, Vector3.INF)
	assert_eq(trail.mote_positions().size(), 0, "no goal, no trail")


func test_the_trail_follows_the_ground() -> void:
	var trail: GuideTrail = TrailScript.new()
	trail.height_at = func(x: float, _z: float) -> float: return x * 0.1
	add_child_autofree(trail)
	trail.point(Vector3.ZERO, Vector3(20, 0, 0))
	for m: Vector3 in trail.mote_positions():
		assert_almost_eq(m.y - m.x * 0.1, TrailScript.HOVER, 0.35)


func test_with_nothing_waiting_it_points_where_the_story_goes_next() -> void:
	# Mid-game the guide went silent (owner: "idk what to do anymore"): with no chore waiting
	# it now follows the main path (game/systems/objective.gd).
	assert_eq(GuideScript.pick(_state({"objective_goal": &"depot"})), &"depot")
	assert_eq(GuideScript.pick(_state({"mail": true, "objective_goal": &"depot"})), &"mail",
		"a waiting chore still comes first")
	assert_eq(GuideScript.pick(_state({"has_scoop": false, "objective_goal": &"marigold"})), &"marigold")


## PT8 (playtest 2026-11-05: "it said octavia to north east and i couldnt find her after
## looking almost everywhere"): a pony Tumble has just pointed out is where the trail goes,
## once the lessons are done and while the bag has room.
func test_a_sighting_is_where_the_trail_goes() -> void:
	var s := {"has_scoop": true, "sighting": true, "objective_goal": &"depot"}
	assert_eq(GuideScript.pick(s), &"sighting")
	s["bag_full"] = true
	assert_eq(GuideScript.pick(s), &"pens", "a full bag still comes first")
	s["bag_full"] = false
	s["tasks"] = [{"id": "tutorial_catch", "done": false}]
	assert_eq(GuideScript.pick(s), &"catch", "and the first lessons")


func test_a_bloom_away_from_her_calls_her_over() -> void:
	# P8, playtest 2026-11-08 item 22: the ceremony happened off-screen.
	var s := {"has_scoop": true, "bloomed": true, "mail": true, "news": true, "objective_goal": &"depot"}
	assert_eq(GuideScript.pick(s), &"bloomed", "a Bloom waiting beats the mail and the news")
	s["sighting"] = true
	assert_eq(GuideScript.pick(s), &"sighting", "a sighting will not wait; the Bloom will")
	s["sighting"] = false
	s["bag_full"] = true
	assert_eq(GuideScript.pick(s), &"pens", "a full bag still comes first")
	var o: Dictionary = load("res://systems/objective.gd").for_guide(&"bloomed", {})
	assert_eq(o["goal"], &"bloomed")
	assert_string_contains(String(o["words"]), "found her mark")


## Owner 2026-12-13: pens full and broke, the only move was sleep. Full up, the guide sends
## her to the Depot (a delivery pays now), not to pens with no room.
func test_pens_full_sends_her_to_the_depot() -> void:
	var s := {"has_scoop": true, "bag": 12, "bag_full": true, "pen_room": 0, "pens": 2, "tasks": []}
	assert_eq(Guide.pick(s), &"depot", "bag and pens full: the Depot")
	s["bag_full"] = false
	s["bag"] = 3
	assert_eq(Guide.pick(s), &"depot", "some in the bag, no room anywhere: the Depot")
	s["pen_room"] = 2
	assert_eq(Guide.pick(s), &"", "room in a pen: no nagging past the lessons")


## Filmed 2026-12-22: with somepony won and trotting behind, the trail went to the mail, the news
## and the Market first.
func test_a_pony_following_you_is_taken_home_first() -> void:
	var s := {"has_scoop": true, "friends": true, "bag": 1, "pens": 1, "pen_room": 2, "mail": true, "news": true,
		"sighting": true, "gems": 3, "tasks": [{"id": "tutorial_sell", "done": false, "paid": false}], "objective_goal": &"pens"}
	assert_eq(Guide.pick(s), &"pens")
	s["pens"] = 0
	s["pen_room"] = 0
	assert_eq(Guide.pick(s), &"pens", "no pen yet: where one can stand")
	s["playing"] = true
	assert_eq(Guide.pick(s), &"catch", "in a pony's game, nothing else calls")


func test_the_next_gate_is_bought_at_the_gate() -> void:
	var o: Dictionary = load("res://systems/objective.gd").current({"chapter": 0, "friends": true, "flags": ["has_scoop", "tour_on", "tour_done"],
		"permit_cost": 175, "bits": 200})
	assert_eq(o["goal"], &"gate")


func test_with_every_pen_full_the_trail_goes_where_the_card_says() -> void:
	var s := {"has_scoop": true, "friends": true, "bag": 2, "bag_full": true, "pens": 1, "pen_room": 0, "mail": true, "tasks": []}
	for goal: StringName in [&"pens", &"market", &"depot"]:
		s["objective_goal"] = goal
		assert_eq(Guide.pick(s), goal)
