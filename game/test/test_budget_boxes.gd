extends GutTest
## WHAT THE DRAW BUDGET MAY NOT HIDE (systems/render_budget.gd, 2026-12-31): the engine counts a thing's distance from the middle
## of its box. The dragon's smoke, a trail, dust: their box lies elsewhere, comes later or is not told, and they were never seen.

const Budget := preload("res://systems/render_budget.gd")
var rb: Node


func before_each() -> void:
	rb = Budget.new()
	add_child_autofree(rb)


func _many(at: Vector3) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	n.multimesh = MultiMesh.new()
	n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	n.multimesh.mesh = BoxMesh.new()
	n.multimesh.instance_count = 3
	add_child_autofree(n)
	n.global_position = at
	return n


## Whatever stands anywhere in its box is drawn from as far as a thing of its size is.
func _seen_all_over(g: GeometryInstance3D, box: AABB, piece: float) -> void:
	var middle := g.global_transform * box.get_center()
	var corner := g.global_transform * box.end
	assert_true(g.visibility_range_end <= 0.0 or g.visibility_range_end >= middle.distance_to(corner) + piece - 0.1,
		"%s is hidden at %.0f, its corner is %.0f from its middle" % [g.get_class(), g.visibility_range_end, middle.distance_to(corner)])


func test_a_wide_box_of_its_own() -> void:
	var n := _many(Vector3.ZERO)
	n.custom_aabb = AABB(Vector3(-2000, -100, -2000), Vector3(4000, 200, 4000))
	rb._budget(n)
	_seen_all_over(n, n.custom_aabb, 32.0)


func test_dust_and_snow() -> void:
	for p: GeometryInstance3D in [GPUParticles3D.new(), CPUParticles3D.new()]:
		p.set("visibility_aabb", AABB(Vector3.ONE * -9, Vector3.ONE * 18))
		add_child_autofree(p)
		rb._budget(p)
		_seen_all_over(p, p.get("visibility_aabb"), 100.0)


func test_what_is_made_later() -> void:
	var n := MeshInstance3D.new()
	add_child_autofree(n)
	rb._budget(n)
	assert_eq(n.visibility_range_end, 0.0, "nothing in it: no reach yet")
	n.mesh = BoxMesh.new()
	(n.mesh as BoxMesh).size = Vector3(60, 1, 60)
	rb._grown()
	_seen_all_over(n, n.get_aabb(), 0.0)
	assert_true(n.is_in_group(Budget.GROUP), "and then it is budgeted as anything is")


func test_a_small_thing_is_still_let_go() -> void:
	var n := MeshInstance3D.new()
	n.mesh = BoxMesh.new()
	(n.mesh as BoxMesh).size = Vector3.ONE * 0.1
	add_child_autofree(n)
	rb._budget(n)
	assert_eq(n.visibility_range_end, 32.0)


func test_a_ribbon_that_grows() -> void:
	var n := MeshInstance3D.new()
	var im := ImmediateMesh.new()
	n.mesh = im
	add_child_autofree(n)
	rb._budget(n)
	for far: float in [0.2, 80.0]:
		im.clear_surfaces()
		im.surface_begin(Mesh.PRIMITIVE_LINES)
		im.surface_add_vertex(Vector3.ZERO)
		im.surface_add_vertex(Vector3(far, 0, 0))
		im.surface_end()
		for k in 3:
			rb._grown()
	_seen_all_over(n, n.get_aabb(), 30.0)
