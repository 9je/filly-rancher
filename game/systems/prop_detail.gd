extends RefCounted
## PROP DETAIL BUDGET (playtest 2026-12-21 N5, issue 1A). The converted map props were authored
## far denser than they read on screen: a pool-table chair is 12,700 triangles (57 placed:
## 723k), a lamppost 3,900, trees 5,000-10,000; the worst Low view drew 3.2M prop triangles.
##
## Every prop mesh already carries generated LODs (props_lib.glb import: generate_lods). trim()
## rebuilds a mesh so its full-detail level is the most detailed LOD that fits a budget by
## size: TRIS_PER_M triangles per metre of its bounding diagonal, never under MIN_TRIS. The
## coarser LODs stay behind it for distance, with their own switch lengths. A mesh already
## under budget is returned as it is.

const TRIS_PER_M := 600.0
const MIN_TRIS := 1500
const KEEP_PART := 0.3

## Off with --no-prop-trim on the command line (the before/after look check).
static var enabled := not OS.get_cmdline_user_args().has("--no-prop-trim")
static var trimmed := 0
static var saved_tris := 0


## `scale`: how much the mesh is scaled where it stands (the library is authored at 100x).
static func budget(mesh: Mesh, scale := 1.0) -> int:
	return maxi(MIN_TRIS, int(mesh.get_aabb().size.length() * scale * TRIS_PER_M))


static func trim(mesh: Mesh, scale := 1.0) -> Mesh:
	if not enabled or not (mesh is ArrayMesh):
		return mesh
	var am := mesh as ArrayMesh
	var cap := budget(am, scale)
	var total := 0
	var infos: Array[Dictionary] = []
	for i in am.get_surface_count():
		var sd: Dictionary = RenderingServer.mesh_get_surface(am.get_rid(), i)
		infos.append(sd)
		total += int(sd.get("index_count", 0)) / 3
	if total <= cap or total == 0:
		return mesh
	# Pick one LOD step for the whole mesh: the first whose triangles, summed over surfaces,
	# fit the cap.
	var step := -1
	var levels := 99
	for sd in infos:
		levels = mini(levels, (sd.get("lods", []) as Array).size())
	for s in levels:
		var t := 0
		for sd in infos:
			t += _lod_index_count(sd, s) / 3
		if t <= cap:
			step = s
			break
	if step < 0:
		return mesh
	var out := ArrayMesh.new()
	var kept := 0
	for i in am.get_surface_count():
		var sd := infos[i]
		var arrays := am.surface_get_arrays(i)
		var lods: Array = sd.get("lods", [])
		# A part may not lose more than its share: small parts (the apples on a tree) collapse
		# to nothing in the deep LODs, so each surface stops at the last step that keeps
		# KEEP_PART of its own triangles.
		var own := int(sd.get("index_count", 0)) / 3
		var st := step
		while st >= 0 and _lod_index_count(sd, st) / 3 < int(own * KEEP_PART):
			st -= 1
		if st < 0:
			out.add_surface_from_arrays(am.surface_get_primitive_type(i), arrays, [], _all_lods(sd),
				am.surface_get_format(i) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			out.surface_set_material(i, am.surface_get_material(i))
			out.surface_set_name(i, am.surface_get_name(i))
			kept += own
			continue
		arrays[Mesh.ARRAY_INDEX] = _lod_indices(sd, lods[st])
		var rest := {}
		for j in range(st + 1, lods.size()):
			rest[float(lods[j]["edge_length"])] = _lod_indices(sd, lods[j])
		out.add_surface_from_arrays(am.surface_get_primitive_type(i), arrays, [], rest,
			am.surface_get_format(i) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		out.surface_set_material(i, am.surface_get_material(i))
		out.surface_set_name(i, am.surface_get_name(i))
		kept += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	out.resource_name = am.resource_name
	trimmed += 1
	saved_tris += total - kept
	return out


static func _all_lods(sd: Dictionary) -> Dictionary:
	var d := {}
	for lod: Dictionary in sd.get("lods", []):
		d[float(lod["edge_length"])] = _lod_indices(sd, lod)
	return d


static func _wide(sd: Dictionary) -> bool:
	return int(sd.get("vertex_count", 0)) > 65535


static func _lod_index_count(sd: Dictionary, s: int) -> int:
	var lods: Array = sd.get("lods", [])
	if s >= lods.size():
		return int(sd.get("index_count", 0))
	return (lods[s]["index_data"] as PackedByteArray).size() / (4 if _wide(sd) else 2)


static func _lod_indices(sd: Dictionary, lod: Dictionary) -> PackedInt32Array:
	var bytes: PackedByteArray = lod["index_data"]
	if _wide(sd):
		return bytes.to_int32_array()
	var n := bytes.size() / 2
	var out := PackedInt32Array()
	out.resize(n)
	for k in n:
		out[k] = bytes.decode_u16(k * 2)
	return out
