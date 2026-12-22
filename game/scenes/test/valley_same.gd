extends SceneTree
## IS THE BAKED VALLEY THE LIVE ONE? (world/valley_bake.gd). Writes every mesh, multimesh and
## collider of the map and its rim as one line each (place, corners, detail levels, materials) to
## <out>/valley.txt, and six pictures. Run it with and without --no-valley-bake and diff the two.
##   VALLEY_SAME_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")
const SPOTS := [[Vector3(-75, 9, 25), Vector3(-90, 3, -30)], [Vector3(-20, 14, 10), Vector3(60, 4, -40)],
	[Vector3(30, 8, 100), Vector3(30, 3, 60)], [Vector3(20, 8, -80), Vector3(-80, 20, -200)],
	[Vector3(-110, 12, 60), Vector3(-200, 20, 160)], [Vector3(0, 150, 1), Vector3(0, 0, 0)]]
var _hashes := {}


func _initialize() -> void:
	_run.call_deferred()


func _v(v: Vector3) -> String:
	return "%.3f,%.3f,%.3f" % [v.x, v.y, v.z]


func _x(t: Transform3D) -> String:
	return "%s|%s|%s|%s" % [_v(t.basis.x), _v(t.basis.y), _v(t.basis.z), _v(t.origin)]


func _mat(m: Material) -> String:
	if not m is ShaderMaterial:
		return "%s:%s" % [m.get_class(), m.resource_name] if m != null else "none"
	var out := ""
	for p: Dictionary in (m as ShaderMaterial).shader.get_shader_uniform_list():
		var v: Variant = (m as ShaderMaterial).get_shader_parameter(p.name)
		out += "%s=%s;" % [p.name, (v as Resource).resource_path if v is Resource else str(v)]
	return m.resource_name + ":" + out.md5_text().left(8)


func _mesh(mesh: Mesh) -> String:
	if mesh == null:
		return "none"
	if not _hashes.has(mesh):
		var parts: Array[String] = [str(mesh.get_aabb())]
		for s in mesh.get_surface_count():
			var lods := ""
			if mesh is ArrayMesh:
				for l: Dictionary in RenderingServer.mesh_get_surface(mesh.get_rid(), s).get("lods", []):
					lods += "%.4f:%d " % [l.edge_length, (l.index_data as PackedByteArray).size()]
			parts.append("%s lods[%s] %s" % [str(mesh.surface_get_arrays(s)).md5_text().left(12), lods,
				_mat(mesh.surface_get_material(s))])
		_hashes[mesh] = " / ".join(parts)
	return _hashes[mesh]


func _shape(s: Shape3D) -> String:
	if s is ConcavePolygonShape3D:
		return "faces %d %s %s" % [(s as ConcavePolygonShape3D).get_faces().size(),
			str((s as ConcavePolygonShape3D).get_faces()).md5_text().left(12), s.get("backface_collision")]
	if s is CylinderShape3D:
		return "cyl %.4f %.4f" % [s.get("radius"), s.get("height")]
	return "%s %s" % [s.get_class(), str(s.get("size")) if s is BoxShape3D else "%.4f" % s.get("radius") if s is SphereShape3D else ""]


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	var lines: Array[String] = []
	for top: Node in [ranch.get_node(^"Rnl"), ranch.get_node(^"ValleyFrame")]:
		for n: Node in top.find_children("*", "Node3D", true, false):
			var at := str(top.get_path_to(n)) + " "
			# Nameless helpers are numbered by when they were made, which may differ.
			var id := RegEx.create_from_string("@(\\w+)@\\d+").sub(at, "$1", true)
			if n is MeshInstance3D:
				var mats := ""
				for s in ((n as MeshInstance3D).mesh.get_surface_count() if (n as MeshInstance3D).mesh != null else 0):
					mats += _mat((n as MeshInstance3D).get_active_material(s)) + " "
				lines.append(id + "MESH " + _x((n as Node3D).global_transform) + " " + _mesh((n as MeshInstance3D).mesh) + " " + mats
					+ str((n as MeshInstance3D).cast_shadow))
			elif n is MultiMeshInstance3D:
				var mm := (n as MultiMeshInstance3D).multimesh
				lines.append(id + "MULTI %d %s %s %.0f" % [mm.instance_count, str(mm.buffer).md5_text(), _mesh(mm.mesh),
					(n as MultiMeshInstance3D).visibility_range_end])
			elif n is CollisionObject3D:
				var c := n as CollisionObject3D
				for o in c.get_shape_owners():
					for i in c.shape_owner_get_shape_count(o):
						lines.append(id + "SHAPE %d %s %s" % [c.collision_layer, _x(c.global_transform * c.shape_owner_get_transform(o)),
							_shape(c.shape_owner_get_shape(o, i))])
	lines.sort()
	var f := FileAccess.open(out.path_join("valley.txt"), FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("VALLEY_SAME lines=%d" % lines.size())
	(ranch.get("_world") as Object).call("set_elapsed", 300.0)
	for i in 20:
		await process_frame
	paused = true
	for l in ranch.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.far = 900.0
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(cam)
	cam.make_current()
	for i in SPOTS.size():
		cam.look_at_from_position(SPOTS[i][0], SPOTS[i][1], Vector3.UP if i < 5 else Vector3.FORWARD)
		for k in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("v%d.png" % i))
	print("VALLEY_SAME_DONE")
	quit()
