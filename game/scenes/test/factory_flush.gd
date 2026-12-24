extends SceneTree
## FLOORS OF THE FACTORY THAT LIE IN EACH OTHER, and so flicker: up-facing triangles of two colors, less than 6 mm
## apart, over the same spot.
##   headless it knows the poured rooms only; through scratchpad/gpu_run.sh, the repeated props too.    FLUSH lines, FLUSH_DONE <n>
const Works := preload("res://world/rainbow_factory.gd")
const STEP := 0.2


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var w: Node3D = Works.new()
	root.add_child(w)
	w.call("build")
	await process_frame
	await process_frame
	var cells := {}
	var o: Vector3 = Works.ORIGIN
	for g: GeometryInstance3D in w.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = null
		var at: Array[Transform3D] = []
		if g is MeshInstance3D:
			mesh = (g as MeshInstance3D).mesh
			at.append(g.global_transform)
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
			var mm := (g as MultiMeshInstance3D).multimesh
			mesh = mm.mesh
			for i in mm.instance_count:
				at.append(g.global_transform * mm.get_instance_transform(i))
		if mesh == null:
			continue
		for si in mesh.get_surface_count():
			var a := mesh.surface_get_arrays(si)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			for xf in at:
				for t in range(0, ix.size() - 2, 3):
					var p := xf * v[ix[t]] - o
					var q := xf * v[ix[t + 1]] - o
					var r := xf * v[ix[t + 2]] - o
					if absf(p.y - q.y) > 0.004 or absf(p.y - r.y) > 0.004:
						continue
					var n := (r - p).cross(q - p)
					if n.y < 0.004:
						continue
					var col := "%s %s" % [g.name, uv[ix[t]].snapped(Vector2(0.01, 0.01)) if not uv.is_empty() else ""]
					var pa := Vector2(p.x, p.z)
					var qa := Vector2(q.x, q.z)
					var ra := Vector2(r.x, r.z)
					var lo := pa.min(qa).min(ra)
					var hi := pa.max(qa).max(ra)
					for i in range(ceili(lo.x / STEP), floori(hi.x / STEP) + 1):
						for j in range(ceili(lo.y / STEP), floori(hi.y / STEP) + 1):
							if Geometry2D.point_is_inside_triangle(Vector2(i, j) * STEP + Vector2(0.003, 0.007), pa, qa, ra):
								var key := Vector2i(i, j)
								if not cells.has(key):
									cells[key] = []
								(cells[key] as Array).append([p.y, col])
	var found := {}
	for key: Vector2i in cells:
		var l: Array = cells[key]
		for i in l.size():
			for j in range(i + 1, l.size()):
				if absf(l[i][0] - l[j][0]) < 0.006 and l[i][1] != l[j][1]:
					# Hidden under something just over it?
					var top := maxf(l[i][0], l[j][0])
					if l.any(func(c: Array) -> bool: return c[0] > top + 0.006 and c[0] < top + 0.12):
						continue
					var k := "y %.2f  %s | %s" % [top, l[i][1], l[j][1]]
					var b: Rect2 = found.get(k, Rect2(Vector2(key) * STEP, Vector2.ZERO))
					found[k] = b.expand(Vector2(key) * STEP)
	for k: String in found:
		print("FLUSH %s  x %.1f to %.1f, z %.1f to %.1f" % [k, found[k].position.x, found[k].end.x, found[k].position.y, found[k].end.y])
	print("FLUSH_DONE %d" % found.size())
	quit()
