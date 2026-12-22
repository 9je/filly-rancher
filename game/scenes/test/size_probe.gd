extends SceneTree
## EVERY PLACED THING'S HEIGHT (docs/SIZES.md), headless: the valley's props by library key, every
## model in the scene by its file, and every pony skinned to the pose she stands in.
##  RNL <key> n= h=<min..max> wd=<w x d> dressing=<n>   MODEL <file> n= h= at=<pos> under=<node>
##  PONY <node> all= <mesh>=<lo..hi> ...
##   godot --headless --path game -s res://scenes/test/size_probe.gd     SIZE_DONE
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	await Boot.frames(self, 30)
	var rnl: RnlWorld = ranch.get("rnl_world")
	var rows := {}
	for key: String in rnl.placements:
		var mesh: Mesh = rnl.lib_meshes.get(key)
		if mesh == null:
			continue
		for raw: Variant in rnl.placements[key].xf:
			var xf := RnlWorld.to_godot(raw)
			if not RnlLayout.cleared(xf.origin.x, xf.origin.z):
				_add(rows, key, xf, mesh)
	for r: Array in JSON.parse_string(FileAccess.get_file_as_string(RnlWorld.DRESSING)):
		if rnl.lib_meshes.has(String(r[0])):
			_add(rows, "D:" + String(r[0]), Transform3D(Basis(Vector3.UP, float(r[4])).scaled(Vector3.ONE * float(r[5])),
				Vector3(float(r[1]), 0, float(r[2]))), rnl.lib_meshes[String(r[0])])
	_print("RNL", rows)
	var models := {}
	for n: Node in ranch.find_children("*", "Node3D", true, false):
		if n.scene_file_path == "" or not (n.scene_file_path.ends_with(".glb") or n.scene_file_path.ends_with(".gltf")):
			continue
		if not n.find_children("*", "Skeleton3D", true, false).is_empty():
			continue
		var box := AABB()
		var first := true
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null or not mi.is_visible_in_tree():
				continue
			var wb := mi.global_transform * mi.get_aabb()
			box = wb if first else box.merge(wb)
			first = false
		if first:
			continue
		var k := n.scene_file_path.trim_prefix("res://assets/") + " <" + String(n.get_parent().name).rstrip("0123456789@") + ">"
		if not models.has(k):
			models[k] = []
		models[k].append([box.size, box.position + box.size * Vector3(0.5, 0, 0.5)])
	_print("MODEL", models)
	for sk: Skeleton3D in ranch.find_children("*", "Skeleton3D", true, false):
		_pony(sk)
	print("SIZE_DONE")
	quit()


func _add(rows: Dictionary, key: String, xf: Transform3D, mesh: Mesh) -> void:
	if not rows.has(key):
		rows[key] = []
	var s := mesh.get_aabb().size * xf.basis.get_scale()
	s.y = (xf * mesh.get_aabb()).size.y  # some copies lie on their side
	rows[key].append([s, xf.origin])


func _print(tag: String, rows: Dictionary) -> void:
	for k: String in rows:
		var lo := INF
		var hi := 0.0
		for r: Array in rows[k]:
			lo = minf(lo, r[0].y)
			hi = maxf(hi, r[0].y)
		var a: Array = rows[k][0]
		print("%s %s n=%d h=%.2f..%.2f wd=%.1fx%.1f at=%.0f,%.0f" % [tag, k, rows[k].size(), lo, hi, a[0].x, a[0].z, a[1].x, a[1].z])


## Every mesh on a skeleton, moved by its bones as the engine would.
func _pony(sk: Skeleton3D) -> void:
	var top := sk as Node
	while top.get_parent() != null and not top is CharacterBody3D and top.get_parent().name != &"People" and top.get_parent() != current_scene:
		top = top.get_parent()
	var foot := (top as Node3D).global_position.y if top is Node3D else 0.0
	var parts := ""
	var lo := INF
	var hi := -INF
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.skin == null or not mi.is_visible_in_tree():
			continue
		var mats: Array[Transform3D] = []
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(mi.skin.get_bind_name(b))
			mats.append(sk.global_transform * sk.get_bone_global_pose(maxi(bi, 0)) * mi.skin.get_bind_pose(b))
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if arr[Mesh.ARRAY_BONES] == null:
				continue
			var bs: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per := bs.size() / vs.size()
			var a := INF
			var z := -INF
			for i in range(0, vs.size(), 3):
				var y := 0.0
				for j in per:
					if ws[i * per + j] > 0.0:
						y += ws[i * per + j] * (mats[bs[i * per + j]] * vs[i]).y
				a = minf(a, y)
				z = maxf(z, y)
			var m := mi.mesh.surface_get_material(si)
			parts += " %s/%s=%.2f..%.2f" % [mi.name, m.resource_name if m != null else "", a - foot, z - foot]
			lo = minf(lo, a)
			hi = maxf(hi, z)
	if hi > lo:
		print("PONY %s all=%.2f%s" % [ranch_path(top), hi - lo, parts.left(700)])


func ranch_path(n: Node) -> String:
	return String(current_scene.get_path_to(n))
