extends RefCounted
## WHAT A MODEL IS SOLID AS, WORKED OUT ONCE (lag 1A, 2026-12-25). create_trimesh_shape() reads the mesh back from the
## graphics card, which waits for the card to finish what it is at, and then the physics engine sorts every triangle
## that is drawn: 20 to 110 ms for one house, one arch, one painted board, in the frame it was stood up in.
## data/solid_book.res holds the triangles ready to use, and no more of them than the shape needs: nothing on it is
## further than a few cm from what is drawn. A model that is not in it is read back as before, and named (--solids-noted=).
##
##   trimesh(mesh)     its shape, the same one for every copy
##   hull(model)       the furthest points of all its parts, 56 ways: what a model without a Hit is solid as
## To put more in: play the places with  -- --solids-noted=<abs file>  (any probe), then scenes/test/bake_solids.gd.
const FILE := "res://data/solid_book.res"
const SLACK := 0.02

static var _book := {}
static var _open := false
## [key, both sides], or a hull's key -> its shape.
static var _shapes := {}


## From the disk, while the game loads (ranch.gd). Asked for before: then, and there.
static func open() -> void:
	if _open:
		return
	_open = true
	if ResourceLoader.exists(FILE):
		_book = (load(FILE) as Resource).get_meta(&"solids", {})


## Which file it came in, its name there, and enough of its make that another model never passes for it.
static func key_of(mesh: Mesh) -> String:
	var am := mesh as ArrayMesh
	if am == null or not mesh.resource_path.contains("::"):
		return ""
	var many := 0
	for i in am.get_surface_count():
		many = many * 31 + am.surface_get_array_len(i) * 7 + am.surface_get_array_index_len(i)
	var box := mesh.get_aabb()
	return "%s %s %d %s" % [mesh.resource_path.get_slice("::", 0).trim_prefix("res://assets/"), mesh.resource_name, many, (box.position + box.size * 3.0).snappedf(0.01)]


static func trimesh(mesh: Mesh, both := true) -> ConcavePolygonShape3D:
	var key := key_of(mesh)
	var known: Variant = [key if key != "" else mesh, both]
	if _shapes.has(known):
		return _shapes[known]
	open()
	var t0 := BootClock.now()
	var sh: ConcavePolygonShape3D
	if _book.has(key):
		sh = ConcavePolygonShape3D.new()
		sh.set_faces(_book[key])
	else:
		_note(key)
		sh = mesh.create_trimesh_shape()
	sh.backface_collision = both
	if key != "":
		_shapes[known] = sh
	BootClock.lap("solid", t0)
	return sh


static func hull(model: Node3D) -> ConvexPolygonShape3D:
	var key := "hull " + model.scene_file_path.trim_prefix("res://assets/")
	if model.scene_file_path == "" or not _shapes.has(key):
		open()
		var t0 := BootClock.now()
		var sh := ConvexPolygonShape3D.new()
		if _book.has(key):
			sh.points = _book[key]
		else:
			_note(key)
			sh.points = round_all(model)
		_shapes[key] = sh
		BootClock.lap("hull", t0)
	return _shapes[key]


static func round_all(model: Node3D) -> PackedVector3Array:
	var all := PackedVector3Array()
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var xf := mi.transform
		var up := mi.get_parent()
		while up != model and up is Node3D:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		all.append_array(xf * mi.mesh.create_convex_shape(true, false).points)
	return furthest(all)


## The furthest of `all` 56 ways (the engine's own simplified hull took 0.4 s a prop).
static func furthest(all: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for ring in 7:
		var up := (ring - 3) / 3.0 * 0.95
		for a in 8:
			var d := Vector3(cos((a + ring * 0.5) * TAU / 8.0) * sqrt(1.0 - up * up), up, sin((a + ring * 0.5) * TAU / 8.0) * sqrt(1.0 - up * up))
			var best := all[0]
			for v in all:
				if v.dot(d) > best.dot(d):
					best = v
			if not out.has(best):
				out.append(best)
	return out


static func _note(key: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--solids-noted="):
			var path := a.get_slice("=", 1)
			var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
			f.seek_end()
			f.store_line(key)
