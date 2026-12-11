extends GutTest
## SPIKE'S BONG (owner 2026-12-11): once, the first time she asks him after dark.

const SpikeBongScript := preload("res://world/spike_bong.gd")
const SpikeActorScript := preload("res://world/spike_actor.gd")


class FakeStory:
	var flags := {}
	func has_flag(k: StringName) -> bool:
		return flags.has(k)


func test_it_is_due_once_and_only_after_dark() -> void:
	var s := FakeStory.new()
	assert_false(SpikeBongScript.due(s, false), "not by day")
	assert_true(SpikeBongScript.due(s, true))
	s.flags[SpikeBongScript.FLAG] = true
	assert_false(SpikeBongScript.due(s, true), "only once")


func test_the_piece_has_its_parts() -> void:
	var b: Node3D = autofree(SpikeBongScript.build())
	assert_not_null(b.get_node_or_null(^"Bowl"))
	assert_gte(b.get_child_count(), 7)


func test_spike_pulls_it_out_and_puts_it_away() -> void:
	var spike: Node3D = SpikeActorScript.new()
	add_child_autofree(spike)
	await get_tree().process_frame
	spike.call("bong_out")
	var b: Node3D = spike.call("bong")
	assert_not_null(b)
	await wait_seconds(0.7)
	assert_between(b.scale.y, SpikeBongScript.SIZE_MIN, SpikeBongScript.SIZE_MAX, "about half his height")
	spike.call("red_eyes", true)
	spike.call("bong_away")
	assert_null(spike.call("bong"))
	await wait_seconds(0.5)
	assert_false(is_instance_valid(b), "gone after")


func test_it_stands_on_the_ground_with_the_mouthpiece_at_the_lips() -> void:
	var lips := Vector3(0.01, 0.45, 0.38)
	var t := SpikeBongScript.standing(lips)
	assert_almost_eq(t.origin.y, 0.0, 0.0001, "on the ground, not floating")
	var mouth := t * Vector3(0.0, SpikeBongScript.MOUTH_Y, 0.0)
	assert_almost_eq(mouth.distance_to(lips), 0.0, 0.001)


func test_the_wand_lighter_reaches_and_its_flame_waits() -> void:
	var l: Node3D = autofree(SpikeBongScript.lighter(0.3))
	assert_false((l.get_node(^"Flame") as Node3D).visible)
	assert_almost_eq((l.get_node(^"Flame") as Node3D).position.y, 0.312, 0.01, "flame at the far end")
