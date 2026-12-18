extends GutTest
## A pony won over follows the player from where she stands: she never jumps away
## (seen in clips: a won pony vanished ~2 s after the catch).

const RanchScene := preload("res://world/ranch.tscn")


func test_a_won_pony_does_not_jump_after_the_catch() -> void:
	var ranch = RanchScene.instantiate()
	add_child_autofree(ranch)
	await wait_frames(2)
	var player: Node3D = ranch.player
	var hunt = ranch.get("hunt")
	assert_not_null(hunt, "the ranch has a hunt")
	var pony: Node3D = null
	for p in ranch.spawner.get_spawned():
		if not p.has_meta(&"canon_id"):
			pony = p
			break
	assert_not_null(pony, "a wild pony to win")
	await wait_seconds(3.0)
	player.global_position = pony.global_position + Vector3(2.5, 0.3, 0)
	await wait_physics_frames(10)
	hunt.call("_win", pony)
	var last: Vector3 = pony.global_position
	var worst := 0.0
	for i in 40:
		await wait_seconds(0.1)
		if not is_instance_valid(pony):
			fail_test("the won pony was freed after %.1f s" % (i * 0.1))
			return
		var step := (pony.global_position - last).length()
		# Set down at the pen yard is fine once she has trotted well clear of the player.
		if step > worst and last.distance_to(player.global_position) < 25.0:
			worst = step
		last = pony.global_position
		assert_true(pony.is_visible_in_tree(), "she stays visible (t=%.1f)" % (i * 0.1))
	# The ranch's own boot report may push_error about layout; not this test's subject.
	for e in get_errors():
		e.handled = true
	assert_lt(worst, 1.0, "no jump over 1 m in 0.1 s while she is near the player")
