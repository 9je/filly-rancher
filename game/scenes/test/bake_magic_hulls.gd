extends SceneTree
## THE OUTLINES A HORN'S GLOW IS DRAWN ROUND (systems/horn_glow.gd): each thing somepony holds up, all its parts as one
## mesh, its corners welded so that nothing opens when it is drawn bigger. Run again when one of these models changes, or
## for a new one:   tools/bin/godot-4.7.2 --headless --path game -s res://scenes/test/bake_magic_hulls.gd
const IDS: Array[String] = ["cloth_bolt", "chaise", "magic_ball", "tw_diary", "lyre", "note", "lantern", "turntable", "apple", "daffodil",
	"rr_spool", "odd_smarty", "moon_swing", "barrel", "sm_barrel", "sm_crate"]
const DIR := "res://data/magic_hulls/"


func _initialize() -> void:
	_run.call_deferred()


## Every horn there is: the cast's own, the long one a painted pony gets on each body, and the two sisters'.
func _horns() -> void:
	var horns := load("res://systems/horn_glow.gd") as Script
	var on := Node3D.new()
	root.add_child(on)
	if FileAccess.file_exists(DIR + "horns.res"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "horns.res"))
	var bodies: Array[Node] = []
	var folk := load("res://world/gala_folk.gd") as Script
	for f in ResourceLoader.list_directory("res://data/ponies"):
		var id := f.get_basename()
		var a := StageActor.spawn(on, StringName(id), Vector3.ZERO)
		bodies.append(a)
		if horns.call("horn_of", a) != null:
			var b: Node3D = folk.call("build", PonyLook.from_stock({"v": 2, "donor": id, "race": "unicorn", "coat": "f6e3b8", "mane": "7a4ad0", "eyes": "3a9ad8"}))
			on.add_child(b)
			bodies.append(b)
	for who: String in ["celestia", "luna", "moondancer", "flim", "flam", "dame", "blueblood"]:
		bodies.append(folk.call("actor", on, who, Vector3.ZERO))
	for b in bodies:
		horns.call("of", b)
	var kept: Dictionary = horns.get("_shapes")
	for k: String in kept:
		print("HORN ", k)
	var r := Resource.new()
	r.set_meta(&"horns", kept)
	ResourceSaver.save(r, DIR + "horns.res", ResourceSaver.FLAG_COMPRESS)
	on.free()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var ids := IDS.duplicate()
	var rarity := load("res://char_games/rarity.gd") as Script
	for cut: Variant in rarity.get_script_constant_map().get("CUTS", []):
		ids.append(String(cut))
	for id in ids:
		var path := "res://assets/models/games/%s.glb" % id
		if not ResourceLoader.exists(path):
			print("HULL_MISSING ", id)
			continue
		var n := (load(path) as PackedScene).instantiate() as Node3D
		var mesh := hull(n)
		ResourceSaver.save(mesh, DIR + id + ".res", ResourceSaver.FLAG_COMPRESS)
		print("HULL %s %d corners" % [id, (mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()])
		n.free()
	_horns()
	print("HULLS_DONE")
	quit()


static func hull(n: Node3D) -> ArrayMesh:
	var spots := {}
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var index := PackedInt32Array()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		var xf := Transform3D.IDENTITY
		var p: Node = m
		while p != n:
			xf = (p as Node3D).transform * xf
			p = p.get_parent()
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			var to := PackedInt32Array()
			to.resize(v.size())
			for i in v.size():
				var at := xf * v[i]
				var key := Vector3i((at * 400.0).round())
				if not spots.has(key):
					spots[key] = verts.size()
					verts.append(at)
					norms.append(Vector3.ZERO)
				to[i] = spots[key]
			for t in range(0, idx.size(), 3):
				var q := [to[idx[t]], to[idx[t + 1]], to[idx[t + 2]]]
				if q[0] == q[1] or q[1] == q[2] or q[0] == q[2]:
					continue
				index.append_array(q)
				# (Godot's front faces go round clockwise.) Weighed by the corner's angle, so a face cut in two counts once.
				var face := (verts[q[2]] - verts[q[0]]).cross(verts[q[1]] - verts[q[0]]).normalized()
				for c in 3:
					var x := (verts[q[(c + 1) % 3]] - verts[q[c]]).angle_to(verts[q[(c + 2) % 3]] - verts[q[c]])
					norms[q[c]] += face * x
	for i in norms.size():
		norms[i] = norms[i].normalized() if norms[i].length() > 0.0001 else verts[i].normalized()
	# Finer, till a corner goes round one instead of being cut off, and the edge has something to wave with.
	while verts.size() < 1000:
		var mids := {}
		var more := PackedInt32Array()
		for t in range(0, index.size(), 3):
			var q := [index[t], index[t + 1], index[t + 2]]
			var h: Array[int] = []
			for c in 3:
				var e := Vector2i(mini(q[c], q[(c + 1) % 3]), maxi(q[c], q[(c + 1) % 3]))
				if not mids.has(e):
					mids[e] = verts.size()
					verts.append((verts[e.x] + verts[e.y]) * 0.5)
					norms.append((norms[e.x] + norms[e.y]).normalized())
				h.append(mids[e])
			more.append_array([q[0], h[0], h[2], h[0], q[1], h[1], h[2], h[1], q[2], h[0], h[1], h[2]])
		index = more
	for turn in 4:
		var sum := norms.duplicate()
		for t in range(0, index.size(), 3):
			for c in 3:
				sum[index[t + c]] += norms[index[t + (c + 1) % 3]] * 0.5
		for i in norms.size():
			norms[i] = sum[i].normalized()
	# The outer shell, then the inner one, drawn in that order.
	var n1 := verts.size()
	var uvs := PackedVector2Array()
	uvs.resize(n1 * 2)
	for i in n1:
		uvs[n1 + i] = Vector2.ONE
	verts.append_array(verts.duplicate())
	norms.append_array(norms.duplicate())
	for i in index.duplicate():
		index.append(i + n1)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out
