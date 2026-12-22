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
		Vector3.BACK, Vector3.RIGHT, fx)
	t.kill()
	assert_false(mark.visible)
	assert_true(visuals.visible)
