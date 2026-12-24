extends GutTest
## Cloudsdale (world/cloudsdale.gd, world/cloud_shift.gd): the parts that can be wrong without anypony seeing it.

const WorldStateScript := preload("res://systems/world_state.gd")
const ShiftScript := preload("res://world/cloud_shift.gd")
const StationsScript := preload("res://world/cloud_stations.gd")
const SnowScript := preload("res://world/snow_day.gd")


func test_an_ordered_day_is_that_day_and_no_other() -> void:
	var w: Object = WorldStateScript.new(7)
	if w is Node:
		add_child_autofree(w)
	w.call("order", [3, WorldStateScript.Weather.CLEAR, true])
	w.call("set_elapsed", WorldStateScript.CYCLE_SECONDS * 2.0 + 200.0)
	assert_false(w.call("snowing"), "not the day before")
	for phase_at: float in [20.0, 200.0, 700.0, 900.0]:
		w.call("set_elapsed", WorldStateScript.CYCLE_SECONDS * 3.0 + phase_at)
		assert_true(w.call("snowing"))
		assert_eq(w.call("weather"), WorldStateScript.Weather.CLEAR, "clear all the way through, so it can be seen")
	w.call("set_elapsed", WorldStateScript.CYCLE_SECONDS * 4.0 + 10.0)
	assert_false(w.call("snowing"), "gone by the next dawn")


func test_every_load_is_a_day() -> void:
	for kind: StringName in StationsScript.LOADS:
		assert_true(ShiftScript.LOADS.has(kind), kind)
	assert_eq(ShiftScript.LOADS.values().filter(func(v: Array) -> bool: return v[1]).size(), 1, "one of them is snow")


func test_a_flake_is_the_same_one_in_any_order() -> void:
	var a := [[1, 0], [2, 2], [4, 1], [2, 2], [0, 0]]
	var b := [[2, 2], [0, 0], [2, 2], [1, 0], [4, 1]]
	assert_eq(StationsScript.name_of(a), StationsScript.name_of(b))
	b[0] = [2, 1]
	assert_ne(StationsScript.name_of(a), StationsScript.name_of(b))
	assert_eq(SnowScript.arms_of(StationsScript.name_of(a)).size(), 5)


func test_how_high_is_how_far_out() -> void:
	assert_eq(StationsScript.band_of(1.15), 0)
	assert_eq(StationsScript.band_of(2.0), 1)
	assert_eq(StationsScript.band_of(3.4), 2)


func test_a_spark_goes_from_one_to_the_next() -> void:
	var at: Array[Vector3] = [Vector3.ZERO, Vector3(4, 0, 0), Vector3(8, 0, 0), Vector3(14, 0, 0)]
	assert_eq(StationsScript.linked(at, 0, 4.3).size(), 3, "through the middle one")
	assert_eq(StationsScript.linked(at, 3, 4.3).size(), 1)


func test_the_last_color_stops_short() -> void:
	var on := Node3D.new()
	add_child_autofree(on)
	var cs: Array[Color] = [Color.RED, Color.GREEN, Color.BLUE]
	ShiftScript.arc(on, cs, 10.0, 1.0, 0.0)
	assert_eq(on.get_child_count(), 3)
	var right := func(i: int) -> float: return (on.get_child(i) as MeshInstance3D).mesh.get_aabb().end.x
	assert_gt(right.call(0), 10.5, "the others reach the ground")
	assert_lt(right.call(2), 6.0, "it does not")
	var whole := Node3D.new()
	add_child_autofree(whole)
	ShiftScript.arc(whole, cs, 10.0, 1.0, 0.0, true)
	assert_gt((whole.get_child(2) as MeshInstance3D).mesh.get_aabb().end.x, 12.5, "ours does")


func test_the_valley_below_has_its_hills_and_its_photograph() -> void:
	var ranch: Node3D = autofree(Node3D.new())
	var city: Node3D = add_child_autofree(preload("res://world/cloudsdale.gd").new())
	city.set("ranch", ranch)
	var root := Node3D.new()
	city.add_child(root)
	city.set("_root", root)
	city.call("_ask_valley")
	city.call("_valley_below")
	var below := root.get_node("Below") as MeshInstance3D
	assert_gt(below.mesh.get_aabb().size.y, 5.0, "it has hills")
	assert_not_null((below.material_override as ShaderMaterial).get_shader_parameter(&"photo"), "and its colors")
