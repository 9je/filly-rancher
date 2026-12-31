extends SceneTree
## WHAT THE LOWEST PRESET STILL DRAWS, part by part: each is taken away by itself, and put back.
##   -s res://scenes/test/quality_split.gd      QSPLIT .. lines, then QSPLIT_DONE. Draws and triangles count; ms only when alone.
const Boot := preload("res://scenes/test/ps_boot.gd")
var ranch: Node3D
var vp: RID


func _initialize() -> void:
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _count(what: String) -> void:
	await _wait(25)
	var gpu := PackedFloat32Array()
	for i in 40:
		await process_frame
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	gpu.sort()
	var seen := func(kind: int, what_: int) -> int: return RenderingServer.viewport_get_render_info(vp, kind, what_)
	print("QSPLIT %-26s seen: draws=%d tris=%dk  shadow: draws=%d tris=%dk  2d: draws=%d  gpu=%.2f" % [what, seen.call(0, 1), seen.call(0, 2) / 1000, seen.call(1, 1), seen.call(1, 2) / 1000, seen.call(2, 1), gpu[20]])


## Each GeometryInstance3D `of` says yes to is gone for one count.
func _without(what: String, of: Callable) -> void:
	var was := {}
	for g: GeometryInstance3D in ranch.find_children("*", "GeometryInstance3D", true, false):
		if of.call(g):
			was[g] = g.transparency
			g.layers = 0 if g.layers != 0 else 0
			g.set_meta(&"split_layers", 1)
	await _count(what + " (%d)" % was.size())
	for g: Variant in was:
		if is_instance_valid(g):
			(g as GeometryInstance3D).layers = 1


func _under(g: Node, names: Array) -> bool:
	var p := g
	while p != null and p != ranch:
		if String(p.name) in names:
			return true
		p = p.get_parent()
	return false


func _pony(g: Node) -> bool:
	var p := g.get_parent()
	while p != null and p != ranch:
		if p is Pony or p is StageActor or p is Npc or String(p.name) == "Player":
			return true
		p = p.get_parent()
	return false


func _lined(g: GeometryInstance3D) -> Array:
	var out := []
	var mi := g as MeshInstance3D
	var mesh: Mesh = mi.mesh if mi != null else null
	if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
		mesh = (g as MultiMeshInstance3D).multimesh.mesh
	if g.material_override != null:
		out.append(g.material_override)
	if mesh != null:
		for i in mesh.get_surface_count():
			out.append(mesh.surface_get_material(i))
			if mi != null:
				out.append(mi.get_surface_override_material(i))
	return out.filter(func(m: Material) -> bool: return m != null and m.next_pass != null)


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	(ranch.get("_world") as Object).call("set_elapsed", 400.0)
	var st: Settings = ranch.get("_settings")
	st.quality_auto = false
	st.quality = -1
	st.apply_graphics(root, false)
	await _wait(200)
	Cinematic.shared(self).skip()
	await _wait(60)
	await _count("lowest")
	await _count("lowest again")
	var sun := ranch.get_node("Sun") as DirectionalLight3D
	sun.light_cull_mask = 0xFFFFF
	sun.shadow_enabled = false
	await _count("no sun shadow")
	sun.shadow_enabled = true
	for lod: float in [12.0, 30.0]:
		root.mesh_lod_threshold = lod
		await _count("coarser meshes %.0f" % lod)
	root.mesh_lod_threshold = 6.0
	for names: Array in [["Backdrop"], ["ValleyFrame"], ["Ground", "Terrain"], ["SkyDome", "SkyRig"], ["Buildings"]]:
		await _without("no " + names[0], func(g: Node) -> bool: return _under(g, names))
	await _without("no ponies", _pony)
	await _without("no batches of props", func(g: Node) -> bool: return g is MultiMeshInstance3D)
	await _without("no small things under 1.5", func(g: Node) -> bool: return float(g.get_meta(&"rb_size", 99.0)) < 1.5)
	await _without("nothing over 12 m", func(g: Node) -> bool: return float(g.get_meta(&"rb_size", 0.0)) >= 12.0)
	var lines := {}
	for g: GeometryInstance3D in ranch.find_children("*", "GeometryInstance3D", true, false):
		if not _pony(g):
			for m: Material in _lined(g):
				lines[m] = m.next_pass
	for m: Material in lines:
		m.next_pass = null
	await _count("no ink but on ponies (%d)" % lines.size())
	for m: Material in lines:
		m.next_pass = lines[m]
	await _count("lowest at the end")
	# The dearest single meshes in the lens.
	var cam := root.get_camera_3d()
	var dear := []
	for g: GeometryInstance3D in ranch.find_children("*", "MeshInstance3D", true, false):
		var mi := g as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or not cam.is_position_in_frustum(mi.global_transform * mi.get_aabb().get_center()):
			continue
		if mi.visibility_range_end > 0.0 and mi.global_position.distance_to(cam.global_position) > mi.visibility_range_end:
			continue
		var tris := 0
		for i in mi.mesh.get_surface_count():
			tris += (mi.mesh as ArrayMesh).surface_get_array_index_len(i) / 3 if mi.mesh is ArrayMesh else 0
		dear.append([tris, String(ranch.get_path_to(mi)).right(70)])
	dear.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for d: Array in dear.slice(0, 25):
		print("QSPLIT dear %6dk %s" % [d[0] / 1000, d[1]])
	print("QSPLIT_DONE")
	quit()
