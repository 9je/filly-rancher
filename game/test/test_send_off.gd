extends GutTest
## The goodbye at Sunny Acres (world/send_off.gd): what it takes of her colors, and that nothing
## but she herself is on her when she goes.
const SendOffScript := preload("res://world/send_off.gd")


func test_a_named_ponys_own_colors_are_thrown() -> void:
	var body := Node3D.new()
	add_child_autofree(body)
	var c: Array[Color] = SendOffScript._colors(body, ["fdf5a9", "f7b9d4"])
	assert_eq(c.size(), 3)
	assert_eq(c[0], Color.html("fdf5a9"))
	assert_eq(c[1], Color.html("f7b9d4"))
	assert_eq(SendOffScript._colors(body, []).size(), 3, "nopony is colorless")


func test_marks_over_her_head_go() -> void:
	var host := Node3D.new()
	add_child_autofree(host)
	var body := Node3D.new()
	host.add_child(body)
	var visuals := Node3D.new()
	visuals.name = "Visuals"
	body.add_child(visuals)
	var mark := Node3D.new()
	body.add_child(mark)
	var star := MeshInstance3D.new()
	mark.add_child(star)
	star.position.y = 2.3
	var fx: Array[Node] = []
	var t := SendOffScript._act(host, {"body": body, "spot": Vector3.ZERO, "family": "The Willowbys"},
		Vector3.BACK, Vector3.RIGHT, fx, Vector3(0, 4, -2), 0.0)
	t.kill()
	assert_false(mark.visible)
	assert_true(visuals.visible)


## Two of them sent while something else is on: each keeps her own goodbye, and you are drawn again after them.
func test_queued_goodbyes_wait_for_their_own_film() -> void:
	var cin := Cinematic.shared(get_tree())
	var host := Node3D.new()
	add_child_autofree(host)
	var you := Node3D.new()
	host.add_child(you)
	var on := []
	cin.play([{"from": Vector3(0, 1, 5), "look": Vector3.ZERO, "time": 0.2}], {"host": host})
	var bodies: Array[Node3D] = []
	for i in 2:
		var body := Node3D.new()
		host.add_child(body)
		bodies.append(body)
		SendOffScript.play(host, [{"body": body, "family": ""}], Vector3.ZERO, Vector3.BACK, Callable(), you, true)
	for i in 2:
		await wait_for_signal(cin.finished, 8.0)
		await wait_process_frames(2)
		on.append([is_instance_valid(bodies[0]), is_instance_valid(bodies[1])])
	assert_eq(on, [[true, true], [false, true]])
	await wait_for_signal(cin.finished, 12.0)
	await wait_process_frames(3)
	assert_false(is_instance_valid(bodies[1]))
	assert_true(you.visible)
