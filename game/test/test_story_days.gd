extends GutTest
## OVERHAUL M3: story beats tied to days. Marigold's invitation waits for Day 5 (M4: Lottery day 6, Color Day 7) however fast
## the deliveries come, and the card says what to do meanwhile.

const ObjectiveScript := preload("res://systems/objective.gd")


func _ctx(day: int) -> Dictionary:
	return {"chapter": 1, "flags": {}, "counts": {"deliveries": 20, "blooms": 5, "day": day}}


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
