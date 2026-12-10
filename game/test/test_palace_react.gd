extends GutTest
## THE REGULARS REACT (plan 2026-12-08 C6): the patrons in the Palace hall cheer a big win and
## groan a big loss, only the ones near her, turned to face her, and not on every spin.

const PalaceInteriorScript := preload("res://world/palace_interior.gd")

var hall: Node3D
var now := 100.0


func before_each() -> void:
	hall = PalaceInteriorScript.new()
	add_child_autofree(hall)
	hall.call("build")
	now = 100.0
	hall.set("clock", func() -> float: return now)


## A point right beside the first regular, in world space.
func _beside_first() -> Vector3:
	var r: Node3D = (hall.call("regulars") as Array)[0]
	return r.global_position + Vector3(1.5, 0.0, 0.5)


func _reactions() -> int:
	var n := 0
	for r: Node in hall.call("regulars"):
		n += int(r.call("reactions"))
	return n


func test_the_hall_has_regulars() -> void:
	assert_gte((hall.call("regulars") as Array).size(), 3)


func test_how_big_a_moment_is() -> void:
	assert_eq(PalaceInteriorScript.win_size(1000, 200), 5.0)
	assert_eq(PalaceInteriorScript.win_size(300, 200), 1.5)
	assert_eq(PalaceInteriorScript.win_size(2000, 1000), PalaceInteriorScript.CHEER_AT,
		"a jackpot-sized pot is big whatever the stake")
	assert_eq(PalaceInteriorScript.win_size(0, 200), 0.0)
	assert_eq(PalaceInteriorScript.loss_size(200), PalaceInteriorScript.GROAN_AT)
	assert_true(PalaceInteriorScript.is_big(&"cheer", 5.0))
	assert_false(PalaceInteriorScript.is_big(&"cheer", 4.9))
	assert_true(PalaceInteriorScript.is_big(&"groan", 3.0))
	assert_false(PalaceInteriorScript.is_big(&"groan", 2.0))


func test_small_moments_get_nothing() -> void:
	assert_eq(int(hall.call("react", &"cheer", 2.0, _beside_first())), 0, "a 2x win is not a moment")
	assert_eq(int(hall.call("react", &"groan", 1.5, _beside_first())), 0, "a small boom is not either")
	assert_eq(_reactions(), 0)


func test_a_big_win_gets_a_cheer_and_a_big_loss_a_groan() -> void:
	var n: int = hall.call("react", &"cheer", 6.0, _beside_first())
	assert_gt(n, 0)
	assert_eq(_reactions(), n)
	var first: Node = (hall.call("regulars") as Array)[0]
	assert_eq(first.call("last_reaction"), &"cheer")
	now += 9.0
	assert_gt(int(hall.call("react", &"groan", 3.5, _beside_first())), 0)
	assert_eq(first.call("last_reaction"), &"groan")


func test_the_cooldown_keeps_it_to_big_moments() -> void:
	assert_gt(int(hall.call("react", &"cheer", 10.0, _beside_first())), 0)
	now += 4.0
	assert_eq(int(hall.call("react", &"cheer", 10.0, _beside_first())), 0, "four seconds later: still cooling")
	now += 4.5
	assert_gt(int(hall.call("react", &"cheer", 10.0, _beside_first())), 0, "past the cooldown: again")


func test_only_regulars_within_range_react_and_they_turn_to_her() -> void:
	var at := _beside_first()
	var here: Vector3 = hall.to_local(at)
	var n: int = hall.call("react", &"cheer", 8.0, at)
	assert_gt(n, 0)
	var far := 0
	for r: Node3D in hall.call("regulars"):
		var gap := Vector2(r.position.x - here.x, r.position.z - here.z).length()
		var reacted := int(r.call("reactions")) > 0
		if gap > PalaceInteriorScript.REACT_RANGE:
			far += 1
			assert_false(reacted, "%s is %.1f m away and stayed out of it" % [r.name, gap])
			continue
		if bool(r.call("is_walking")):
			continue
		assert_true(reacted, "%s is %.1f m away and reacted" % [r.name, gap])
		var want := Vector3(here.x - r.position.x, 0.0, here.z - r.position.z).normalized()
		assert_gt((r.call("facing") as Vector3).dot(want), 0.99, "%s turned to face her" % r.name)
	assert_gt(far, 0, "somebody in the hall is too far off to notice")


func test_nobody_near_means_no_reaction_and_no_cooldown_spent() -> void:
	# Out in the middle of nowhere, far beyond the hall.
	assert_eq(int(hall.call("react", &"cheer", 9.0, hall.to_global(Vector3(0, 0, 500)))), 0)
	assert_gt(int(hall.call("react", &"cheer", 9.0, _beside_first())), 0,
		"a reaction nobody saw does not start the cooldown")


func test_a_cheer_pops_a_star_and_throws_confetti() -> void:
	var r: Node3D = (hall.call("regulars") as Array)[0]
	hall.call("react", &"cheer", 9.0, _beside_first())
	# The first regular reacts with no delay: the pop lands on the next tween step.
	await get_tree().process_frame
	await get_tree().process_frame
	assert_not_null(r.get_node_or_null(^"ReactIcon"), "a star over her head")
	assert_not_null(r.get_node_or_null(^"Confetti"), "and confetti")
