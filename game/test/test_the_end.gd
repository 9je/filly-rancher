extends GutTest
## THE TWO ENDS (world/the_fall.gd, world/more_acres.gd, ui/end_credits.gd): what can be told without playing them.

const Fall := preload("res://world/the_fall.gd")
const More := preload("res://world/more_acres.gd")
const Chop := preload("res://world/chop.gd")
const Night := preload("res://world/last_night.gd")
const Credits := preload("res://ui/end_credits.gd")
const Board := preload("res://world/heist_board.gd")


func test_a_house_in_pieces_is_still_all_of_it() -> void:
	var house := Node3D.new()
	add_child_autofree(house)
	house.position = Vector3(3, 1, -2)
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(4, 4, 4)
	box.subdivide_width = 3
	box.subdivide_height = 3
	mi.mesh = box
	house.add_child(mi)
	var under := Node3D.new()
	add_child_autofree(under)
	var bits := Chop.cut(house, house, under, func(p: Vector3) -> Variant: return "left" if p.x < 0.0 else "right")
	assert_eq(bits.size(), 2)
	var tris := 0
	var all := AABB()
	for n: MeshInstance3D in bits.values():
		tris += n.mesh.get_faces().size() / 3
		var b := n.global_transform * n.get_aabb()
		all = b if all.size == Vector3.ZERO else all.merge(b)
	assert_eq(tris, mi.mesh.get_faces().size() / 3)
	var was := mi.global_transform * mi.get_aabb()
	assert_almost_eq(all.position, was.position, Vector3.ONE * 0.01)
	assert_almost_eq(all.end, was.end, Vector3.ONE * 0.01)


func test_everypony_who_comes_has_a_place_of_her_own() -> void:
	for i in Fall.MOST_PALS:
		assert_gt(Fall.place(i).distance_to(Fall.YOU), 1.2, "not in you")
		for j in i:
			assert_gt(Fall.place(i).distance_to(Fall.place(j)), 1.2, "%d and %d" % [i, j])


func test_a_house_comes_up_and_stays_up() -> void:
	assert_lt(More.rise(0.0).y, 0.01)
	assert_eq(More.rise(1.0), Vector3.ONE)
	assert_eq(More.rise(INF), Vector3.ONE)
	assert_lt(More.rise(-INF).y, 0.01)


func test_the_names_are_their_names_and_nopony_is_left_out() -> void:
	assert_eq(Night.names_of(["trixie", "nosuchpony"]), ["Trixie", "Nosuchpony"])
	var c := Credits.make([["Home", ["Pinkie Pie"]], ["In the rainbow", []]])
	assert_has(c.get("rows"), "# Home")
	assert_does_not_have(c.get("rows"), "# In the rainbow", "nopony lost: no heading over nothing")
	assert_eq((c.get("rows") as Array)[-1], "Thank you for playing.")
	add_child_autofree(c)
	assert_between(float(c.call("seconds")), 10.0, 60.0)


func test_whoever_sat_down_hears_that_she_can_stop() -> void:
	for s in Board.STILL:
		assert_lt(s.length(), 40)


## Nothing else starts between the films of the end: ranch.gd mid_story() reads these by number.
func test_the_states_ranch_reads() -> void:
	const Last := preload("res://world/last_one.gd")
	assert_eq([Last.WALK, Last.BUSY, Last.OPEN, Last.IN, Last.DONE], [2, 3, 4, 5, 6])


## Begun an hour before morning, it is still night when the house comes down, and the same night.
func test_it_is_night_until_it_is_over() -> void:
	var clock := WorldState.new(7, 8.0 * 1200.0 + 1190.0)
	(load("res://world/last_night.gd") as GDScript).call("_night_enough", clock)
	clock.advance(240.0)
	assert_eq(clock.phase(), WorldState.Phase.NIGHT)
	assert_eq(clock.cycle_index(), 8)
	var noon := WorldState.new(7, 8.0 * 1200.0 + 300.0)
	(load("res://world/last_night.gd") as GDScript).call("_night_enough", noon)
	assert_eq(noon.elapsed(), 8.0 * 1200.0 + 300.0)
