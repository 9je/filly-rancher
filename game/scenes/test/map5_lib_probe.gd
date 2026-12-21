extends SceneTree
## Map fix pass (playtest 2026-12-20 M1/M2): every RnL props-library mesh's surfaces, with their
## material name, albedo texture (or none) and the surface's local bounds, so door surfaces and
## untextured materials can be read off. Prints LIBPROBE lines, then LIBPROBE_OK.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var file := "props_lib"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--glb="):
			file = a.substr(6)
	var lib := (load("res://assets/converted/rnl/%s.glb" % file) as PackedScene).instantiate() as Node3D
	for mi: MeshInstance3D in lib.find_children("*", "MeshInstance3D", true, false):
		var key := String(mi.name) if not String(mi.name).begins_with("Mesh") else String(mi.get_parent().name)
		var m := mi.mesh
		for i in m.get_surface_count():
			var mat := m.surface_get_material(i)
			var tex := "-"
			var flags := ""
			if mat is BaseMaterial3D:
				flags = "cull=%d tr=%d col=%s" % [(mat as BaseMaterial3D).cull_mode,
					(mat as BaseMaterial3D).transparency, (mat as BaseMaterial3D).albedo_color.to_html(false)]
				var t := (mat as BaseMaterial3D).albedo_texture
				tex = t.resource_path.get_file() if t != null else "NONE"
				if t != null and t.resource_path == "":
					tex = "embedded%dx%d" % [t.get_width(), t.get_height()]
			var arr := m.surface_get_arrays(i)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var lo := Vector3.INF
			var hi := -Vector3.INF
			for p in v:
				lo = lo.min(p)
				hi = hi.max(p)
			var uv: Variant = arr[Mesh.ARRAY_TEX_UV]
			print("LIBPROBE %s | s%d | %s | tex=%s | %s | uv=%s | lo=%s hi=%s | n=%d" % [key, i,
				mat.resource_name if mat != null else "NULL", tex, flags, "y" if uv != null else "n",
				lo.snapped(Vector3.ONE * 0.01), hi.snapped(Vector3.ONE * 0.01), v.size()])
	print("LIBPROBE_OK")
	quit()
