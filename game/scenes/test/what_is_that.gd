extends SceneTree
## WHAT IS THAT THING ON SCREEN? Stands somewhere, casts a ray through one spot of the picture and
## prints every drawn triangle under it, nearest first (no physics needed).
##   --at=x,z --turn=0..3 --spot=0.5,0.2 --out=/abs/file     HIT <dist> <path> surface <n> <material> color <c>   HIT_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var o := {"at": "0,-2", "turn": "1", "spot": "0.5,0.2", "out": "user://what.txt"}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			o[a.substr(2).get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var ranch: Node = await Boot.boot(self)
	root.get_window().size = Vector2i(960, 540)
	var player: Node3D = ranch.get("player")
	var x := float(str(o.at).get_slice(",", 0))
	var z := float(str(o.at).get_slice(",", 1))
	player.global_position = Vector3(x, float((ranch.get("terrain") as Node).call("height_at", x, z)) + 0.3, z)
	await Boot.frames(self, 45)
	(player.call("get_camera_pivot") as Node3D).rotation.y = PI * 0.5 * int(o.turn)
	await Boot.frames(self, 20)
	var cam := root.get_camera_3d()
	var px := Vector2(float(str(o.spot).get_slice(",", 0)), float(str(o.spot).get_slice(",", 1))) * root.get_visible_rect().size
	var from := cam.project_ray_origin(px)
	var dir := cam.project_ray_normal(px)
	var hits: Array = []
	var drawn: Array = []  # [node, mesh, transform]
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null and mi.is_visible_in_tree():
			drawn.append([mi, mi.mesh, mi.global_transform])
	for mm: MultiMeshInstance3D in root.find_children("*", "MultiMeshInstance3D", true, false):
		if mm.multimesh != null and mm.multimesh.mesh != null and mm.is_visible_in_tree():
			for k in mm.multimesh.instance_count:
				drawn.append([mm, mm.multimesh.mesh, mm.global_transform * mm.multimesh.get_instance_transform(k)])
	for e: Array in drawn:
		var mi: GeometryInstance3D = e[0]
		var mesh: Mesh = e[1]
		var xf: Transform3D = e[2]
		var inv := xf.affine_inverse()
		var f := inv * from
		var d := inv.basis * dir
		if mesh.get_aabb().grow(0.01).intersects_ray(f, d) == null:
			continue
		for s in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var n := idx.size() if not idx.is_empty() else v.size()
			for t in range(0, n - 2, 3):
				var a: int = idx[t] if not idx.is_empty() else t
				var b: int = idx[t + 1] if not idx.is_empty() else t + 1
				var c: int = idx[t + 2] if not idx.is_empty() else t + 2
				var p: Variant = Geometry3D.ray_intersects_triangle(f, d, v[a], v[b], v[c])
				if p != null:
					var w: Vector3 = xf * (p as Vector3)
					var m := (mi as MeshInstance3D).get_active_material(s) if mi is MeshInstance3D else mesh.surface_get_material(s)
					var src := mesh.surface_get_material(s)
					var tint: Variant = (m as ShaderMaterial).get_shader_parameter(&"albedo") if m is ShaderMaterial else null
					hits.append([from.distance_to(w), "%s surface %d %s at %s color %s" % [mi.get_path(), s,
						src.resource_name if src != null else "-", w.snapped(Vector3.ONE * 0.1), tint]])
	hits.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	if not hits.is_empty():
		# Decals paint whatever stands in their box: say which ones hold the first thing hit.
		for d: Decal in root.find_children("*", "Decal", true, false):
			for h: Array in hits.slice(0, 2):
				var q: Vector3 = d.global_transform.affine_inverse() * (from + dir * float(h[0]))
				if d.is_visible_in_tree() and AABB(-d.size * 0.5, d.size).has_point(q):
					print("HIT decal %s size %s at %s" % [d.get_path(), d.size, d.global_position])
	for h: Array in hits.slice(0, 8):
		print("HIT %.1f %s" % h)
	var out := FileAccess.open(str(o.out), FileAccess.WRITE)
	out.store_string("done")
	out.close()
	print("HIT_DONE")
	quit()
