extends GutTest
## The grass that stands lies down under what is put on it, and nowhere else (world/meadow_grass.gd).
const Grass := preload("res://world/meadow_grass.gd")


func _field() -> Node3D:
	var g: Node3D = Grass.new()
	g._wide = int(RnlLayout.BOUNDS.size.x / Grass.CELL)
	g._deep = int(RnlLayout.BOUNDS.size.y / Grass.CELL)
	g._under.resize(g._wide * g._deep)
	g._grows.resize(g._wide * g._deep * 4)
	g._grows.fill(255)
	g._high.resize(g._wide * g._deep)
	add_child_autofree(g)
	g.set_process(false)
	return g


func _board(size: Vector3, at: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	(m.mesh as BoxMesh).size = size
	add_child_autofree(m)
	m.position = at
	return m


func test_a_board_on_the_ground_presses_it_down() -> void:
	var g := _field()
	assert_eq(g.cells_under(_board(Vector3(2, 0.2, 1), Vector3(0, 0.1, 0))).size(), 32, "2 x 1 m in cells of 25 cm")
	var leaning := _board(Vector3(2, 1, 0.2), Vector3(0, 0.1, 0))
	leaning.rotation.x = -PI / 2
	assert_eq(g.cells_under(leaning).size(), 32, "a wall lying on its back too")


func test_a_tall_or_hanging_thing_does_not() -> void:
	var g := _field()
	assert_eq(g.cells_under(_board(Vector3(2, 3, 2), Vector3(0, 1.5, 0))).size(), 0)
	assert_eq(g.cells_under(_board(Vector3(2, 0.2, 2), Vector3(0, 2, 0))).size(), 0)


func test_it_stands_up_again_when_the_thing_is_gone() -> void:
	var g := _field()
	var m := _board(Vector3(2, 0.2, 1), Vector3(0, 0.1, 0))
	g._came(m)
	for i in 3:
		g._look_under()
	assert_eq(g._under.count(1), 32)
	m.visible = false
	g._look_under()
	assert_eq(g._under.count(1), 0)


## A rug put down in a valley of thousands of things waited seconds for its turn, and the grass stood through it.
func test_what_is_new_does_not_wait_its_turn() -> void:
	var g := _field()
	for i in 3000:
		g._came(_board(Vector3(0.1, 3, 0.1), Vector3(40, 0, 40)))
	g._up = true
	g._came(_board(Vector3(2, 0.2, 1), Vector3(0, 0.1, 0)))
	for i in 4:
		g._look_under()
	assert_eq(g._under.count(1), 32)


func test_every_cell_of_the_map_is_there() -> void:
	assert_true(FileAccess.file_exists(Grass.MAP) and FileAccess.file_exists(Grass.HEIGHT))
	var cells := int(RnlLayout.BOUNDS.size.x / Grass.CELL) * int(RnlLayout.BOUNDS.size.y / Grass.CELL)
	assert_eq(FileAccess.get_file_as_bytes(Grass.HEIGHT).size(), cells * 2)
