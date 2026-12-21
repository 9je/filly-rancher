extends SceneTree
## Per prop mesh: triangles at full detail and at each generated LOD, and how many are placed
## (rnl placements). Prints PTRIS key tris lods=[..] placed=n total_k. Headless, no GPU.
func _initialize() -> void:
	var lib := (load("res://assets/converted/rnl/props_lib.glb") as PackedScene).instantiate() as Node3D
	var placed := {}
	var pf := FileAccess.open("res://assets/converted/rnl/placements.json", FileAccess.READ)
	if pf != null:
		var data: Variant = JSON.parse_string(pf.get_as_text())
		if data is Dictionary:
			for k in data:
				placed[k] = (data[k] as Array).size() if data[k] is Array else (data[k].get("xf", []) as Array).size() if data[k] is Dictionary else 0
	var rows := []
	for mi: MeshInstance3D in lib.find_children("*", "MeshInstance3D", true, false):
		var key := String(mi.name) if not String(mi.name).begins_with("Mesh") else String(mi.get_parent().name)
		var tris := 0
		var lods := []
		for i in mi.mesh.get_surface_count():
			var sd: Dictionary = RenderingServer.mesh_get_surface(mi.mesh.get_rid(), i)
			tris += int(sd.get("index_count", sd.get("vertex_count", 0))) / 3
			var l: Array = sd.get("lods", [])
			for j in l.size():
				var cnt := (l[j]["index_data"] as PackedByteArray).size() / (4 if int(sd.get("vertex_count", 0)) > 65535 else 2) / 3
				if lods.size() <= j:
					lods.append(0)
				lods[j] += cnt
		var n: int = placed.get(key, 0)
		rows.append([key, tris, lods, n, tris * n])
	rows.sort_custom(func(a, b): return a[4] > b[4])
	for r in rows.slice(0, 30):
		print("PTRIS %s tris=%d lods=%s placed=%d total=%dk" % [r[0], r[1], str(r[2]), r[3], r[4] / 1000])
	print("PTRIS_DONE")
	quit(0)
