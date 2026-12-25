extends GutTest
## Where a scene leaves its cast (systems/after_scene.gd, homeward.gd). Owner, 2026-12-24: "make like where ponies are
## before they and after they enter the cutscene make sense".
const AfterSceneScript := preload("res://systems/after_scene.gd")

var cam: Camera3D
var stage: Node3D


func before_each() -> void:
	stage = Node3D.new()
	add_child_autofree(stage)
	cam = Camera3D.new()
	add_child_autofree(cam)
	cam.global_position = Vector3(0, 1.4, 6)
	cam.look_at(Vector3(0, 0.8, 0))
	cam.current = true


func _her() -> StageActor:
	return StageActor.spawn(stage, &"pinkiepie", Vector3.ZERO, 0.0)


func _off(a: Node) -> Node:
	return a.get_node_or_null(^"Homeward")


func test_her_set_is_struck_and_she_walks_off_till_nopony_looks() -> void:
	var a := _her()
	await wait_physics_frames(2)
	var was := AfterSceneScript.seen(get_tree(), cam)
	assert_true(was.has(&"pinkiepie"), "in the last picture")
	stage.queue_free()
	AfterSceneScript.go_on(get_tree(), was)
	await wait_physics_frames(3)
	assert_false(is_instance_valid(a))
	a = get_tree().get_first_node_in_group(&"goes_home").get_parent()
	assert_true(a.body.is_inside_tree() and a.is_visible_in_tree(), "still there")
	assert_almost_eq(a.global_position.length(), 0.0, 0.2, "where the film left her")
	assert_not_null(_off(a))
	await wait_seconds(1.6)
	assert_gt(a.global_position.length(), 0.5, "on her way")
	cam.look_at(cam.global_position + Vector3(0, 0, 5))
	await wait_physics_frames(4)
	assert_false(is_instance_valid(a), "you turned round, and she is home")


func test_the_next_film_does_not_find_her_there() -> void:
	var a := _her()
	await wait_physics_frames(2)
	var was := AfterSceneScript.seen(get_tree(), cam)
	stage.queue_free()
	AfterSceneScript.go_on(get_tree(), was)
	get_tree().call_group(&"goes_home", &"strike")
	await wait_physics_frames(3)
	assert_false(is_instance_valid(a))
	assert_eq(get_tree().get_nodes_in_group(&"goes_home").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size(), 0)


func test_one_freed_by_herself_goes_home_too() -> void:
	var a := _her()
	await wait_physics_frames(2)
	var was := AfterSceneScript.seen(get_tree(), cam)
	a.queue_free()
	AfterSceneScript.go_on(get_tree(), was)
	await wait_physics_frames(20)
	assert_eq(get_tree().get_nodes_in_group(&"goes_home").size(), 1)
	get_tree().call_group(&"goes_home", &"strike")
	await wait_physics_frames(3)


func test_a_mark_too_far_to_walk_to_is_taken_when_nopony_looks() -> void:
	var a := _her()
	await wait_physics_frames(2)
	var was := AfterSceneScript.seen(get_tree(), cam)
	a.global_position = Vector3(-30, 0, 20)
	AfterSceneScript.go_on(get_tree(), was)
	assert_almost_eq(a.global_position.length(), 0.0, 0.01, "not gone from in front of you")
	cam.look_at(cam.global_position + Vector3(5, 0, 0))
	await wait_physics_frames(4)
	assert_almost_eq(a.global_position, Vector3(-30, 0, 20), Vector3.ONE * 0.05, "on her mark")
	assert_null(_off(a))


func test_her_story_has_her_at_once() -> void:
	var a := _her()
	await wait_physics_frames(2)
	var was := AfterSceneScript.seen(get_tree(), cam)
	a.global_position = Vector3(-30, 0, 20)
	AfterSceneScript.go_on(get_tree(), was)
	await wait_physics_frames(3)
	a.global_position = Vector3(4, 0, -4)
	await wait_physics_frames(3)
	assert_null(_off(a))
	assert_almost_eq(a.global_position, Vector3(4, 0, -4), Vector3.ONE * 0.01)


func test_a_painted_one_beside_her_does_not_stop_it() -> void:
	var a := _her()
	var painted := StageActor.spawn(self, &"pokeypierce", a.global_position + Vector3(1.5, 0, 0))
	autofree(painted)
	painted.twin = true
	await wait_physics_frames(2)
	var was := AfterSceneScript.seen(get_tree(), cam)
	a.queue_free()
	AfterSceneScript.go_on(get_tree(), was)
	assert_eq(get_tree().get_nodes_in_group(&"goes_home").size(), 1)
	get_tree().call_group(&"goes_home", &"strike")
	await wait_physics_frames(3)
