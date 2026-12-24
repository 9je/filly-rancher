extends SceneTree
## EVERYTHING DRAWN AND EVERYTHING SOLID, in the valley and in every place beyond it, for tools/world_scan.py
## (flicker, holes, cliffs, unseen walls, odd sizes). Not headless: there a MultiMesh keeps no copies.
##   -s res://scenes/test/world_dump.gd -- --out=/abs/dir [--day=0]     WORLD_DUMP_DONE
## mesh.bin   triangle corners in the mesh's own space, world.json  what they are and where each copy stands
const Boot := preload("res://scenes/test/ps_boot.gd")
const MOVES := ["Player", "People", "Spawner", "SkyDome", "SkyRig", "GuideTrail", "SkyEvents", "ShaderWarmup", "CaptureCamera"]
var out := ""
var place := "valley"
var bin: FileAccess
var meshes: Array = []
var things: Array = []
var solids: Array = []
var _mesh_at := {}
var _seen := {}
var _mats := {}
var _tex := {}
var ranch: Node
## Where she comes into each place, for tools/world_scan/reach.py.
var starts := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var day := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--day="):
			day = int(a.substr(6))
	DirAccess.make_dir_recursive_absolute(out)
	bin = FileAccess.open(out.path_join("mesh.bin"), FileAccess.WRITE)
	ranch = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	if day > 0:
		(ranch.get("_world") as Object).call("set_elapsed", 1200.0 * day + 330.0)
		await create_timer(3.0).timeout
		Cinematic.shared(self).skip()
	_start("valley", (ranch.get("player") as Node3D).global_position)
	await _take("valley")
	_grid()
	ranch.call("ensure_palace_interior")
	var hall := ranch.get("palace_interior") as Node3D
	hall.visible = true
	await _take("palace")
	hall.visible = false
	var fac: Node3D = ranch.call("rainbow_factory")
	fac.call("build")
	fac.visible = true
	await _take("factory")
	fac.visible = false
	for id: String in ["deep_everfree", "crystal_caves", "tide_beach", "appleloosa", "cloudsdale"]:
		var p := ranch.call(id) as Node3D
		if p.has_method("show_for_probe"):
			p.call("show_for_probe")
		else:
			p.call("_build")
		await _take(id)
	_start("palace", hall.to_global(hall.get("ARRIVAL")))
	_start("factory", fac.call("at", 2.5, 2.85, 3.6))
	_start("deep_everfree", ranch.call("deep_everfree").call("at", 2.0, 14.0))
	_start("crystal_caves", ranch.call("crystal_caves").call("at", 0.0, 14.0))
	_start("tide_beach", ranch.call("tide_beach").call("at", 2.0, 12.0))
	_start("appleloosa", ranch.call("appleloosa").call("at", 0.0, 0.0))
	_start("cloudsdale", ranch.call("cloudsdale").call("at", ranch.call("cloudsdale").get("PLAZA")))
	var f := FileAccess.open(out.path_join("world.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"meshes": meshes, "things": things, "solids": solids, "mats": _mats.values(), "starts": starts}))
	f.close()
	bin.close()
	print("WORLD_DUMP_DONE meshes=%d things=%d solids=%d" % [meshes.size(), things.size(), solids.size()])
	quit()


func _start(id: String, p: Vector3) -> void:
	starts[id] = [p.x, p.y, p.z]


func _take(id: String) -> void:
	place = id
	for i in 12:
		await process_frame
	var n0 := things.size()
	var s0 := solids.size()
	_walk(ranch, "", true)
	print("WORLD_DUMP %s things=%d solids=%d" % [id, things.size() - n0, solids.size() - s0])


func _walk(n: Node, path: String, shown: bool) -> void:
	if n is Camera3D or n is CharacterBody3D or n is SubViewport or n is CanvasLayer or String(n.name) in MOVES:
		return
	var on := shown and (not n is Node3D or (n as Node3D).visible)
	if on and not _seen.has(n.get_instance_id()):
		_one(n, path)
	if n is CollisionObject3D and not n is Area3D and not _seen.has(n.get_instance_id()):
		_seen[n.get_instance_id()] = true
		_body(n as CollisionObject3D, path)
	for c in n.get_children():
		_walk(c, path + "/" + String(c.name), on)


func _one(n: Node, path: String) -> void:
	var mesh: Mesh = null
	var at: Array = []
	if n is MeshInstance3D:
		mesh = (n as MeshInstance3D).mesh
		at = [(n as Node3D).global_transform]
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
		var mm := (n as MultiMeshInstance3D).multimesh
		mesh = mm.mesh
		for i in (mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count):
			at.append((n as Node3D).global_transform * mm.get_instance_transform(i))
	elif n is Sprite3D or n is Label3D:
		if n is Sprite3D and (n as Sprite3D).billboard != 0 or n is Label3D and (n as Label3D).billboard != 0:
			return
		mesh = _faces_mesh(n)
		at = [(n as Node3D).global_transform]
	if mesh == null or mesh.get_surface_count() == 0 or at.is_empty():
		return
	_seen[n.get_instance_id()] = true
	var g := n as GeometryInstance3D
	var mats := []
	for si in mesh.get_surface_count():
		var m: Material = g.material_override
		if m == null and n is MeshInstance3D:
			m = (n as MeshInstance3D).get_active_material(si)
		if m == null:
			m = mesh.surface_get_material(si)
		mats.append(_mat(m, n))
	var xfs := []
	for x: Transform3D in at:
		xfs.append([x.basis.x.x, x.basis.x.y, x.basis.x.z, x.basis.y.x, x.basis.y.y, x.basis.y.z, x.basis.z.x, x.basis.z.y, x.basis.z.z,
			x.origin.x, x.origin.y, x.origin.z].map(func(v: float) -> float: return snappedf(v, 0.000001)))
	things.append({"place": place, "path": path, "mesh": _mesh(mesh), "mats": mats, "xf": xfs, "end": g.visibility_range_end,
		"margin": g.visibility_range_end_margin, "begin": g.visibility_range_begin, "fade": g.visibility_range_fade_mode, "shadow": g.cast_shadow})


func _faces_mesh(n: Node) -> Mesh:
	var tri: TriangleMesh = n.call("generate_triangle_mesh")
	if tri == null:
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = tri.get_faces()
	if (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		return null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _mesh(mesh: Mesh) -> int:
	if _mesh_at.has(mesh):
		return _mesh_at[mesh]
	var parts := []
	for si in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: Variant = arr[Mesh.ARRAY_INDEX]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var from := bin.get_position()
		if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES:
			parts.append([from, 0])
			continue
		if idx != null and not (idx as PackedInt32Array).is_empty():
			var soup := PackedVector3Array()
			var flat := PackedVector2Array()
			soup.resize((idx as PackedInt32Array).size())
			flat.resize(soup.size() if not uv.is_empty() else 0)
			var k := 0
			for i: int in idx:
				soup[k] = v[i]
				if not uv.is_empty():
					flat[k] = uv[i]
				k += 1
			v = soup
			uv = flat
		bin.store_buffer(v.to_byte_array())
		parts.append([from, v.size() / 3, bin.get_position() if not uv.is_empty() else -1])
		bin.store_buffer(uv.to_byte_array())
	_mesh_at[mesh] = meshes.size()
	meshes.append({"name": mesh.resource_name, "file": mesh.resource_path, "parts": parts})
	return _mesh_at[mesh]


func _mat(m: Material, n: Node) -> int:
	var key: Variant = m if m != null else n.get_class()
	if _mats.has(key):
		return _mats[key].id
	var d := {"id": _mats.size(), "name": "", "shader": "", "cull": "back", "blend": false, "outline": false, "color": [1, 1, 1], "prio": 0, "pic": ""}
	if m != null:
		d.name = m.resource_name
		d.prio = m.render_priority
		d.outline = m.next_pass != null
	if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
		var sm := m as ShaderMaterial
		var code := sm.shader.code
		d.shader = sm.shader.resource_path.get_file()
		d.cull = "none" if code.contains("cull_disabled") else ("front" if code.contains("cull_front") else "back")
		d.blend = code.contains("blend_mix") or code.contains("blend_add") or code.contains("depth_draw_never")
		var sw: Variant = sm.get_shader_parameter(&"ahead_swatches")
		var ah: Variant = sm.get_shader_parameter(&"ahead")
		d.ahead = [ah if ah != null else 0.0, (sw as Vector2).x if sw != null else 0.0, (sw as Vector2).y if sw != null else 0.0]
		d.ink_behind = sm.next_pass is ShaderMaterial and (sm.next_pass as ShaderMaterial).shader.code.contains("ahead.gdshaderinc")
		var c: Variant = sm.get_shader_parameter(&"albedo")
		var col: Color = c if c is Color else Color.WHITE
		var t: Variant = sm.get_shader_parameter(&"albedo_texture")
		if t is Texture2D:
			if m.resource_name == "":
				d.name = (t as Texture2D).resource_path.get_file()
			d.pic = _pic(t)
		d.color = [col.r, col.g, col.b]
	elif m is BaseMaterial3D:
		var bm := m as BaseMaterial3D
		d.shader = "standard"
		d.cull = ["back", "front", "none"][bm.cull_mode]
		d.blend = bm.transparency in [BaseMaterial3D.TRANSPARENCY_ALPHA, BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS]
		var col2 := bm.albedo_color
		if bm.albedo_texture != null:
			d.pic = _pic(bm.albedo_texture)
		d.color = [col2.r, col2.g, col2.b]
	elif n is Label3D or n is Sprite3D:
		d.shader = n.get_class()
		d.cull = "none"
		d.blend = true
	_mats[key] = d
	return d.id


## Its picture, small, beside the dump.
func _pic(t: Texture2D) -> String:
	if not _tex.has(t):
		_tex[t] = ""
		var img := t.get_image()
		if img != null and not img.is_empty():
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
			if img.get_width() > 256 or img.get_height() > 256:
				img.resize(mini(256, img.get_width()), mini(256, img.get_height()), Image.INTERPOLATE_NEAREST)
			_tex[t] = "pic_%d.png" % _tex.size()
			img.save_png(out.path_join(_tex[t]))
	return _tex[t]


func _body(b: CollisionObject3D, path: String) -> void:
	for o in b.get_shape_owners():
		if b.is_shape_owner_disabled(o):
			continue
		var x := b.global_transform * b.shape_owner_get_transform(o)
		for i in b.shape_owner_get_shape_count(o):
			var s := b.shape_owner_get_shape(o, i)
			var d := {"place": place, "path": path, "layer": b.collision_layer, "kind": s.get_class().trim_suffix("Shape3D"),
				"both": false, "at": [x.basis.x.x, x.basis.x.y, x.basis.x.z, x.basis.y.x, x.basis.y.y, x.basis.y.z, x.basis.z.x, x.basis.z.y, x.basis.z.z, x.origin.x, x.origin.y, x.origin.z]}
			var own := b.shape_owner_get_owner(o)
			d["node"] = String((own as Node).name) if own is Node else ""
			if s is BoxShape3D:
				d["size"] = [(s as BoxShape3D).size.x, (s as BoxShape3D).size.y, (s as BoxShape3D).size.z]
			elif s is SphereShape3D:
				d["size"] = [(s as SphereShape3D).radius]
			elif s is CylinderShape3D or s is CapsuleShape3D:
				d["size"] = [s.get("radius"), s.get("height")]
			elif s is ConvexPolygonShape3D or s is ConcavePolygonShape3D:
				var pts: PackedVector3Array = (s as ConvexPolygonShape3D).points if s is ConvexPolygonShape3D else (s as ConcavePolygonShape3D).get_faces()
				d["both"] = s is ConcavePolygonShape3D and (s as ConcavePolygonShape3D).backface_collision
				if _mesh_at.has(s):
					d["part"] = _mesh_at[s]
				else:
					d["part"] = [bin.get_position(), pts.size()]
					_mesh_at[s] = d["part"]
					bin.store_buffer(pts.to_byte_array())
			solids.append(d)


## The ground as the game answers for it: height_at, surface_at and wet, each half metre of the valley.
func _grid() -> void:
	var h := FileAccess.open(out.path_join("grid.bin"), FileAccess.WRITE)
	var b: Rect2 = RnlLayout.BOUNDS
	var rnl: RnlWorld = ranch.get("rnl_world")
	for j in int(b.size.y * 2):
		for i in int(b.size.x * 2):
			var x := b.position.x + (i + 0.5) * 0.5
			var z := b.position.y + (j + 0.5) * 0.5
			h.store_float(rnl.height_at(x, z))
			h.store_float(rnl.surface_at(x, z))
	h.close()
