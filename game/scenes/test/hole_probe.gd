extends SceneTree
## WHERE CAN YOU LOOK STRAIGHT THROUGH A BUILDING? (owner 2026-12-22, "you look through door and see out
## outside back like tents"), headless: a grid of level rays, pony height, through every RnL building from
## sixteen sides; a ray that crosses the walls' ground plan and meets no face drawn toward it (culled
## back faces do not count) is a hole.
##  HOLE <key> yaw=<deg> n=<rays> share=<of rays over the plan> x=<across> y=<height>
##  DOOR <key> depth=<wall face from the middle, m, model size>     HOLES_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	var rnl: RnlWorld = ranch.get("rnl_world")
	for key: String in rnl.placements:
		var e: Dictionary = rnl.placements[key]
		var lo := RnlWorld._vec(e.aabb[0])
		var hi := RnlWorld._vec(e.aabb[1])
		var s := (hi - lo).abs()
		if (e.xf as Array).is_empty() or key.contains("tree") or key.contains("bush") or key.contains("boulder") or key.contains("hill") \
				or key.contains("bridge") and not key.contains("bridged") or key.contains("flower") or key.contains("fence") \
				or minf(s.x, s.y) < 110.0 or s.z < 140.0 or not rnl.lib_meshes.has(key):
			continue
		_look(key, rnl.lib_meshes[key], RnlWorld.to_godot(e.xf[0]).basis.get_scale().x)
	for b: Node in ranch.get_node(^"Buildings").get_children():
		for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh != null and mi.is_visible_in_tree() and mi.get_aabb().size.length() * mi.global_basis.get_scale().x > 6.0:
				_look("%s/%s" % [b.name, mi.name], mi.mesh, mi.global_basis.get_scale().x)
	print("HOLES_DONE")
	quit()


func _look(key: String, mesh: Mesh, scale: float) -> void:
	var tris: Array[PackedVector3Array] = []
	var two: Array[bool] = []
	for si in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(si)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: Variant = a[Mesh.ARRAY_INDEX]
		var t := PackedVector3Array()
		if idx == null or (idx as PackedInt32Array).is_empty():
			t = v.duplicate()
		else:
			for i: int in idx:
				t.append(v[i])
		for i in t.size():
			t[i] *= scale
		tris.append(t)
		var m := mesh.surface_get_material(si)
		two.append(m is ShaderMaterial and (m as ShaderMaterial).shader.code.contains("cull_disabled") or m is BaseMaterial3D and (m as BaseMaterial3D).cull_mode == BaseMaterial3D.CULL_DISABLED)
	var box := AABB(mesh.get_aabb().position * scale, mesh.get_aabb().size * scale)
	var c := box.get_center()
	var step := 0.2
	for q in 16:
		var yaw := q * TAU / 16.0
		var dir := Vector3(-sin(yaw), 0, -cos(yaw))
		var right := Vector3(cos(yaw), 0, -sin(yaw))
		# Which cells of the picture are covered by a face drawn toward the lens.
		var r := maxf(box.size.x, box.size.z) * 0.75
		var nx := int(2.0 * r / step)
		var ny := int(2.4 / step)
		var seen := PackedByteArray()
		seen.resize(nx * ny)
		var any := PackedByteArray()
		any.resize(nx * ny)
		for k in tris.size():
			var t := tris[k]
			for i in range(0, t.size(), 3):
				var y0 := minf(t[i].y, minf(t[i + 1].y, t[i + 2].y)) - box.position.y
				if y0 > 2.5:
					continue
				var front := (t[i + 2] - t[i]).cross(t[i + 1] - t[i]).dot(dir) < 0.0
				var p: Array[Vector2] = []
				for j in 3:
					p.append(Vector2(((t[i + j] - c).dot(right) + r) / step, (t[i + j].y - box.position.y) / step))
				for x in range(maxi(0, floori(minf(p[0].x, minf(p[1].x, p[2].x)))), mini(nx, ceili(maxf(p[0].x, maxf(p[1].x, p[2].x))) + 1)):
					for y in range(maxi(0, floori(minf(p[0].y, minf(p[1].y, p[2].y)))), mini(ny, ceili(maxf(p[0].y, maxf(p[1].y, p[2].y))) + 1)):
						if Geometry2D.point_is_inside_triangle(Vector2(x + 0.5, y + 0.5), p[0], p[1], p[2]):
							any[x * ny + y] = 1
							if front or two[k]:
								seen[x * ny + y] = 1
		# A hole: nothing drawn there, with something drawn to its left, its right and over it.
		var n := 0
		var lo := Vector2(INF, INF)
		var hi := -lo
		for y in ny:
			var l := -1
			var h := -1
			for x in nx:
				if seen[x * ny + y]:
					l = x if l < 0 else l
					h = x
			for x in range(l + 1, h):
				if l >= 0 and not seen[x * ny + y]:
					var over := false
					for y2 in range(y + 1, ny):
						over = over or seen[x * ny + y2] == 1
					if over:
						n += 1
						lo = lo.min(Vector2(x * step - r, y * step))
						hi = hi.max(Vector2(x * step - r, y * step))
		if n >= 8:
			print("HOLE %s yaw=%d n=%d x=%.1f..%.1f y=%.1f..%.1f" % [key, q * 22.5, n, lo.x, hi.x, lo.y, hi.y])
