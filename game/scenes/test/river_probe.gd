extends SceneTree
## WHERE THE VALLEY'S WATER IS, AND WHO STANDS IN IT. Lists every drawn mesh whose name or
## material reads as water with its box, then every spawned pony whose spot is over one of its
## triangles and under its surface.   RIVER_DONE
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = (load("res://world/ranch.tscn") as PackedScene).instantiate()
	root.add_child(ranch)
	for i in 240:
		await physics_frame
	var tris: Array = []
	for mi: MeshInstance3D in ranch.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			var o := mi.get_active_material(s)
			var names := (String(mi.name) + "|" + (m.resource_name if m else "") + "|" + (m.resource_path.get_file() if m else "") + "|" + (o.resource_name if o else "")).to_lower()
			if not ("water" in names or "river" in names or "lake" in names):
				continue
			var box := mi.global_transform * mi.mesh.get_aabb()
			print("RIVER_MESH %s surf=%d at=%s size=%s vis=%s" % [names, s, box.position.snapped(Vector3.ONE * 0.1), box.size.snapped(Vector3.ONE * 0.1), mi.is_visible_in_tree()])
			if "fall" in names or box.size.y > 12.0:
				continue
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			for k in range(0, idx.size(), 3):
				tris.append([mi.global_transform * v[idx[k]], mi.global_transform * v[idx[k + 1]], mi.global_transform * v[idx[k + 2]]])
	print("RIVER_TRIS %d" % tris.size())
	var n := 0
	for p: Node3D in ranch.get("spawner").call("get_spawned"):
		n += 1
		for t: Array in tris:
			var q := Vector2(p.global_position.x, p.global_position.z)
			if Geometry2D.point_is_inside_triangle(q, Vector2(t[0].x, t[0].z), Vector2(t[1].x, t[1].z), Vector2(t[2].x, t[2].z)):
				var depth: float = (t[0].y + t[1].y + t[2].y) / 3.0 - p.global_position.y
				if depth > -0.05:
					print("RIVER_WET %s at %s depth %.2f" % [p.name, p.global_position.snapped(Vector3.ONE * 0.1), depth])
					break
	print("RIVER_PONIES %d" % n)
	print("RIVER_DONE")
	quit()
