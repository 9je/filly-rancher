extends SceneTree
## NOTHING IS IN THE TRAIN'S WAY (owner 2026-12-24: "Riding the train we drive through several objects"): every mesh with a
## corner inside what the train sweeps, from the tunnel to where it stops, and the same on the far line.   RAIL <what> <where>   RAIL_DONE n
const Boot := preload("res://scenes/test/ps_boot.gd")
var found := {}
var boxes: Array[AABB] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node3D = await Boot.boot(self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	paused = false
	Cinematic.shared(self).skip()
	ranch.get("_world").call("set_elapsed", 1200.0 * 4 + 400.0)
	var town := ranch.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.get_script() != null and (n.get_script() as Script).resource_path.ends_with("/appleloosa.gd"))
	if town.is_empty():
		print("RAIL_FAIL no town")
		return quit(1)
	var t: Node3D = town[0]
	ranch.call("_place_player", Vector3(-61.0, 6.0, -36.0), 0.0)
	await create_timer(8.0).timeout
	var train: Node3D = t.get("train")
	print("RAIL train at %s" % train.global_position)
	var z: float = t.get("RAIL_Z")
	var y: float = t.get("RAIL_Y")
	# (As wide as the carriages' sides, from over the rails to the roof; the engine stands 20 m on from the middle.)
	var x := -120.0
	while x < float(t.get("PARKED")) + 20.0:
		boxes.append(AABB(Vector3(x, y + 0.9, z - 1.25), Vector3(4.0, 2.5, 2.5)))
		x += 4.0
	var all := boxes[0]
	for b in boxes:
		all = all.merge(b)
	for g: Node in root.find_children("*", "MeshInstance3D", true, false):
		var m := g as MeshInstance3D
		if m.mesh != null and m.is_visible_in_tree() and not train.is_ancestor_of(m) and not (ranch.get("player") as Node).is_ancestor_of(m):
			_look(m, m.mesh, m.global_transform, all)
	for g: Node in root.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := g as MultiMeshInstance3D
		if mm.multimesh == null or mm.multimesh.mesh == null or not mm.is_visible_in_tree() or mm.multimesh.transform_format != MultiMesh.TRANSFORM_3D:
			continue
		for i in mm.multimesh.instance_count:
			_look(mm, mm.multimesh.mesh, mm.global_transform * mm.multimesh.get_instance_transform(i), all)
	for k: String in found:
		print("RAIL %s %s" % [k, found[k]])
	print("RAIL_DONE %d" % found.size())
	quit()


func _look(n: Node, mesh: Mesh, xf: Transform3D, all: AABB) -> void:
	# (Shrunk to nothing: appleloosa.gd _open_line.)
	if xf.basis.get_scale().length() < 0.01:
		return
	if not (xf * mesh.get_aabb()).intersects(all):
		return
	var faces := mesh.get_faces()
	var hits := 0
	var at := Vector3.ZERO
	for i in range(0, faces.size() - 2, 3):
		var a := xf * faces[i]
		var b := xf * faces[i + 1]
		var c := xf * faces[i + 2]
		for q: Vector3 in [a, b, c, (a + b) * 0.5, (b + c) * 0.5, (c + a) * 0.5, (a + b + c) / 3.0]:
			if all.has_point(q):
				hits += 1
				at = q
				break
	if hits > 0:
		found[str(n.get_path()).right(110)] = "%d of %d faces, by %s, from %s size %s" % [hits, faces.size() / 3, at.round(), xf.origin.round(), (xf.basis.get_scale() * mesh.get_aabb().size).round()]
