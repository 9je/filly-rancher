extends GutTest
## THE ONE THING THE STORY WANTS FROM HER NOW (game/systems/objective.gd). Owner playtest
## 2026-10-25: "idk what to do anymore". The guide spoke only for the first lessons and for
## chores waiting on her; mid-game nothing said what the main path wanted. Objective names
## it for every stage of STORY.md, and nothing for a state it does not know.

const ObjectiveScript := preload("res://systems/objective.gd")


func _s(over: Dictionary = {}) -> Dictionary:
	var s := {"chapter": 0, "path": "", "ending": "", "flags": [] as Array,
		"deliveries": 0, "blooms": 0, "pens": 0, "bag": 0, "pylons": 0, "contract": {}}
	s.merge(over, true)
	return s


func _goal(over: Dictionary) -> StringName:
	return StringName(ObjectiveScript.current(_s(over)).get("goal", &"none"))


func _words(over: Dictionary) -> String:
	return String(ObjectiveScript.current(_s(over)).get("words", ""))


func test_act_one_walks_her_through_the_first_steps() -> void:
	assert_eq(_goal({}), &"marigold", "before the Scoop: Marigold")
	assert_eq(_goal({"flags": ["has_scoop"]}), &"catch", "the Scoop: catch first, as the guide's ring does")
	assert_eq(_goal({"flags": ["has_scoop", "met_fennel"]}), &"pens", "Fennel showed her the pens: build one")
	assert_eq(_goal({"flags": ["has_scoop", "met_fennel"], "pens": 1}), &"catch", "a pen: catch for it")
	assert_eq(_goal({"flags": ["has_scoop", "met_fennel"], "pens": 1, "bag": 2}), &"pens", "ponies in the bag: pen them")


func test_after_the_depot_the_way_is_deliveries_then_blooms() -> void:
	var f := ["has_scoop", "depot_explained", "first_bloomed_delivery"]
	assert_eq(_goal({"flags": f, "pens": 1, "deliveries": 2}), &"depot")
	assert_string_contains(_words({"flags": f, "pens": 1, "deliveries": 2}), "2/6")
	assert_eq(_goal({"chapter": 1, "flags": f, "pens": 2, "deliveries": 6, "blooms": 1}), &"bloom", "the pen with a Drifter (item 53)")
	assert_string_contains(_words({"chapter": 1, "flags": f, "pens": 2, "deliveries": 6, "blooms": 1}), "1/2")


func test_a_bloom_needs_a_penned_drifter_and_the_card_says_so() -> void:
	# PT3 (playtest 2026-11-05 item 53): every Drifter delivered, only named ponies kept, and
	# the card sent her to the pens for a Bloom that could never come. Only a Drifter Blooms.
	var f := ["has_scoop", "depot_explained", "first_bloomed_delivery"]
	var st := {"chapter": 1, "flags": f, "pens": 2, "deliveries": 6, "blooms": 0}
	st["drifters"] = 0
	assert_eq(_goal(st), &"drifter", "no Drifter penned: go and catch one (a Drifter, item 53)")
	assert_false(_words(st).contains("Drifter"), "the word is gone (owner 2026-12-24)")
	st["drifters"] = 1
	assert_eq(_goal(st), &"bloom", "a Drifter penned: her pen, not a pen with room (item 53)")
	assert_false(_words(st).contains("Drifter"), "the word is gone (owner 2026-12-24)")


func test_the_invitation_then_color_day_then_the_lift() -> void:
	var f := ["has_scoop", "depot_explained", "old_reveal", "invited"]
	assert_eq(_goal({"chapter": 1, "flags": f, "req_need": 30, "req_have": 4}), &"depot", "till Color Day, the Depot's daily Requisition (OVERHAUL M3)")
	assert_false(_words({"chapter": 1, "flags": f}).is_empty(), "but it still says so")
	assert_eq(_goal({"chapter": 2, "flags": f + ["color_day"]}), &"marigold",
		"the trail leads to Marigold herself, not the Depot she stands at (2026-11-08 item 17)")


func test_the_factory_path_is_the_contract_then_the_jubilee() -> void:
	var f := ["has_scoop", "depot_explained", "invited", "color_day", "reveal_done"]
	var c := {"want": 4, "kind": "pastel", "got": 1}
	assert_eq(_goal({"chapter": 3, "path": "factory", "flags": f, "contract": c}), &"depot")
	assert_string_contains(_words({"chapter": 3, "path": "factory", "flags": f, "contract": c}), "1/4")
	assert_eq(_goal({"chapter": 3, "path": "factory", "flags": f + ["jubilee_ready"]}), &"marigold")


func test_the_rescue_path_is_static_then_the_pylons() -> void:
	var f := ["has_scoop", "depot_explained", "invited", "color_day", "reveal_done"]
	assert_eq(_goal({"chapter": 4, "path": "rescue", "flags": f}), &"static")
	assert_string_contains(_words({"chapter": 4, "path": "rescue", "flags": f + ["static_met"], "pylons": 1}), "1/4")
	assert_eq(_goal({"chapter": 4, "path": "rescue", "flags": f + ["static_met"], "pylons": 4}), &"static")


func test_an_ending_or_a_state_it_does_not_know_shows_nothing() -> void:
	assert_eq(String(ObjectiveScript.current(_s({"ending": "placement"})).get("id", "")), "free_play",
		"after an ending the card says the story is complete (playtest 2026-11-10 item 24)")
	assert_true(ObjectiveScript.current(_s({"chapter": 3, "path": "nonsense",
		"flags": ["has_scoop", "reveal_done"]})).is_empty())
	assert_true(ObjectiveScript.current({}).is_empty(), "an empty state from an old save")


func test_every_objective_is_a_few_words_with_an_icon() -> void:
	var states := [{}, {"flags": ["has_scoop"]}, {"flags": ["has_scoop", "depot_explained"], "pens": 1},
		{"chapter": 1, "flags": ["has_scoop", "depot_explained", "invited"]}]
	for st: Dictionary in states:
		var o: Dictionary = ObjectiveScript.current(_s(st))
		var n := String(o.words).split(" ", false).size()
		assert_between(n, 2, 6, "'%s'" % o.words)
		assert_true(o.has("icon"))


func test_the_card_names_what_the_ring_points_at() -> void:
	# One goal on screen at a time: a chore the guide points at (a letter, news, a full bag,
	# gems to sell) is named on the card too, and with no chore the card is the story's step.
	var story := ObjectiveScript.current(_s({"flags": ["has_scoop", "depot_explained"], "pens": 1}))
	assert_eq(ObjectiveScript.for_guide(&"mail", story).goal, &"mail")
	assert_eq(ObjectiveScript.for_guide(&"talk", story).goal, &"talk")
	assert_eq(ObjectiveScript.for_guide(&"market", story).goal, &"market")
	assert_eq(ObjectiveScript.for_guide(&"pens", story).goal, &"pens")
	# Owner 2026-12-13: the Depot as a chore (pens full) has its own words; on the story's own
	# place (goal depot) the story's words still win (first line of for_guide).
	assert_eq(ObjectiveScript.for_guide(&"depot", story).goal, &"depot", "pens full: to the Depot")
	assert_eq(ObjectiveScript.for_guide(&"", story), story)
	for g: StringName in [&"mail", &"talk", &"market", &"pens", &"catch"]:
		var o := ObjectiveScript.for_guide(g, story)
		assert_between(String(o.words).split(" ", false).size(), 2, 6, String(o.words))


# --- P8: plain words, and the two terms explained once (playtest 2026-11-08 item 74) --------

func test_the_bloom_step_says_what_to_do_in_plain_words() -> void:
	var f := ["has_scoop", "met_fennel", "depot_explained", "first_bloomed_delivery"]
	var o := ObjectiveScript.current({"chapter": 1, "flags": f, "deliveries": 6, "blooms": 0,
		"drifters": 2, "pens": 1})
	assert_false(String(o["words"]).begins_with("Feed Drifters to Bloom"), "the old riddle is gone")
	assert_string_contains(String(o["words"]), "fed")
	var none := ObjectiveScript.current({"chapter": 1, "flags": f, "deliveries": 6, "blooms": 0,
		"drifters": 0, "pens": 1})
	assert_string_contains(String(none["words"]), "Bring ponies home")


func test_each_term_is_explained_once() -> void:
	var e := ObjectiveScript.explainer_for("Bring a Lost pony home", [])
	assert_eq(e["flag"], "explained_drifter")
	assert_string_contains(String(e["text"]), "no mark")
	assert_true(ObjectiveScript.explainer_for("Bring a Lost pony home", ["explained_drifter"]).is_empty(),
		"never twice")
	var b := ObjectiveScript.explainer_for("Keep Drifters fed to Bloom 0/2",
		["explained_drifter"])
	assert_eq(b["flag"], "explained_bloom")
	assert_false(String(b["text"]).contains("--"))
	assert_true(ObjectiveScript.explainer_for("Ship ponies at the Depot", []).is_empty())


## PLAYTEST 2026-11-10 ITEM 2: pens of keepers and blank Drifters, an empty bag, "Deliver ponies
## 0/6" and no way forward. With nothing Bloomed to ship, the card sends her to Bloom one.
func test_with_nothing_ready_to_ship_the_card_sends_her_to_bloom_one() -> void:
	var f := ["has_scoop", "depot_explained"]
	var stuck := {"flags": f, "pens": 2, "deliveries": 0, "drifters": 3, "ready": 0, "bag": 0}
	assert_eq(_goal(stuck), &"bloom")
	assert_string_contains(_words(stuck), "Look after your ponies")
	# Before the first Bloomed delivery the card adds how (A6); after it, two words.
	var later := stuck.duplicate()
	later["flags"] = f + ["first_bloomed_delivery"]
	assert_eq(_words(later), "Look after your ponies", "short (owner 2026-11-11)")
	var one_ready := stuck.duplicate()
	one_ready["ready"] = 1
	assert_eq(_goal(one_ready), &"depot", "a Bloomed Drifter penned: to the Depot")
	var carrying := stuck.duplicate()
	carrying["bag"] = 2
	assert_eq(_goal(carrying), &"pens", "before the first Bloomed delivery, a carried Drifter is penned to Bloom (A6)")
	carrying["flags"] = f + ["first_bloomed_delivery"]
	assert_eq(_goal(carrying), &"depot", "after it, ponies in the bag can be shipped")


# --- A6: the lessons run to the first Bloomed delivery ---------------------------------------

func test_the_lessons_run_on_to_the_first_bloomed_delivery() -> void:
	var f := ["has_scoop", "met_fennel", "depot_explained"]
	var base := {"chapter": 1, "flags": f, "deliveries": 3, "blooms": 0, "pens": 1}
	var o := ObjectiveScript.current(base.merged({"drifters": 0, "ready": 0, "bag": 0}))
	assert_eq(o["words"], "Bring a pony home", "blanks delivered, nothing penned")
	o = ObjectiveScript.current(base.merged({"drifters": 0, "ready": 0, "bag": 2}))
	assert_eq(o["words"], "Pen the ponies you carry")
	o = ObjectiveScript.current(base.merged({"drifters": 2, "ready": 0, "bag": 0}))
	assert_eq(o["words"], "Look after your ponies", "the step that teaches sleep")
	assert_eq(o["goal"], &"bloom")
	o = ObjectiveScript.current(base.merged({"drifters": 1, "ready": 1, "bag": 0}))
	assert_eq(o["words"], "She has her mark: take her to the Depot")
	assert_eq(o["goal"], &"depot")
	var after := base.merged({"drifters": 1, "ready": 1, "bag": 0})
	after["flags"] = f + ["first_bloomed_delivery"]
	assert_string_contains(ObjectiveScript.current(after)["words"], "Deliver ponies",
		"after it, the old chain takes over")


func test_an_old_save_past_its_first_bloom_and_delivery_skips_the_lessons() -> void:
	var f := ["has_scoop", "met_fennel", "depot_explained"]
	var o := ObjectiveScript.current({"chapter": 1, "flags": f, "deliveries": 4, "blooms": 1,
		"pens": 1, "drifters": 1, "ready": 0, "bag": 0})
	assert_ne(o["id"], &"grow")


## OVERHAUL M3 (optimizer_5): the Requisition card says how far along and how to make colour.
func test_the_requisition_card_shows_progress_and_the_way() -> void:
	var f := ["has_scoop", "met_fennel", "depot_explained", "first_bloomed_delivery"]
	var o := ObjectiveScript.current(_s({"chapter": 1, "flags": f, "deliveries": 9, "blooms": 3, "req_need": 30, "req_have": 12}))
	assert_string_contains(String(o.words), "12/30")
	assert_string_contains(String(o.words), "cutie mark")
	o = ObjectiveScript.current(_s({"chapter": 1, "flags": f, "deliveries": 9, "blooms": 3, "req_need": 30, "req_have": 31}))
	assert_string_contains(String(o.words), "met")


## OVERHAUL M4: the better ending's counts are on the card before the climax.
func test_the_climax_card_shows_the_better_endings_counts() -> void:
	var s := {"chapter": 4, "path": "rescue", "flags": ["has_scoop", "reveal_done", "static_met"],
		"pylons": 4, "ending_input": {"rescued": 7, "delivered": 1, "allies": 2}}
	assert_eq(Objective.current(s).get("words"), "Ready: saved 6/20, friends 2/3")
	s["ending_input"] = {"rescued": 25, "delivered": 0, "allies": 3}
	assert_eq(Objective.current(s).get("words"), "Static is ready: go")
	var f := {"chapter": 3, "path": "factory", "flags": ["has_scoop", "reveal_done", "jubilee_ready"],
		"ending_input": {"rescued": 2}}
	assert_eq(Objective.current(f).get("words"), "Jubilee ready: saved 2/5")


## OVERHAUL M4 (skipper_5): nothing penned and nothing carried -- catch, don't go to the Depot.
func test_nothing_to_deliver_says_catch() -> void:
	var s := {"chapter": 1, "flags": ["has_scoop", "met_fennel", "depot_explained", "first_bloomed_delivery"],
		"deliveries": 3, "day": 2, "pens": 1, "bag": 0, "penned": 0, "drifters": 0, "ready": 0}
	var o := Objective.current(s)
	assert_eq(o.get("goal"), &"catch", "nothing to ship: catch")
	s["bag"] = 1
	assert_eq(Objective.current(s).get("goal"), &"pens", "empty pens, one carried: pen her (the Depot takes pens only)")
	s["penned"] = 2
	assert_ne(Objective.current(s).get("goal"), &"catch")


## OVERHAUL M4 (skipper_8): the colour card says where its trail goes when no Drifter is penned.
func test_colour_card_says_catch_or_pen_when_nothing_to_bloom() -> void:
	var s := {"drifters": 0, "bag": 0, "req_need": 0, "req_have": 0}
	assert_eq(Objective._requisition_card(s).get("words"), "Win a pony over")
	s["bag"] = 2
	assert_eq(Objective._requisition_card(s).get("words"), "Bring ponies home")
	s["drifters"] = 1
	assert_eq(Objective._requisition_card(s).get("words"), "Cheer ponies up for tomorrow's color")


func test_with_spikes_plan_on_the_wall_nopony_is_taken_up_there() -> void:
	var s := {"chapter": 0, "path": "", "friends": true, "flags": [], "penned": 2, "bag": 0, "route": "heist", "ahead": [1, "at dusk", "key"]}
	assert_eq(String(ObjectiveScript._friends_loop(s).words), "Spike's plan 1/6, at dusk: the Mayor's key")
	s.ahead = []
	assert_eq(StringName(ObjectiveScript._friends_loop(s).id), &"find")
	s.flags = ["heist_end"]
	assert_eq(String(ObjectiveScript._friends_loop(s).words), "Find her a real family")
	s.route = "steward"
	assert_eq(String(ObjectiveScript._friends_loop(s).words), "Find her a home at Sunny Acres")


## Owner 2026-12-24: "how are we supposed to get the good ending if we have to kill ponies to move forward".
func test_the_trail_sends_nopony_up_there_for_nothing() -> void:
	var s := {"chapter": 1, "friends": true, "flags": ["has_scoop", "tour_on", "tour_pens", "tour_depot", "tour_market", "tour_done"], "pens": 1, "penned": 2, "bits": 40, "permit_cost": 175}
	assert_eq(Objective.current(s).id, &"place", "the next gate costs bits")
	s.bits = 200
	assert_eq(Objective.current(s).id, &"permit", "and there they are")
	s.permit_cost = 0
	assert_eq(Objective.current(s).id, &"find", "every gate is open: they can stay")
	s.route = "steward"
	assert_eq(Objective.current(s).id, &"place", "but not for the Mayor's friend")


## Playtest 2026-12-25: after the cart the trail never says it again; the gate is paid with gems.
func test_after_the_cart_the_trail_does_not_send_her_up() -> void:
	var s := {"chapter": 1, "friends": true, "flags": ["has_scoop", "tour_on", "tour_pens", "tour_depot", "tour_market", "tour_done", "preview_end"], "pens": 1, "penned": 2, "bits": 40, "permit_cost": 175, "gems": 3}
	var o := Objective.current(s)
	assert_eq(o.id, &"gems")
	assert_eq(o.goal, &"market")
	assert_eq(String(o.words), "Sell gems for the next gate: 40/175")
	s.gems = 0
	assert_eq(Objective.current(s).id, &"find")
	s.bits = 200
	assert_eq(Objective.current(s).id, &"permit")
	s.bits = 40
	s.route = "steward"
	assert_eq(Objective.current(s).id, &"place", "the Mayor's friend knows what she does")
	s.route = ""
	s.heist = "slips"
	assert_eq(String(Objective.current(s).words), "Hammering, in your barn")


## human_days.gd day 2, 2026-12-27: "Walk her to a pen" to pens that were all full, for ten minutes, beside a free plot.
func test_with_every_pen_full_the_card_says_what_makes_room() -> void:
	var s := {"friends": true, "flags": ["tour_on", "tour_done"], "pens": 1, "penned": 3, "bag": 2, "bits": 40, "pen_cost": 150, "gems": 2}
	var said := func(way: StringName) -> Array:
		s["pen_way"] = way
		var o: Dictionary = ObjectiveScript._friends_loop(s)
		return [StringName(o.goal), String(o.words)]
	assert_eq(said.call(&"room"), [&"pens", "Walk her to a pen"])
	assert_eq(said.call(&"free"), [&"pens", "Pens full: build a free one"])
	assert_eq(said.call(&"bigger"), [&"pens", "Pens full: make one bigger"])
	assert_eq(said.call(&"clear"), [&"pens", "Pens full: clear a plot"])
	assert_eq(said.call(&"none"), [&"depot", "Pens full: take one to Sunny Acres"])
	s.flags.append("preview_end")
	assert_eq(said.call(&"none"), [&"market", "Sell gems for a bigger pen: 40/150"], "nopony who has seen the cart is sent up there")
	s.gems = 0
	assert_eq(said.call(&"none"), [&"", "Bits for a bigger pen: 40/150"])
	s.route = "steward"
	assert_eq(StringName(said.call(&"none")[0]), &"depot")


## The lines the ranch writes over them, a pony's name in them: six words as well (2027-01-02: "Bramble Butterworth has news: look for the
## gold bubble" stood across the whole top of the screen).
func test_the_ranchs_own_lines_are_short_too() -> void:
	var src := FileAccess.get_file_as_string("res://world/ranch.gd")
	var from := src.find("seen.call(\"get_data\") != null:")
	var part := src.substr(from, src.find("var where: Node3D = _guide_place", from) - from)
	var re := RegEx.create_from_string("\"([^\"\\n]* [^\"\\n]*)\"")
	var n := 0
	for line in part.split("\n"):
		if line.strip_edges().begins_with("#"):
			continue
		for m in re.search_all(line):
			n += 1
			var words := m.get_string(1).replace("%s", "Bramble Butterworth")
			assert_lt(words.split(" ", false).size(), 7, words)
	assert_gt(n, 5, "the lines are found")
