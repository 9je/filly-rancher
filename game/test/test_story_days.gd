extends GutTest
## OVERHAUL M3: story beats tied to days. Marigold's invitation waits for Day 5 (M4: Lottery day 6, Color Day 7) however fast
## the deliveries come, and the card says what to do meanwhile.

const ObjectiveScript := preload("res://systems/objective.gd")


func _ctx(day: int) -> Dictionary:
	return {"chapter": 1, "flags": {"old_reveal": true}, "counts": {"deliveries": 20, "blooms": 5, "day": day}}


func test_the_invitation_waits_for_day_five() -> void:
	var lib := TalkLibrary.new()
	lib.load_all()
	var d: Dialogue = lib.by_id(&"marigold_invitation")
	assert_not_null(d, "the invitation conversation exists")
	if d == null:
		return
	assert_false(DialogueRunner.matches(d, _ctx(2)), "Day 2: not yet, whatever was delivered")
	assert_false(DialogueRunner.matches(d, _ctx(3)), "Day 3: not yet")
	assert_false(DialogueRunner.matches(d, _ctx(4)), "Day 4: not yet")
	assert_true(DialogueRunner.matches(d, _ctx(5)), "Day 5: Marigold has her word")


## The factory is found another way now (world/first_sight.gd): nopony is told of it by Marigold.
func test_a_new_save_is_never_invited() -> void:
	var lib := TalkLibrary.new()
	lib.load_all()
	var c := _ctx(9)
	c["flags"] = {}
	assert_false(DialogueRunner.matches(lib.by_id(&"marigold_invitation"), c))
	var o := ObjectiveScript.current({"chapter": 1, "flags": ["has_scoop", "depot_explained"], "day": 9,
		"deliveries": 20, "blooms": 5, "req_need": 30, "req_have": 3})
	assert_eq(o["id"], &"requisition")


func test_the_card_speaks_of_the_factory_only_when_the_trail_goes_there() -> void:
	var s := {"chapter": 1, "flags": ["has_scoop", "depot_explained", "heist_key"], "day": 9, "friends": true}
	assert_eq(ObjectiveScript.current(s.merged({"sight": "invited"})).goal, &"sight")
	assert_eq(ObjectiveScript.current(s.merged({"heist": "job:cake"})).words, "Spike's plan 1/6: a cake for the guards")
	assert_eq(ObjectiveScript.current(s.merged({"heist": "tonight"})).goal, &"barn")
	assert_ne(ObjectiveScript.current(s.merged({"heist": "", "sight": ""})).get("id", &""), &"heist")


func test_an_old_save_that_was_invited_and_has_not_gone_is_not_any_more() -> void:
	var st := Story.new()
	for f in ["invited", "color_day", "has_scoop"]:
		st.set_flag(f)
	var back := Story.from_dict(st.to_dict())
	assert_false(back.has_flag("invited") or back.has_flag("color_day"))
	assert_true(back.has_flag("has_scoop"))
	st.set_flag("reveal_done")
	assert_true(Story.from_dict(st.to_dict()).has_flag("invited"), "one who has been there keeps it all")
