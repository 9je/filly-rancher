extends GutTest
## The beach (world/tide_beach.gd, beach_tide.gd, beach_story.gd): when it opens, that the tide leaves time
## enough, that the humps stay dry, and who is found there.

const Beach := preload("res://world/tide_beach.gd")
const Tide := preload("res://world/beach_tide.gd")
const Tale := preload("res://world/beach_story.gd")
## player.gd: 5.2 m/s, half as fast again at a sprint.
const RUN := 5.2


class Book:
	extends RefCounted
	var flags := {}
	var vars := {}
	func has_flag(id: String) -> bool: return flags.has(id)
	func set_flag(id: String) -> void: flags[id] = true
	func get_var(id: String, d: Variant = 0) -> Variant: return vars.get(id, d)
	func set_var(id: String, v: Variant) -> void: vars[id] = v
	func scene_begins(k: String) -> void: vars["unseen"] = [k]
	func scene_seen(_k: String) -> void: vars["unseen"] = []
	func is_unseen(k: String) -> bool: return (vars.get("unseen", []) as Array).has(k)


class State:
	extends RefCounted
	var story := Book.new()


class Farm:
	extends Node3D
	var _game_state := State.new()
	var gone: Array = []
	var mine: Array = []
	func _delivered_named_ids() -> Array: return gone
	func _owned_named_ids() -> Array: return mine


func _tale(r: Node3D) -> Node3D:
	var t: Node3D = autofree(Tale.new())
	t.set("ranch", r)
	return t


func test_the_sea_goes_all_the_way_out_and_back() -> void:
	assert_almost_eq(Tide.at_time(0.0), Tide.HIGH_AT, 0.001)
	assert_almost_eq(Tide.at_time(Tide.OUT + 1.0), Tide.LOW_AT, 0.001)
	assert_almost_eq(Tide.at_time(Tide.OUT + Tide.BARE + Tide.IN + 1.0), Tide.HIGH_AT, 0.001)
	var was := Tide.at_time(0.0)
	for i in 900:
		var now := Tide.at_time(i * 0.1)
		assert_lt(absf(now - was), 0.05, "no jump at %.1f s" % (i * 0.1))
		was = now


func test_the_humps_stay_dry_and_the_flats_do_not() -> void:
	var b: Node3D = autofree(Beach.new())
	for k in Beach.KNOLLS:
		assert_gt(float(b.call("h", k.x, k.y)), Tide.HIGH_AT + 0.25, "an umbrella's sand")
	for q in Tale.FIRST_AT:
		var y := float(b.call("h", q.x, q.y))
		assert_gt(y, Tide.LOW_AT + 0.1, "%s is bare at low water" % q)
	assert_lt(float(b.call("h", 0.0, 100.0)), Tide.HIGH_AT - Tide.FLOATS, "and the sea takes you out there")
	assert_gt(float(b.call("h", -17.0, 24.0)), Tide.HIGH_AT + 1.0, "the rows are dry")


## The farthest of the three, there and back at a run, with time to dig.
func test_there_is_time() -> void:
	for q in Tale.FIRST_AT:
		var secs := 2.0 * q.distance_to(Vector2(-10.0, 40.0)) / RUN + 3.0
		assert_lt(secs, Tide.BARE + 6.0, "%s" % q)


func test_only_a_spring_tide_reaches_the_rows() -> void:
	var b: Node3D = autofree(Beach.new())
	var wet := 0
	for c in Tale.ROW_N.x:
		var q := Tale.ROWS + Vector2((c - 4.5) * Tale.PITCH.x, 2.5)
		if float(b.call("h", q.x, q.y)) < Tale.SPRING:
			wet += 1
	assert_gt(wet, 5)
	for i in Tale.BANKS:
		var at: Vector2 = Tale.bank_at(i)
		assert_lt(at.distance_to(Vector2(Tale.KEEP.x, Tale.KEEP.y)), 9.6)


func test_what_you_bring_waits_in_the_book() -> void:
	var r: Node3D = autofree(Farm.new())
	var t := _tale(r)
	assert_eq(t.call("_got", 0), 1)
	assert_eq(t.call("_got", 2), 5)
	t.call("go_to", Tale.Step.CRABS)
	assert_eq(t.call("get_v", "beach_step"), Tale.Step.CRABS)
	assert_eq(t.call("get_v", "beach_got"), 0)


func test_who_is_there_and_whose_tags() -> void:
	var r: Node3D = autofree(Farm.new())
	var t := _tale(r)
	assert_eq(t.call("who"), &"sunsetshimmer")
	assert_eq((t.call("names") as Array)[0], "Blossomforth")
	r.set("gone", ["octavia"])
	assert_eq((t.call("names") as Array)[0], "Octavia Melody" if "Melody" in String((load("res://data/ponies/octavia.tres") as Resource).get("display_name")) else (load("res://data/ponies/octavia.tres") as Resource).get("display_name"))
	r.set("mine", ["sunsetshimmer"])
	assert_eq(t.call("who"), &"starlightglimmer", "yours already: somepony else is on the beach")
	t.call("set_flag", "beach_hers")
	assert_eq(t.call("who"), &"sunsetshimmer", "but not once she came home from it")


func test_it_waits_for_the_second_day() -> void:
	var r: Node3D = autofree(Farm.new())
	var t := _tale(r)
	assert_false(t.call("is_open"))
	assert_false(t.call("may_build"), "nothing of it goes up before the toll")
	assert_eq(Tale.FROM_DAY, 1)


func test_what_the_sea_leaves_is_in_reach() -> void:
	var b: Node3D = autofree(Beach.new())
	for day in 40:
		for i in 4:
			var q: Vector2 = Tale.spot(day, i)
			assert_gt(float(b.call("h", q.x, q.y)), Tide.LOW_AT, "day %d, %s" % [day, q])
			assert_gt(q.distance_to(Vector2(Beach.WRECK.x, Beach.WRECK.y)), 12.0)


func test_the_ground_joins_the_tunnel_and_the_valley_keeps_its_own() -> void:
	var b: Node3D = autofree(Beach.new())
	assert_almost_eq(float(b.call("h", 0.0, 0.3)), -0.1, 0.16, "the bed runs on")
	assert_eq(b.call("ground", 950.0, 100.0), 0.0, "not ours: passed on")


func test_she_calls_you_when_the_next_thing_is_hers() -> void:
	var t: Object = Tale.new()
	t.step = Tale.Step.FIRST
	t.finds = [{}] as Array[Dictionary]
	assert_false(t.waits_for_you(), "still one to dig up")
	t.finds.clear()
	assert_true(t.waits_for_you(), "all three: back to her")
	t.step = Tale.Step.CHOICE
	assert_false(t.waits_for_you(), "yours to choose")
	t.free()


func test_the_job_is_said_and_counted() -> void:
	var t: Object = Tale.new()
	t.step = Tale.Step.FIRST
	t.finds = [{}, {}] as Array[Dictionary]
	assert_eq(t.job(), "Dig up washed-up name tags: 1 of 3")
	t.finds.clear()
	assert_eq(t.job(), "Bring the tags back to her")
	t.free()


# --- the empty place (docs/AREA_DEPTH.md 2; world/beach_after.gd) ----------------------------------------------

const After := preload("res://world/beach_after.gd")


func test_a_pony_you_sent_is_never_the_one_on_the_beach() -> void:
	var r: Node3D = autofree(Farm.new())
	var t := _tale(r)
	r.set("gone", ["sunsetshimmer", &"starlightglimmer", "minuette"])
	assert_eq(t.call("who"), &"lyra")
	t.call("set_v", "beach_who", "lyra")
	r.set("mine", ["lyra"])
	assert_eq(t.call("who"), &"lyra", "whom you met is who it was")
	t.call("set_flag", "beach_met")
	assert_false(t.call("gone"))
	r.set("gone", ["lyra"])
	assert_true(t.call("gone"), "and sent, she is not there again")


func test_who_walks_home_and_when() -> void:
	var r: Node3D = autofree(Farm.new())
	var t := _tale(r)
	t.call("set_flag", "beach_done")
	t.call("set_v", "beach_day", 5)
	t.set("_day", 5)
	assert_false(t.call("comes_home"), "the sea has the card: one more low tide first")
	assert_eq(t.call("job"), "", "and nothing says she comes today")
	t.set("_day", 6)
	assert_true(t.call("comes_home"))
	t.set("_day", 5)
	t.call("set_flag", "beach_knot")
	assert_true(t.call("comes_home"), "she has seen the cord: she is packed")


func test_the_visits_come_two_days_apart_and_in_order() -> void:
	assert_eq(After.due(2, 6, 5, -9, false, false), &"", "not the day after")
	assert_eq(After.due(1, 7, 5, -9, false, false), &"", "not by day")
	assert_eq(After.due(2, 7, 5, -9, false, false), &"lanterns")
	assert_eq(After.due(3, 9, 5, -9, false, false), &"lanterns", "it waits for you")
	assert_eq(After.due(1, 8, 5, 7, true, false), &"")
	assert_eq(After.due(3, 9, 5, 7, true, false), &"", "no gull flies at night")
	assert_eq(After.due(1, 9, 5, 7, true, false), &"bottle")
	assert_eq(After.due(1, 30, 5, 9, true, true), &"", "and that is all")


func test_the_rows_go_when_nopony_keeps_them() -> void:
	assert_eq(After.rows_kept(5, true, true, true, 9), 5, "she keeps them")
	assert_eq(After.rows_kept(5, false, false, false, 9), 5, "all there for the lanterns")
	assert_eq(After.rows_kept(5, false, true, false, 1), 4)
	assert_eq(After.rows_kept(5, false, true, false, 9), 3, "her own row is there when the answer comes")
	assert_eq(After.rows_kept(5, false, true, true, 1), 0)


func test_a_wave_lifts_them_long_enough_to_push_and_no_longer() -> void:
	var up := 0
	for i in 1000:
		up += int(After.afloat(After.wave_at(i / 1000.0)))
	assert_between(up / 1000.0 * After.QUICK, 0.7, 1.4, "seconds of it, at the quickest")
	assert_lt(up, 400, "most of the time it is on the sand")
	assert_true(After.wave_at(0.0) <= Tide.HIGH_AT + 0.01, "and it never reaches her feet up the beach")


func test_a_hat_stays_on_a_straight_pile_only() -> void:
	for n in range(1, After.HATS):
		assert_true(After.straight(0.0, After.most_lean(n)))
		assert_false(After.straight(After.most_lean(n), After.most_lean(n)), "%d on" % n)
	assert_gt(After.most_lean(3), After.most_lean(1), "the higher, the more it sways")


func test_the_gull_stands_on_dry_sand_clear_of_the_rows() -> void:
	var b: Node3D = autofree(Beach.new())
	for s in After.STOPS:
		assert_gt(float(b.call("h", s.x, s.y)), Tide.HIGH_AT + 0.4, "%s" % s)
		var k := (s - Vector2(Tale.KEEP.x, Tale.KEEP.y)) / Vector2(Tale.KEEP.z, Tale.KEEP.w)
		assert_gt(k.length(), 1.1, "%s is off the rows" % s)
		assert_gt(absf(s.x - Beach.stream(s.y)), 3.5, "%s is out of the river" % s)


func test_what_you_did_is_one_of_three() -> void:
	var r: Node3D = autofree(Farm.new())
	var t := _tale(r)
	var a: Node3D = autofree(After.new())
	a.set("tale", t)
	assert_eq(a.call("choice"), &"sea")
	t.call("set_flag", "beach_laid")
	assert_eq(a.call("choice"), &"laid")
	t.call("set_flag", "beach_knot")
	assert_eq(a.call("choice"), &"knot")
	for c: StringName in After.WORDS:
		for w: String in After.WORDS[c]:
			assert_lt(w.length(), 33, w)


func test_if_you_sent_her_her_name_is_among_the_seven() -> void:
	var many: Array[String] = []
	for i in 20:
		many.append("Pony %d" % i)
	many.append("Sunset Shimmer")
	var with_her := After.on_the_edge(many, "Sunset Shimmer")
	assert_eq(with_her.size(), After.BOATS)
	assert_eq(with_her.count("Sunset Shimmer"), 1)
	assert_eq(After.on_the_edge(many, "").size(), After.BOATS)
	assert_false(After.on_the_edge(many, "").has("Sunset Shimmer"), "at home, and not on a lantern")


func test_no_letter_is_left_out_of_a_name_in_the_sand() -> void:
	const Sand := preload("res://world/sand_writing.gd")
	var font: Font = Sand.MenuStyleScript.title_font()
	for c in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz":
		var t: PackedVector2Array = Sand._letter(font, c.unicode_at(0))
		var area := 0.0
		for i in range(0, t.size(), 3):
			area += absf((t[i + 1] - t[i]).cross(t[i + 2] - t[i])) * 0.5
		assert_gt(area, 250.0, "'%s' is there" % c)


## Past the toll box the trail goes on: the mouth, then bend after bend, never back.
func test_the_way_in_goes_on_from_the_box() -> void:
	var Story := preload("res://world/beach_story.gd")
	var Beach := preload("res://world/tide_beach.gd")
	assert_eq(Story.way_in(Vector3(123, 1, -5), Beach.MOUTH, Beach.TUNNEL), Beach.MOUTH)
	var p := Vector3(123, 1, -5)
	for i in 6:
		var next := Story.way_in(p, Beach.MOUTH, Beach.TUNNEL)
		assert_gte(next.x, p.x, "bend %d" % i)
		p = next


## Round the side of the arch is not in the tunnel; every bend of the tunnel is.
func test_only_the_tunnel_is_the_way_in() -> void:
	var beach: GDScript = load("res://world/tide_beach.gd")
	for t: Vector2 in beach.TUNNEL:
		assert_true(beach._in_tunnel(t), str(t))
	for q: Vector2 in [Vector2(12.4, 7.0), Vector2(-5.0, 4.0), Vector2(6.0, 3.0)]:
		assert_false(beach._in_tunnel(q), str(q))
