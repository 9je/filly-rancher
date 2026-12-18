extends GutTest
## The later visits (actors/player/visit_scenes.gd): each fires once its ponies have lived on
## the ranch long enough, in daylight, by her pen, and never twice.

const VisitScenesScript := preload("res://actors/player/visit_scenes.gd")
const CanonScenesScript := preload("res://actors/player/canon_scenes.gd")

const GATE := Vector3(10, 0, 10)
const BY_GATE := Vector3(12, 0, 12)
const FAR := Vector3(60, 0, 60)


func _visits() -> VisitScenesScript:
	var v: VisitScenesScript = VisitScenesScript.new()
	add_child_autofree(v)
	v.set_physics_process(false)
	return v


func _ticks(v: VisitScenesScript, story: Story, gates: Dictionary, today: int, secs: float,
		you := BY_GATE, day := true, quiet := true) -> Array:
	var fired := []
	var t := 0.0
	while t < secs:
		var got := v.check(story, gates, today, day, you, 0.5, quiet)
		if not got.is_empty():
			fired.append(got["id"])
		t += 0.5
	return fired


func test_every_visit_names_a_scene_that_loads() -> void:
	for e: Dictionary in VisitScenesScript.VISITS:
		var script := load("res://encounters/visits/%s.gd" % String(e["scene"])) as GDScript
		assert_not_null(script, "%s's scene loads" % e["id"])
		assert_true(e["who"].has(e["host"]), "%s's host is one of its ponies" % e["id"])
		for who: StringName in e["who"]:
			assert_not_null(load("res://data/ponies/%s.tres" % String(who)), "%s is a pony" % who)


func test_fluttershy_waits_a_day_then_fires_once() -> void:
	var v := _visits()
	var story := Story.new()
	var gates := {&"fluttershy": GATE}
	assert_eq(_ticks(v, story, gates, 0, 120.0), [], "not the day she moves in")
	assert_eq(int(story.get_var(VisitScenesScript.SEEN_VAR, {}).get("fluttershy", -1)), 0, "seen on day 0")
	assert_eq(_ticks(v, story, gates, 1, 120.0), [&"fluttershy_bunnies"], "the next day, once")
	assert_true(story.has_flag(VisitScenesScript.flag(&"fluttershy_bunnies")))
	assert_eq(_ticks(v, story, gates, 2, 120.0), [], "never again")


func test_it_waits_for_daylight_the_pen_and_a_quiet_screen() -> void:
	var v := _visits()
	var story := Story.new()
	var gates := {&"applejack": GATE}
	_ticks(v, story, gates, 0, 5.0)
	assert_eq(_ticks(v, story, gates, 1, 60.0, BY_GATE, false), [], "not at night")
	assert_eq(_ticks(v, story, gates, 1, 60.0, FAR), [], "not away from her pen")
	assert_eq(_ticks(v, story, gates, 1, 60.0, BY_GATE, true, false), [], "not under a menu or scene")
	assert_eq(_ticks(v, story, gates, 1, 1.0), [&"applemov"], "then, by her pen")


func test_seagulls_need_both_sisters_and_a_settle() -> void:
	var v := _visits()
	var story := Story.new()
	assert_eq(_ticks(v, story, {&"pinkiepie": GATE}, 0, 120.0), [], "Pinkie alone: no")
	var both := {&"pinkiepie": GATE, &"maudpie": Vector3(30, 0, 10)}
	assert_eq(_ticks(v, story, both, 0, 20.0), [], "not the moment the second is penned")
	assert_eq(_ticks(v, story, both, 0, 60.0), [&"seagulls"], "both, settled, by Pinkie's pen")
	assert_eq(_ticks(v, story, both, 0, 120.0), [], "once")


func test_a_pony_leaving_the_pen_resets_the_settle() -> void:
	var v := _visits()
	var story := Story.new()
	var both := {&"pinkiepie": GATE, &"maudpie": GATE}
	_ticks(v, story, both, 0, 30.0)
	_ticks(v, story, {&"pinkiepie": GATE}, 0, 1.0)
	assert_eq(_ticks(v, story, both, 0, 30.0), [], "the clock starts again")


func test_the_seen_day_survives_a_save() -> void:
	var v := _visits()
	var story := Story.new()
	_ticks(v, story, {&"fluttershy": GATE}, 3, 1.0)
	# A JSON round trip turns ints into floats: the rule must still read it.
	var seen: Dictionary = JSON.parse_string(JSON.stringify(story.get_var(VisitScenesScript.SEEN_VAR, {})))
	story.set_var(VisitScenesScript.SEEN_VAR, seen)
	var v2 := _visits()
	assert_eq(_ticks(v2, story, {&"fluttershy": GATE}, 3, 60.0), [], "same day after a load")
	assert_eq(_ticks(v2, story, {&"fluttershy": GATE}, 4, 60.0), [&"fluttershy_bunnies"])


func test_the_canon_scenes_host_the_visits() -> void:
	var c: Node = CanonScenesScript.new()
	add_child_autofree(c)
	assert_not_null(c.get("visits"), "the visits ride along with the first meetings")
