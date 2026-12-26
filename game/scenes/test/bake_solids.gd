extends SceneTree
## data/solid_book.res (systems/solid_book.gd): the triangles things are solid with; and data/crowd_shapes.res. Headless.
##   -- [--add=<abs file of --solids-noted= lines>] [--dry]     What is in the book already is made again.   SOLIDS_DONE
const Book := preload("res://systems/solid_book.gd")


## And the shapes of the little animals in the wood's hall (world/everfree_hall.gd), each kind one mesh.
func _crowd() -> void:
	const Hall := preload("res://world/everfree_hall.gd")
	var out := {}
	for kind: String in ["hen", "bird", "bunny"]:
		var n: Node3D = Hall._one(kind, 0, false)
		root.add_child(n)
		n.global_transform = Transform3D.IDENTITY
		var key := kind
		for mi: MeshInstance3D in Hall._shown(n):
			for s in mi.mesh.get_surface_count():
				key += " %d" % (mi.mesh as ArrayMesh).surface_get_array_len(s)
		out[key] = Hall.shape_of(n)
		print("SOLIDS crowd ", key)
		n.queue_free()
	var res := Resource.new()
	res.set_meta(&"shapes", out)
	print("SOLIDS saved ", ResourceSaver.save(res, Hall.SHAPES, ResourceSaver.FLAG_COMPRESS))


func _initialize() -> void:
	_bake.call_deferred()


func _bake() -> void:
	_crowd()
	var want := {}
	Book.open()
	for k: String in Book._book:
		want[k] = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--add="):
			for l in FileAccess.get_file_as_string(a.substr(6)).split("\n", false):
				want[l] = true
	var files := {}
	for k: String in want:
		var p := k.trim_prefix("hull ")
		if p.contains(".glb"):
			files["res://assets/" + p.left(p.find(".glb") + 4)] = true
	var out := {}
	var was := 0
	var now := 0
	var names := files.keys()
	names.sort()
	for path: String in names:
		if not ResourceLoader.exists(path):
			print("SOLIDS gone: ", path)
			continue
		var n: Node = (load(path) as PackedScene).instantiate()
		var all := n.find_children("*", "MeshInstance3D", true, false)
		if n is MeshInstance3D:
			all.append(n)
		var whole := "hull " + path.trim_prefix("res://assets/")
		if want.has(whole):
			out[whole] = Book.round_all(n)
		for mi: MeshInstance3D in all:
			var key := Book.key_of(mi.mesh)
			if want.has(key) and not out.has(key):
				var f := (mi.mesh.create_trimesh_shape() as ConcavePolygonShape3D).get_faces()
				var s := lighter(f, ["Floor", "Deck", "Hit", "In"].any(func(w: String) -> bool: return String(mi.name).begins_with(w)))
				was += f.size() / 3
				now += s.size() / 3
				var off := astray(f, s)
				print("SOLID %-60s %6d -> %5d triangles, at most %.3f m off" % [key.get_slice(" ", 1), f.size() / 3, s.size() / 3, off])
				out[key] = s
		n.free()
	for k: String in want:
		if not out.has(k) and k.contains(".glb"):
			print("SOLIDS no such mesh any more: ", k)
	print("SOLIDS %d things, %d -> %d triangles" % [out.size(), was, now])
	if not OS.get_cmdline_user_args().has("--dry"):
		var res := Resource.new()
		res.set_meta(&"solids", out)
		print("SOLIDS saved ", ResourceSaver.save(res, Book.FILE, ResourceSaver.FLAG_COMPRESS))
	print("SOLIDS_DONE")
	quit()


## `faces` with the triangles it can spare taken out.
static func lighter(faces: PackedVector3Array, tread := true) -> PackedVector3Array:
	var box := AABB(faces[0], Vector3.ZERO)
	for v in faces:
		box = box.expand(v)
	if faces.size() < 180:
		return faces
	# (Stones, walls and roofs may be a little further off than what you stand on.)
	var slack := Book.SLACK if tread else clampf(box.get_longest_axis_size() * 0.005, Book.SLACK, Book.SLACK * 4.0)
	var most := slack * 2.0
	for go in 5:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in faces:
			st.add_vertex(v)
		st.index()
		var idx := st.generate_lod(slack / box.get_longest_axis_size())
		var vs: PackedVector3Array = st.commit_to_arrays()[Mesh.ARRAY_VERTEX]
		var out := PackedVector3Array()
		out.resize(idx.size())
		for i in idx.size():
			out[i] = vs[idx[i]]
		if idx.size() >= 3 and astray(faces, out) < most:
			return out if out.size() < faces.size() else faces
		slack *= 0.5
	return faces


## How far a corner of `faces` can be from the nearest triangle of `out` (80 of them looked at).
static func astray(faces: PackedVector3Array, out: PackedVector3Array) -> float:
	var most := 0.0
	var by := maxi(1, faces.size() / 80)
	for i in range(0, faces.size(), by):
		var p := faces[i]
		var best := INF
		for t in range(0, out.size(), 3):
			var d := _off(p, out[t], out[t + 1], out[t + 2])
			if d < best:
				best = d
				if best < 1e-6:
					break
		most = maxf(most, best)
	return sqrt(most)


static func _off(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> float:
	var n := (b - a).cross(c - a)
	var l := n.length_squared()
	if l > 1e-14:
		var q := p - n * ((p - a).dot(n) / l)
		if (b - a).cross(q - a).dot(n) >= 0.0 and (c - b).cross(q - b).dot(n) >= 0.0 and (a - c).cross(q - c).dot(n) >= 0.0:
			return p.distance_squared_to(q)
	var best := INF
	for e: Array in [[a, b], [b, c], [c, a]]:
		best = minf(best, p.distance_squared_to(Geometry3D.get_closest_point_to_segment(p, e[0], e[1])))
	return best
