extends SceneTree
## EVERYTHING DRAWN IN THE VALLEY, for tools/open_ground.py: each mesh's triangles in world space with the
## name of what it belongs to: -- --out=/abs/dir . With a screen on (headless the many-at-once meshes do not know
## where they stand). A building on a skeleton counts: the Market, the Barn and the Farmhouse are, and were left
## out till 2026-12-24, so the map had the inside of the Market down as the best field in the valley.
const BootIntentScript := preload("res://world/boot_intent.gd")
var out := ""
var f: FileAccess
var names: PackedStringArray = []
var total := 0
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _skip(n: Node) -> bool:
	return n is CharacterBody3D or n is Camera3D or n is GPUParticles3D or n is CPUParticles3D or n is CanvasLayer


func _walk(n: Node, path: String) -> void:
	if _skip(n) or (n is Node3D and not (n as Node3D).visible):
		return
	# (On a skeleton and no bigger than a hen or a pony: it does not stay where it is.)
	if n is MeshInstance3D and n.get_parent() is Skeleton3D \
			and ((n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()).get_longest_axis_size() < 3.0:
		pass
	elif n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		_put((n as MeshInstance3D).mesh, [(n as MeshInstance3D).global_transform], path)
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null and (n as MultiMeshInstance3D).multimesh.mesh != null:
		var mm := (n as MultiMeshInstance3D).multimesh
		var at: Array = []
		var many := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
		for i in many:
			at.append((n as Node3D).global_transform * mm.get_instance_transform(i))
		_put(mm.mesh, at, path + "[%d]" % many)
	for c in n.get_children():
		_walk(c, path + "/" + String(c.name))


func _put(mesh: Mesh, at: Array, path: String) -> void:
	var faces := mesh.get_faces()
	if faces.is_empty() or at.is_empty():
		return
	var id := names.size()
	names.append("%s\t%s\t%d\t%d" % [path, mesh.resource_path, faces.size() / 3, at.size()])
	f.store_32(id)
	f.store_32(faces.size())
	f.store_32(at.size())
	f.store_buffer(faces.to_byte_array())
	for x: Transform3D in at:
		f.store_buffer(PackedFloat32Array([x.basis.x.x, x.basis.x.y, x.basis.x.z, x.basis.y.x, x.basis.y.y, x.basis.y.z,
			x.basis.z.x, x.basis.z.y, x.basis.z.z, x.origin.x, x.origin.y, x.origin.z]).to_byte_array())
	total += faces.size() / 3 * at.size()


func _run() -> void:
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	var r: Node = null
	for i in 4000:
		await process_frame
		r = current_scene
		if r != null and bool(r.get("boot_done")):
			break
	for i in 10:
		await process_frame
	# The old station and its train are there from Day 3, for good: without them the map had the rails down as the best field
	# in the valley (2026-12-26).
	r.call("appleloosa").call("_stand_halt")
	for i in 10:
		await process_frame
	f = FileAccess.open(out + "/faces.bin", FileAccess.WRITE)
	_walk(r, "")
	f.close()
	var g := FileAccess.open(out + "/names.tsv", FileAccess.WRITE)
	g.store_string("\n".join(names))
	g.close()
	# The ground's height and where it is wet, every half metre.
	var h := FileAccess.open(out + "/ground.bin", FileAccess.WRITE)
	var b: Rect2 = RnlLayout.BOUNDS
	for j in int(b.size.y * 2):
		for i in int(b.size.x * 2):
			var x := b.position.x + (i + 0.5) * 0.5
			var z := b.position.y + (j + 0.5) * 0.5
			h.store_float(float(r.terrain.height_at(x, z)))
			h.store_float(1.0 if Wade.wet_at(x, z) else 0.0)
	h.close()
	print("DUMP_DONE %d meshes %d triangles" % [names.size(), total])
	quit()
