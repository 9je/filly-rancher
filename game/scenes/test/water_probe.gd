extends SceneTree
## GROUND SURFACE PROBE (headless, docs/MAP_AUDIT.md M16): where a ground.glb surface whose
## material name contains --mat=<a,b> lies inside the walls, per 8 m cell, with its height over
## the walkable ground. Default: water and the dev textures.
const DIR := "res://assets/converted/rnl/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var want: PackedStringArray = ["water", "dev_", "nodraw", "fl_wall", "canterlot"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mat="):
			want = a.substr(6).split(",")
	var g := (load(DIR + "ground.glb") as PackedScene).instantiate() as Node3D
	root.add_child(g)
	await process_frame
	var rw := RnlWorld.new()
	rw._load_heights()
	for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		for si in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(si)
			if m == null:
				continue
			var hit := false
			for w in want:
				if m.resource_name.contains(w):
					hit = true
			if not hit:
				continue
			if OS.get_cmdline_user_args().has("--grid"):
				var am := ArrayMesh.new()
				am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(si))
				var tm := am.generate_triangle_mesh()
				var inv := mi.global_transform.affine_inverse()
				for z in range(-150, 151, 10):
					var row := ""
					for x in range(-150, 151, 10):
						var r := tm.intersect_ray(inv * Vector3(x, 100, z), inv.basis * Vector3.DOWN)
						if r.is_empty():
							row += "   . "
						else:
							var wy: float = (mi.global_transform * Vector3(r.position)).y
							var d := wy - rw.height_at(x, z)
							row += " %+4.1f" % d if d > -0.5 else "   - "
					print("  z=%4d %s" % [z, row])
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var xf := mi.global_transform
			var cells := {}
			var n := idx.size() if idx.size() > 0 else v.size()
			for t in range(0, n, 3):
				var c := Vector3.ZERO
				for j in 3:
					c += xf * v[idx[t + j] if idx.size() > 0 else t + j]
				c /= 3.0
				if absf(c.x) > 170.0 or absf(c.z) > 170.0:
					continue
				var k := Vector2i(floori(c.x / 8.0), floori(c.z / 8.0))
				cells[k] = "%.2f" % (c.y - rw.height_at(c.x, c.z))
			print("SURF %s s%d %s tris_in=%d" % [mi.name, si, m.resource_name, cells.size()])
			var ks := cells.keys()
			ks.sort()
			for k: Vector2i in ks.slice(0, 40):
				print("  cell (%d, %d) dy %s" % [k.x * 8, k.y * 8, cells[k]])
	print("SURF_PROBE_OK")
	quit(0)
