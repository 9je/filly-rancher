extends SceneTree
## BAKE THE COAT AND THE SHADOWS (actors/pony/pony_parts.gd) out of the models' detail chains (run bake_pony_lods.gd first).
## Needs the real renderer: the arrays are read back from it. Run after a pony model was exported anew.
##   PART lines, PONY_PARTS_BAKED
const PonyParts := preload("res://actors/pony/pony_parts.gd")
const PonyLodScript := preload("res://actors/pony/pony_lod.gd")
const Detail := preload("res://systems/prop_detail.gd")
## How far a shadow's edge may lie from her own (metres), and the coarser step for the far squares of the sun's map.
const OFF_BY := 0.022
const OFF_BY_FAR := 0.06


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PonyParts.DIR))
	PonyParts.on = false
	var paths := {}
	for f in DirAccess.get_files_at("res://data/ponies"):
		if f.ends_with(".tres"):
			var d := load("res://data/ponies/" + f) as PonyData
			if d != null and not d.model_path.is_empty():
				paths[d.model_path] = true
	var dir: String = preload("res://systems/donor_table.gd").MODEL_DIR
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".glb"):
			paths[dir + f] = true
	var coat: Resource = null
	for p: String in paths:
		if not ResourceLoader.exists(p):
			continue
		var body := (load(p) as PackedScene).instantiate() as Node3D
		var said := ""
		if coat == null:
			coat = _coat(body)
		var three := PonyParts.coat_of(body)
		if coat != null and not three.is_empty():
			said = _fits(coat, three)
			if said.begins_with("BAD"):
				coat.not_on.append(p.get_file())
		var parts := PonyParts.shade_of(body)
		var skins := {}
		for mi in parts:
			skins[mi.skin] = true
		if not parts.is_empty() and skins.size() == 1:
			var piece := _shade(parts)
			if piece != null:
				ResourceSaver.save(piece, PonyParts.shade_path(p), ResourceSaver.FLAG_COMPRESS)
				said += " shade %d triangles, %d points" % [int(piece.surface.index_count) / 3, piece.surface.vertex_count]
		print("PART %s coat: %s | %s" % [p.get_file(), said, ", ".join(parts.map(func(m: MeshInstance3D) -> String: return m.name))])
		body.free()
		await process_frame
	ResourceSaver.save(coat, PonyParts.DIR + "coat.res", ResourceSaver.FLAG_COMPRESS)
	print("PONY_PARTS_BAKED")
	quit()


func _chain(mi: MeshInstance3D) -> ArrayMesh:
	var file := PonyLodScript.baked_path(PonyLodScript._key(mi.mesh as ArrayMesh))
	var had := ResourceLoader.load(file) as ArrayMesh if ResourceLoader.exists(file) else null
	return had if had != null and had.get_meta(&"source", "") == PonyLodScript._fingerprint(mi.mesh as ArrayMesh) else null


func _coat(body: Node3D) -> Resource:
	var three := PonyParts.coat_of(body)
	if three.is_empty():
		return null
	var at := PackedVector3Array()
	var way := PackedVector3Array()
	var uv := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var starts: Array[int] = []
	var steps: Array[Dictionary] = []
	var sizes := {}
	var piece: Resource = PonyParts.PieceScript.new()
	for i in 3:
		var mesh := _chain(three[i])
		if mesh == null:
			return null
		var a := mesh.surface_get_arrays(0)
		starts.append(at.size())
		at.append_array(a[Mesh.ARRAY_VERTEX])
		way.append_array(a[Mesh.ARRAY_NORMAL])
		uv.append_array(a[Mesh.ARRAY_TEX_UV])
		bones.append_array(a[Mesh.ARRAY_BONES])
		weights.append_array(a[Mesh.ARRAY_WEIGHTS])
		var lods := Detail._all_lods(RenderingServer.mesh_get_surface(mesh.get_rid(), 0))
		for k: float in lods:
			sizes[k] = true
		lods[0.0] = a[Mesh.ARRAY_INDEX]
		steps.append(lods)
		piece.made_of[PonyParts.COAT_PARTS[i]] = PonyParts.sign_of(three[i].mesh)
	var every := {}
	var order := sizes.keys()
	order.sort()
	order.push_front(0.0)
	for size: float in order:
		var tris := PackedInt32Array()
		for i in 3:
			var best := 0.0
			for k: float in steps[i]:
				if k <= size and k > best:
					best = k
			for v: int in steps[i][best]:
				tris.append(v + starts[i])
		every[size] = tris
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = at
	all[Mesh.ARRAY_NORMAL] = way
	all[Mesh.ARRAY_TEX_UV] = uv
	# Only the bones that pull at it: the model's list has its mane's and tail's too, and nopony else has those.
	var skin := three[0].skin
	var place := {}
	for i in bones.size():
		if weights[i] <= 0.0:
			bones[i] = 0
			continue
		if not place.has(bones[i]):
			place[bones[i]] = piece.bones.size()
			piece.bones.append(String(skin.get_bind_name(bones[i])))
			piece.poses.append(skin.get_bind_pose(bones[i]))
		bones[i] = place[bones[i]]
	all[Mesh.ARRAY_BONES] = bones
	all[Mesh.ARRAY_WEIGHTS] = weights
	all[Mesh.ARRAY_INDEX] = every[0.0]
	every.erase(0.0)
	# (Two steps nearly alike are one: nine of them from three chains.)
	var kept := {}
	var last := (all[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
	for size: float in order:
		if every.has(size) and (every[size] as PackedInt32Array).size() < last * 0.8:
			kept[size] = every[size]
			last = (every[size] as PackedInt32Array).size()
	piece.surface = _surface(all, kept)
	ResourceSaver.save(piece, PonyParts.DIR + "coat.res", ResourceSaver.FLAG_COMPRESS)
	print("PART coat.res %d points, steps %s, %d bones" % [at.size(), kept.keys().map(func(k: float) -> String: return "%.4f:%d" % [k, kept[k].size() / 3]), piece.bones.size()])
	return piece


## Does this model's coat hang from the same bones the same way, point for point?
func _fits(coat: Resource, three: Array[MeshInstance3D]) -> String:
	var skin := three[0].skin
	var sk := three[0].get_parent() as Skeleton3D
	var by := {}
	for b in skin.get_bind_count():
		by[String(skin.get_bind_name(b))] = skin.get_bind_pose(b)
	var used := {}
	var whole := ArrayMesh.new()
	whole.set("_surfaces", [coat.surface.duplicate()])
	var a := whole.surface_get_arrays(0)
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	for i in bones.size():
		if weights[i] > 0.0:
			used[bones[i]] = true
	for b: int in used:
		var called: String = coat.bones[b]
		if sk.find_bone(called) < 0:
			return "BAD no bone " + called
		if not by.has(called) or not (by[called] as Transform3D).is_equal_approx(coat.poses[b]):
			var t: Transform3D = by.get(called, Transform3D())
			if t.origin.distance_to((coat.poses[b] as Transform3D).origin) > 0.002:
				return "BAD hangs otherwise from %s" % called
	var from := 0
	var worst := 0.0
	var uvs := 0.0
	for i in 3:
		if PonyParts.sign_of(three[i].mesh) != coat.made_of[PonyParts.COAT_PARTS[i]]:
			return "another mesh: " + three[i].name
		var m := three[i].mesh.surface_get_arrays(0)
		var v: PackedVector3Array = m[Mesh.ARRAY_VERTEX]
		var u: PackedVector2Array = m[Mesh.ARRAY_TEX_UV]
		# Each point by what pulls it, name by name.
		var mb: PackedInt32Array = m[Mesh.ARRAY_BONES]
		var mw: PackedFloat32Array = m[Mesh.ARRAY_WEIGHTS]
		var per := mb.size() / v.size()
		for k in v.size():
			worst = maxf(worst, v[k].distance_to(a[Mesh.ARRAY_VERTEX][from + k]))
			uvs = maxf(uvs, u[k].distance_to(a[Mesh.ARRAY_TEX_UV][from + k]))
			if mw[k * per] > 0.3 and String(skin.get_bind_name(mb[k * per])) != coat.bones[bones[(from + k) * per]]:
				return "BAD point %d of %s hangs from %s, not %s" % [k, three[i].name, skin.get_bind_name(mb[k * per]), coat.bones[bones[(from + k) * per]]]
		from += v.size()
	return "%s off by %.5f m, uv %.5f" % ["fits," if worst < 0.002 and uvs < 0.002 else "BAD", worst, uvs]


func _shade(parts: Array[MeshInstance3D]) -> Resource:
	var at := PackedVector3Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var tris := PackedInt32Array()
	var coarse := PackedInt32Array()
	var piece: Resource = PonyParts.PieceScript.new()
	for mi in parts:
		var mesh := _chain(mi)
		if mesh == null:
			return null
		piece.made_of[String(mi.name)] = PonyParts.sign_of(mi.mesh)
		for s in mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			var called := m.resource_name.to_lower() if m != null else ""
			if PonyParts.NOT_IN_SHADE.any(func(k: String) -> bool: return k in called) or "outline" in called or "mouth" in called or "transparent" in called:
				continue
			var a := mesh.surface_get_arrays(s)
			var lods := Detail._all_lods(RenderingServer.mesh_get_surface(mesh.get_rid(), s))
			lods[0.0] = a[Mesh.ARRAY_INDEX]
			var near := 0.0
			var past := 0.0
			for k: float in lods:
				near = maxf(near, k if k <= OFF_BY else 0.0)
				past = maxf(past, k if k <= OFF_BY_FAR else 0.0)
			var idx: PackedInt32Array = lods[near]
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var mb: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var mw: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var per := mb.size() / v.size()
			var moved := {}
			for i: int in idx:
				if not moved.has(i):
					moved[i] = at.size()
					at.append(v[i])
					for j in 4:
						bones.append(mb[i * per + j])
						weights.append(mw[i * per + j])
				tris.append(moved[i])
			# (The far step uses some of the near one's points: a step only leaves points out.)
			for i: int in lods[past]:
				if not moved.has(i):
					moved[i] = at.size()
					at.append(v[i])
					for j in 4:
						bones.append(mb[i * per + j])
						weights.append(mw[i * per + j])
				coarse.append(moved[i])
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = at
	all[Mesh.ARRAY_BONES] = bones
	all[Mesh.ARRAY_WEIGHTS] = weights
	all[Mesh.ARRAY_INDEX] = tris
	piece.surface = _surface(all, {OFF_BY_FAR: coarse} if coarse.size() < tris.size() * 0.8 else {})
	return piece


func _surface(all: Array, lods: Dictionary) -> Dictionary:
	var mesh := ArrayMesh.new()
	var per := (all[Mesh.ARRAY_BONES] as PackedInt32Array).size() / (all[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all, [], lods, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	var got: Array = mesh.get("_surfaces")
	var s: Dictionary = got[0]
	s.erase("material")
	return s
