extends GutTest
## systems/stands_at.gd: greeted as often as you like, she comes down to the ground again.

const PenScript := preload("res://world/pen.gd")
const Stands := preload("res://systems/stands_at.gd")

var body: Node3D
var vis: Node3D
var pen: Node3D


func before_each() -> void:
	body = Node3D.new()
	vis = Node3D.new()
	vis.name = "Visuals"
	body.add_child(vis)
	add_child_autofree(body)
	pen = PenScript.new()
	add_child_autofree(pen)


func test_greeted_again_and_again() -> void:
	for i in 8:
		pen.call("_hop", body, 0.0)
		await wait_seconds(0.11)
	await wait_seconds(0.9)
	assert_almost_eq(vis.position.y, 0.0, 0.001)


func test_greeted_while_she_is_up_on_her_thing() -> void:
	Stands.stand(vis, 0.6, 0.05)
	await wait_seconds(0.15)
	assert_almost_eq(vis.position.y, 0.6, 0.001)
	pen.call("_hop", body, 0.0)
	await wait_seconds(0.9)
	assert_almost_eq(vis.position.y, 0.6, 0.001, "down on it again")
	pen.call("_hop", body, 0.0)
	await wait_seconds(0.1)
	Stands.stand(vis, 0.0, 0.05)
	await wait_seconds(0.9)
	assert_almost_eq(vis.position.y, 0.0, 0.001, "and off it, to the ground")


func test_she_does_hop() -> void:
	pen.call("_hop", body, 0.0)
	var top := 0.0
	for i in 30:
		await wait_physics_frames(1)
		top = maxf(top, vis.position.y)
	assert_gt(top, 0.3)
