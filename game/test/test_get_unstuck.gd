extends GutTest
## "Get unstuck" in the pause menu, where the valley is folded away (ranch.gd unstick()): by the fingerpost she stood in
## nothing, still in Las Pegasus by its own word, and could only load.

const RanchScene := preload("res://world/ranch.tscn")

var ranch: Node3D


class Far extends Node3D:
	var inside := true


func before_all() -> void:
	ranch = RanchScene.instantiate()
	add_child(ranch)
	await wait_for_signal(ranch.gate_report_finished, 120.0)


func after_all() -> void:
	if ranch != null and is_instance_valid(ranch):
		ranch.free()


func test_in_a_far_place_it_is_where_that_place_set_her_down() -> void:
	var was: Variant = ranch.get("_vegas")
	var far := Far.new()
	ranch.add_child(far)
	ranch.set("_vegas", far)
	var player: Node3D = ranch.get("player")
	var port := Vector3(-5200.0, 260.0, 96.0)
	ranch.call("_place_player", port, 0.0)
	ranch.call("_note_place", far)
	player.global_position = port + Vector3(14.0, 1.0, -30.0)
	ranch.call("unstick")
	assert_lt(player.global_position.distance_to(port), 0.5, "back at the port")
	# The next room is where it set her down last.
	ranch.call("_place_player", port + Vector3(0, 0, -80.0), 0.0)
	player.global_position = port + Vector3(3.0, 0, -90.0)
	ranch.call("unstick")
	assert_lt(player.global_position.distance_to(port + Vector3(0, 0, -80.0)), 0.5, "in the hall, not the port")
	# And home again it is the fingerpost.
	far.inside = false
	ranch.call("unstick")
	assert_lt(player.global_position.length(), 300.0, "in the valley")
	ranch.set("_vegas", was)
	far.queue_free()
