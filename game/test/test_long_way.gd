extends GutTest
## world/pony_nav.gd: a route right across the valley ends where it was asked to. (2026-12-31, the watch: from her barn to the beach it ended
## 20 m short, on a cliff, and the gull who shows the way there flew her to it: the engine gives up after 4096 polygons.)
const Nav := preload("res://world/pony_nav.gd")
const N := 90
const CELL := 2.0


func test_a_way_right_across_ends_where_it_was_asked_to() -> void:
	var had := [Nav._map, Nav._ready_map, Nav._synced]
	# A field of 90 by 90 with a fence down the middle, open at one end only.
	var mesh := NavigationMesh.new()
	var pts := PackedVector3Array()
	for z in N + 1:
		for x in N + 1:
			pts.append(Vector3(x * CELL, 0, z * CELL))
	mesh.vertices = pts
	for z in N:
		for x in N:
			if x == 70 and z > 0:
				continue
			var i := z * (N + 1) + x
			mesh.add_polygon(PackedInt32Array([i, i + 1, i + N + 2, i + N + 1]))
	var map := NavigationServer3D.map_create()
	var region := NavigationServer3D.region_create()
	NavigationServer3D.map_set_active(map, true)
	NavigationServer3D.region_set_map(region, map)
	NavigationServer3D.region_set_navigation_mesh(region, mesh)
	for i in 120:
		await wait_physics_frames(1)
		if NavigationServer3D.map_get_iteration_id(map) > 0 and NavigationServer3D.map_get_closest_point(map, Vector3(171, 0, 171)).x > 160.0:
			break
	Nav._map = map
	Nav._ready_map = true
	Nav._synced = true
	var to := Vector3(171, 0, 171)
	var way := Nav.route(Vector3(3, 0, 171), to)
	assert_gt(way.size(), 2)
	assert_lt(way[-1].distance_to(to), 1.0, "ends at %s" % way[-1])
	Nav._map = had[0]
	Nav._ready_map = had[1]
	Nav._synced = had[2]
	NavigationServer3D.free_rid(region)
	NavigationServer3D.free_rid(map)
