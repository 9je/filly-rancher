extends RefCounted
## A HOUSE IN PIECES, cut out of its own model (world/the_fall.gd, world/more_acres.gd): each triangle goes to the piece
## its middle lies in. The pieces wear the house's own materials and turn about their own middles.


## `key` is asked with a triangle's middle, in `frame`'s measure, and names the piece. Returns {key: MeshInstance3D},
## children of `under`, standing where the house stands.
static func cut(house: Node3D, frame: Node3D, under: Node3D, key: Callable) -> Dictionary:
	var out := {}
	for mi: MeshInstance3D in house.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var to_frame := frame.global_transform.affine_inverse() * mi.global_transform
		# piece -> [surfaces], a surface being [arrays, material]
		var bits := {}
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(at.size()))
			var mine := {}
			for i in range(0, ix.size() - 2, 3):
				var k: Variant = key.call(to_frame * ((at[ix[i]] + at[ix[i + 1]] + at[ix[i + 2]]) / 3.0))
				if not mine.has(k):
					mine[k] = PackedInt32Array()
				mine[k].append_array([ix[i], ix[i + 1], ix[i + 2]])
			for k: Variant in mine:
				if not bits.has(k):
					bits[k] = []
				bits[k].append([_only(a, mine[k]), mi.get_active_material(s)])
		for k: Variant in bits:
			var box := AABB()
			for b: Array in bits[k]:
				for v: Vector3 in b[0][Mesh.ARRAY_VERTEX]:
					box = AABB(v, Vector3.ZERO) if box == AABB() else box.expand(v)
			var mid := box.get_center()
			var m := ArrayMesh.new()
			for b: Array in bits[k]:
				var v: PackedVector3Array = b[0][Mesh.ARRAY_VERTEX]
				for i in v.size():
					v[i] -= mid
				b[0][Mesh.ARRAY_VERTEX] = v
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b[0])
				m.surface_set_material(m.get_surface_count() - 1, b[1])
			var n := MeshInstance3D.new()
			n.mesh = m
			under.add_child(n)
			n.global_transform = mi.global_transform * Transform3D(Basis.IDENTITY, mid)
			var name_ := "%s" % [k]
			n.set_meta(&"piece", k)
			if out.has(k):
				# (A house of several meshes: the smaller part rides on the larger.)
				n.reparent(out[k])
			else:
				n.name = "Piece_%s" % name_.validate_node_name()
				out[k] = n
	return out


## The corners those triangles use, and no others.
static func _only(a: Array, ix: PackedInt32Array) -> Array:
	var new_of := {}
	var from := PackedInt32Array()
	var to := PackedInt32Array()
	to.resize(ix.size())
	for i in ix.size():
		var o := ix[i]
		if not new_of.has(o):
			new_of[o] = from.size()
			from.append(o)
		to[i] = new_of[o]
	var many: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	for t in Mesh.ARRAY_MAX:
		if a[t] == null or t == Mesh.ARRAY_INDEX or t == Mesh.ARRAY_BONES or t == Mesh.ARRAY_WEIGHTS:
			continue
		var src: Variant = a[t]
		var per: int = src.size() / many
		var dst: Variant = src.duplicate()
		dst.resize(from.size() * per)
		for i in from.size():
			for j in per:
				dst[i * per + j] = src[from[i] * per + j]
		out[t] = dst
	out[Mesh.ARRAY_INDEX] = to
	return out


## The house as one mesh that wears its own materials, for putting many of it (null when there is no model).
static func whole(house: Node3D) -> MeshInstance3D:
	for m: MeshInstance3D in house.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).ends_with("_smd") and m.mesh != null:
			return m
	return null


static func dressed(mi: MeshInstance3D) -> Mesh:
	var m := mi.mesh.duplicate() as Mesh
	for s in m.get_surface_count():
		m.surface_set_material(s, mi.get_active_material(s))
	return m
