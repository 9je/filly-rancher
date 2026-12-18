extends GutTest
## The valley's place beds (systems/area_ambience.gd): where each place is heard, when, and
## what the ground under her hooves is called. Reads only; nothing is played.

const AreaScript := preload("res://systems/area_ambience.gd")
const SoundScript := preload("res://systems/sound.gd")


func _area() -> AreaAmbience:
	var a: AreaAmbience = AreaScript.new()
	add_child_autofree(a)
	return a


func test_every_place_bed_is_a_real_looping_ambient_entry_under_the_floor() -> void:
	for place: StringName in AreaScript.AREA_BEDS.keys():
		var row: Dictionary = AreaScript.AREA_BEDS[place]
		var id := StringName(row.bed)
		assert_true(SoundScript.LIBRARY.has(id), "%s: '%s' not in LIBRARY" % [place, id])
		var entry: Dictionary = SoundScript.LIBRARY[id]
		assert_eq(StringName(entry.bus), SoundScript.BUS_AMBIENT)
		assert_true(bool(entry.loop))
		assert_lt(float(row.volume_db), 0.0, "%s must sit under the phase bed" % place)
		assert_eq((row.phases as Array).size(), 4)


func test_each_place_is_itself_at_its_centre() -> void:
	var a := _area()
	for place: StringName in AreaScript.AREAS.keys():
		var c: Vector2 = AreaScript.AREAS[place].centre
		var w := a.weights_at(c)
		assert_almost_eq(float(w[place]), 1.0, 0.001, "%s at its centre" % place)
		if place != &"lake":
			assert_almost_eq(float(w[&"meadow"]), 0.0, 0.001, "no larks in the %s" % place)


func test_the_open_meadow_hears_larks_and_no_town() -> void:
	var a := _area()
	var w := a.weights_at(Vector2(-30.0, -96.0))
	assert_almost_eq(float(w[&"meadow"]), 1.0, 0.001)
	assert_almost_eq(float(w[&"town"]), 0.0, 0.001)


func test_walking_from_ranch_to_town_crossfades() -> void:
	var a := _area()
	var mid := a.weights_at(Vector2(-40.0, -15.0))
	assert_lt(float(mid[&"town"]), 1.0)
	assert_lt(float(mid[&"ranch"]), 1.0)


func test_the_town_falls_quiet_at_night_and_the_casino_mutes_every_place() -> void:
	assert_eq(AreaScript.phase_gain(&"town", 3), 0.0)
	assert_eq(AreaScript.phase_gain(&"river", 3), 1.0)
	assert_eq(AreaScript.phase_gain(&"town", -1), 1.0, "no clock yet counts as day")
	var a := _area()
	var t := a.targets(AreaScript.AREAS[&"town"].centre, 1, &"casino")
	for place: StringName in t.keys():
		assert_eq(float(t[place]), 0.0)


func test_the_brook_is_loudest_at_the_water() -> void:
	var a := _area()
	assert_eq(a.river_weight(Vector2.ZERO), 0.0, "no valley, no river")
	var cells := {}
	AreaScript._mark_triangle(cells, Vector2(0, 0), Vector2(30, 0), Vector2(0, 30))
	a._water = cells
	assert_almost_eq(a.river_weight(Vector2(3, 3)), 1.0, 0.001)
	assert_eq(a.river_weight(Vector2(80, 80)), 0.0)
	var mid := a.river_weight(Vector2(-8, 5))
	assert_gt(mid, 0.0)
	assert_lt(mid, 1.0)


func test_ground_materials_name_their_hoofstep_set() -> void:
	assert_eq(AreaScript.surface_for_material("materials/grass/rnl_ponyville_grass04"), &"hoof_grass")
	assert_eq(AreaScript.surface_for_material("materials/dirt/rnl_ponyville_cartoon_dirt_02"), &"hoof_dirt")
	assert_eq(AreaScript.surface_for_material("materials/mlp_canterlot/canterlot_stonefloorpath_light2"), &"hoof_stone")
	assert_eq(AreaScript.surface_for_material("materials/concrete/rnl_ponyville_cartoon_concrete"), &"hoof_stone")
	assert_eq(AreaScript.surface_for_material("materials/mlp/mlp_woodfloor"), &"hoof_wood")
	assert_eq(AreaScript.surface_for_material("materials/mlp/school/stareplank"), &"hoof_wood")
	assert_eq(AreaScript.surface_for_material("materials/turbo/white"), &"")
	for s: StringName in [&"hoof_grass", &"hoof_dirt", &"hoof_stone", &"hoof_wood"]:
		assert_true(SoundScript.LIBRARY.has(s))


func test_a_tagged_ground_mesh_is_read_by_the_player() -> void:
	var world := Node3D.new()
	var ground := Node3D.new()
	ground.name = "Ground"
	world.add_child(ground)
	var mi := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.BACK])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.resource_name = "materials/dirt/rnl_ponyville_cartoon_dirt_02"
	mesh.surface_set_material(0, mat)
	mi.mesh = mesh
	ground.add_child(mi)
	var body := StaticBody3D.new()
	mi.add_child(body)
	add_child_autofree(world)
	assert_eq(AreaScript.tag_ground(world), 1)
	assert_eq(PlayerScriptRef.surface_for(body, Vector3.ZERO, &"hoof_grass"), &"hoof_dirt")


const PlayerScriptRef := preload("res://actors/player/player.gd")
