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


func test_every_visit_can_put_up_and_end_its_set() -> void:
	for e: Dictionary in VisitScenesScript.VISITS:
		var names := (load("res://encounters/visits/%s.gd" % String(e["scene"])) as GDScript) \
			.get_script_method_list().map(func(m: Dictionary) -> String: return m["name"])
		for f: String in ["dress", "run", "finish"]:
			assert_true(names.has(f), "%s has %s()" % [e["id"], f])


func test_a_pen_is_unseen_only_with_your_back_to_it() -> void:
	var pen := Pen.new()
	add_child_autofree(pen)
	var cam := Camera3D.new()
	add_child_autofree(cam)
	cam.global_position = Vector3(0, 1.6, 14)
	cam.make_current()
	assert_false(VisitScenesScript.unseen(pen, cam.global_position), "straight at it")
	cam.rotation.y = PI
	assert_true(VisitScenesScript.unseen(pen, cam.global_position), "your back to it")
	assert_false(VisitScenesScript.unseen(pen, Vector3(2, 0, 2)), "never with you standing in it")


## Applejack's pile goes from all of it to none; Pinkie's hair is hers again, skipped or not.
func test_a_set_holds_her_and_ends_clean() -> void:
	var world := Node3D.new()
	add_child_autofree(world)
	for host: StringName in [&"applejack", &"pinkiepie"]:
		var pen := Pen.new()
		world.add_child(pen)
		var inst := PonyInstance.create(host)
		assert_true(pen.add_pony(inst), "%s moves in" % host)
		var body := pen.body_for(inst.uid)
		var v := VisitScenesScript.entry(&"applemov" if host == &"applejack" else &"seagulls")
		var s := VisitSet.put_up(v, world, pen, body, inst.uid)
		assert_true(bool(body.get(&"scene_hold")), "%s keeps to her mark" % host)
		var off := body.global_position - pen.global_position
		assert_lt(maxf(absf(off.x), absf(off.z)), 2.6, "%s is inside her own fence" % host)
		var at := body.global_position
		s.step_in(VisitScenesScript.CanonScenesScript.SAD_BODY if host == &"pinkiepie" else "")
		assert_almost_eq(s.actor.global_position.x, at.x, 0.01)
		assert_almost_eq(s.actor.global_position.z, at.z, 0.01)
		if host == &"pinkiepie":
			assert_ne(String(body.get(&"body_path")), "", "flat-haired till the scene")
		(load("res://encounters/visits/%s.gd" % String(v["scene"])) as GDScript).call("finish", s)
		s.step_out()
		assert_eq(String(body.get(&"body_path")), "", "her own body after")
		assert_false(bool(body.get(&"scene_hold")), "free to walk about again")
		assert_true(body.visible, "and in sight")
		if host == &"applejack":
			assert_eq((s.things["pile"] as MultiMesh).visible_instance_count, 0, "not one apple left")
		s.queue_free()


## Everypony run() stands up is in its cast(), or she is made in the scene's first frame.
func test_the_cast_is_ordered_ahead() -> void:
	for e: Dictionary in VisitScenesScript.VISITS:
		var path := "res://encounters/visits/%s.gd" % String(e["scene"])
		var text := FileAccess.get_file_as_string(path)
		var stands: int = text.count("StageActor.spawn(") + text.count("s.step_in(") + text.count("s.change_body(")
		var script := load(path) as GDScript
		var world := Node.new()
		autofree(world)
		var cast: Array = script.call("cast", world) if stands > 0 else []
		assert_eq(cast.size(), stands, "%s names all it stands up" % e["id"])
		for one: Array in cast:
			assert_not_null(load("res://data/ponies/%s.tres" % one[0]))
			assert_true(one[1] == "" or ResourceLoader.exists(one[1]))
