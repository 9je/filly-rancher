extends "res://scenes/test/motion_book.gd"
## WHY A SHADOW JUMPS when the lens hardly moves: the same half pixel of motion as motion_book.gd's hold, at one place, under one
## changed setting after another. FLICK <what> <mean change of the patch, 0..255>. What stands between the spot and the sun is
## told by name.   --views=<path> --stop=n --px=x,y

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	_pens = await _open()
	(ranch.get("player") as Node3D).visible = false
	(ranch.get("player") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	cam = Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	ranch.add_child(cam)
	cam.near = 0.05
	cam.far = 4000.0
	cam.fov = 60.0
	var world: Object = ranch.get("_world")
	world.call("order", [24, 0, false])
	world.call("set_elapsed", 1200.0 * 24 + 420.0)
	await _settle(2.0)
	# The same stop as in motion_book.gd's hold: --views=<path> --stop=<which>.
	var q := Array(arg("px", "1474,518").split_floats(","))
	var px := Vector2(q[0], q[1])
	var y := INF
	var pose: Array = []
	for n in int(arg("stop", "0")) + 1:
		pose = _pose(_paths()[arg("views", "town_in")], n * 24)
		y = _high(pose[0]) if y == INF else lerpf(y, _high(pose[0]), 0.6)
	var eye := Vector3(pose[0].x, y, pose[0].y)
	var dir := (Vector3(pose[1].x, y - 0.25, pose[1].y) - eye).normalized()
	var at := Transform3D(Basis.looking_at(dir), eye)
	cam.global_transform = at
	cam.make_current()
	await _settle(2.0)
	Engine.time_scale = 0.01
	var sun := ranch.get_node("Sun") as DirectionalLight3D
	var way := sun.global_basis.z
	print("SPOT ", " | ".join(_who_at(at, px)))
	var from := cam.project_ray_origin(px)
	var ray := cam.project_ray_normal(px)
	for line: String in _all_on(from, ray, float(arg("deep", "9"))):
		print("ON_RAY ", line)
	if arg("rays") != "":
		print("MOTION_BOOK_DONE")
		quit(0)
		return
	var best := 1e9
	var face := Vector3.ZERO
	for mi: MeshInstance3D in ranch.find_children("worldspawn*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree():
			continue
		var tm := mi.mesh.generate_triangle_mesh()
		var inv := mi.global_transform.affine_inverse()
		var hit := tm.intersect_ray(inv * from, (inv.basis * ray).normalized())
		if not hit.is_empty() and (mi.global_transform * (hit.position as Vector3)).distance_to(from) < best:
			best = (mi.global_transform * (hit.position as Vector3)).distance_to(from)
			face = (mi.global_basis * (hit.normal as Vector3)).normalized()
	var spot := from + ray * best
	print("SPOT at %s faces %s, n.l %.3f, sun %s" % [spot, face, face.dot(way), way])
	for up: float in [-0.6, -0.3, 0.0, 0.3, 0.6]:
		print("TO_SUN %.1f " % up, " | ".join(_toward(spot + Vector3.UP * up - ray * 0.03, way)))
	print("SUN bias=%.2f normal=%.2f blur=%.2f pancake=%.1f mode=%d reach=%.0f splits=%.3f %.3f %.3f" % [sun.shadow_bias, sun.shadow_normal_bias, sun.shadow_blur, sun.directional_shadow_pancake_size, sun.directional_shadow_mode, sun.directional_shadow_max_distance, sun.directional_shadow_split_1, sun.directional_shadow_split_2, sun.directional_shadow_split_3])
	var tries := [["as it is", &"", 0], ["bias 0.3", &"shadow_bias", 0.3], ["bias 1", &"shadow_bias", 1.0], ["bias 0.02", &"shadow_bias", 0.02],
		["normal bias 0", &"shadow_normal_bias", 0.0], ["normal bias 1", &"shadow_normal_bias", 1.0], ["normal bias 6", &"shadow_normal_bias", 6.0],
		["blur 0", &"shadow_blur", 0.0], ["pancake 0", &"directional_shadow_pancake_size", 0.0], ["pancake 100", &"directional_shadow_pancake_size", 100.0],
		["no blend", &"directional_shadow_blend_splits", false], ["one square", &"directional_shadow_mode", 0], ["two squares", &"directional_shadow_mode", 1], ["no shadow", &"shadow_enabled", false], ["as it is again", &"", 0]]
	for lod: float in [0.0, 4.0]:
		var had := root.mesh_lod_threshold
		root.mesh_lod_threshold = lod
		await _flick("lod %.0f (was %.1f)" % [lod, had], at, dir, px)
		root.mesh_lod_threshold = had
	for t: Array in tries:
		var was: Variant = sun.get(t[1]) if t[1] != &"" else null
		if t[1] != &"":
			sun.set(t[1], t[2])
		await _flick(t[0], at, dir, px)
		if t[1] != &"":
			sun.set(t[1], was)
	for n: String in ["Rnl/Props", "Rnl/PadUnderlay", "Rnl/Backdrop", "ValleyFrame", "Buildings", "Rnl/Ground"]:
		var g := ranch.get_node_or_null(NodePath(n)) as Node3D
		if g != null:
			g.visible = false
			await _flick("without " + n, at, dir, px)
			g.visible = true
	print("MOTION_BOOK_DONE")
	quit(0)


func _flick(what: String, at: Transform3D, dir: Vector3, px: Vector2) -> void:
	for i in 6:
		await process_frame
	var last: PackedByteArray = []
	var sum := 0.0
	var r := Rect2i(Vector2i(px) - Vector2i(160, 80), Vector2i(320, 160))
	r.position = r.position.clamp(Vector2i.ZERO, root.size - r.size)
	for i in 10:
		cam.global_transform = Transform3D(Basis.looking_at(dir).rotated(Vector3.UP, deg_to_rad(0.005) * i), at.origin + dir * 0.002 * i + Vector3.UP * 0.0005 * i)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image().get_region(r)
		if i in [4, 5, 6]:
			img.save_png(out.path_join("%s_%d.png" % [what.replace(" ", "_").replace("/", "-"), i]))
		img.convert(Image.FORMAT_L8)
		var d := img.get_data()
		for k in (0 if last.is_empty() else d.size()):
			sum += absf(d[k] - last[k])
		last = d
	print("FLICK %-20s %.2f" % [what, sum / (9.0 * last.size())])


func _toward(from: Vector3, way: Vector3) -> Array[String]:
	var said: Array[String] = []
	var got := []
	for id in RenderingServer.instances_cull_ray(from, from + way * 200.0, cam.get_world_3d().scenario):
		var g := instance_from_id(id) as GeometryInstance3D
		if g == null or not g.is_visible_in_tree() or g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var many: Array[Transform3D] = [g.global_transform]
		var mesh: Mesh = (g as MeshInstance3D).mesh if g is MeshInstance3D else null
		if g is MultiMeshInstance3D:
			mesh = (g as MultiMeshInstance3D).multimesh.mesh
			many.clear()
			for i in (g as MultiMeshInstance3D).multimesh.instance_count:
				many.append(g.global_transform * (g as MultiMeshInstance3D).multimesh.get_instance_transform(i))
		if mesh == null:
			continue
		var tm := mesh.generate_triangle_mesh()
		if tm == null:
			continue
		for x in many:
			var inv := x.affine_inverse()
			var hit := tm.intersect_ray(inv * from, (inv.basis * way).normalized())
			if not hit.is_empty():
				got.append([(x * (hit.position as Vector3)).distance_to(from), "%s [%s] facing %.2f" % [String(g.get_path()).right(60), _mat_name(g, mesh, int(hit.face_index)), (x.basis * (hit.normal as Vector3)).normalized().dot(way)]])
	got.sort_custom(func(p: Array, w: Array) -> bool: return p[0] < w[0])
	for p: Array in got.slice(0, 4):
		said.append("%.3f %s" % p)
	return said


## Every face on the line, back faces too, with its paint's place in line.
func _all_on(from: Vector3, ray: Vector3, deep: float) -> Array[String]:
	var got := []
	for id in RenderingServer.instances_cull_ray(from, from + ray * deep, cam.get_world_3d().scenario):
		var g := instance_from_id(id) as GeometryInstance3D
		if g == null or not g.is_visible_in_tree():
			continue
		var many: Array[Transform3D] = [g.global_transform]
		var mesh: Mesh = (g as MeshInstance3D).mesh if g is MeshInstance3D else null
		if g is MultiMeshInstance3D:
			mesh = (g as MultiMeshInstance3D).multimesh.mesh
			many.clear()
			for i in (g as MultiMeshInstance3D).multimesh.instance_count:
				many.append(g.global_transform * (g as MultiMeshInstance3D).multimesh.get_instance_transform(i))
		if not mesh is ArrayMesh:
			continue
		for k in many.size():
			var inv := many[k].affine_inverse()
			var lf := inv * from
			var lt := inv * (from + ray * deep)
			if not mesh.get_aabb().grow(0.01).intersects_segment(lf, lt):
				continue
			for s in mesh.get_surface_count():
				var arr := mesh.surface_get_arrays(s)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
				var m := (g as MeshInstance3D).get_active_material(s) if g is MeshInstance3D else mesh.surface_get_material(s)
				for t in range(0, idx.size(), 3):
					var hit: Variant = Geometry3D.segment_intersects_triangle(lf, lt, v[idx[t]], v[idx[t + 1]], v[idx[t + 2]])
					if hit != null:
						var n := (many[k].basis * (v[idx[t + 2]] - v[idx[t]]).cross(v[idx[t + 1]] - v[idx[t]])).normalized()
						got.append([(many[k] * (hit as Vector3)).distance_to(from), "%s #%d s%d %s faces %s ahead %s albedo %s" % [String(g.get_path()).right(40), k, s, m.resource_name if m != null else "-",
							n.snappedf(0.01), (m as ShaderMaterial).get_shader_parameter(&"ahead") if m is ShaderMaterial else "-", (m as ShaderMaterial).get_shader_parameter(&"albedo") if m is ShaderMaterial else "-"]])
	got.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var said: Array[String] = []
	for p: Array in got.slice(0, 24):
		said.append("%.4f %s" % p)
	return said
