extends SceneTree
func _initialize() -> void:
	var inst: Node3D = (load("res://assets/models/valley_rim.glb") as PackedScene).instantiate()
	for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi.mesh
		for si in m.get_surface_count():
			var a := m.surface_get_arrays(si)
			var idx = a[Mesh.ARRAY_INDEX]
			print("RIM mi=%s surf=%d verts=%d idx=%d" % [mi.name, si, (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), 0 if idx == null else (idx as PackedInt32Array).size()])
		print("RIM aabb=", mi.get_aabb(), " xf=", mi.transform.origin)
	for md in ClassDB.class_get_method_list("ImporterMesh"):
		if md.name == "generate_lods" or md.name == "add_surface":
			print("API ", md.name, " ", md.args.map(func(x): return x.name))
	quit(0)
