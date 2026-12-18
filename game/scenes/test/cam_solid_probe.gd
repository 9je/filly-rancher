extends SceneTree
## CAMERA SOLIDITY SWEEP (headless, docs/MAP_AUDIT.md M13): every tall thing in the valley the
## third-person lens could sit inside. For each mesh or multimesh instance taller than 1.6 m and
## wider than 1 m, rays at lens height (1.2, 2.2, 3.2 m over its foot) run in from 8 sides
## toward its middle against the camera's probe mask (camera_rig.gd probe_mask). An instance
## none of the 24 rays is stopped by is listed: the lens can be swung into it.
##   tools/bin/godot --headless --path game -s res://scenes/test/cam_solid_probe.gd
const BootIntentScript := preload("res://world/boot_intent.gd")
const Layers := preload("res://world/collision_layers.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	var ranch: Node = null
	for i in 1500:
		await process_frame
		ranch = current_scene
		if ranch != null and ranch.get("rnl_world") != null and ranch.get_node_or_null(^"Rnl/Props") != null \
				and ranch.get("people") != null and i > 60:
			break
	for i in 30:
		await physics_frame
	var space := (ranch as Node3D).get_world_3d().direct_space_state
	var mask := Layers.WORLD | Layers.CANOPY
	var rnl: Node = ranch.get("rnl_world")
	var boxes: Array = []  # [label, AABB]
	for n: Node in ranch.find_children("*", "", true, false):
		if not n is GeometryInstance3D or not (n as Node3D).is_visible_in_tree():
			continue
		if _under_body(n):
			continue
		if n is MultiMeshInstance3D:
			continue  # the headless server keeps no instance transforms: rebuilt below
		elif n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			boxes.append([String(ranch.get_path_to(n)), (n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()])
	# The RnL props and the round-1 dressing, from their own data (rnl_world.gd _build_props, _dress).
	var aabbs := {}
	for mmi: MultiMeshInstance3D in rnl.find_children("*", "MultiMeshInstance3D", true, false):
		if mmi.multimesh != null and mmi.multimesh.mesh != null:
			aabbs[String(mmi.name).trim_suffix("_dressing")] = mmi.multimesh.mesh.get_aabb()
	var pl: Dictionary = rnl.get("placements")
	for key: String in pl:
		if not aabbs.has(key):
			continue
		var raws: Array = pl[key].xf
		for i in raws.size():
			var xf := RnlWorld.to_godot(raws[i])
			if RnlLayout.cleared(xf.origin.x, xf.origin.z):
				continue
			xf.origin.y += float(rnl.call("pad_delta", xf.origin.x, xf.origin.z))
			boxes.append(["%s#%d" % [key, i], xf * (aabbs[key] as AABB)])
	var rows: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://world/data/valley_dressing.json"))
	for r: Array in rows:
		if not aabbs.has(r[0]):
			continue
		var x := float(r[1])
		var z := float(r[2])
		var xf := Transform3D(Basis(Vector3.UP, float(r[4])).scaled(Vector3.ONE * float(r[5])),
			Vector3(x, float(rnl.call("height_at", x, z)) + float(r[3]), z))
		boxes.append(["dress:%s" % r[0], xf * (aabbs[r[0]] as AABB)])
	var open := 0
	var checked := 0
	for b: Array in boxes:
		var box: AABB = b[1]
		var w := minf(box.size.x, box.size.z)
		if box.size.y < 1.6 or w < 1.0 or maxf(box.size.x, box.size.z) > 70.0:
			continue
		var c := box.get_center()
		var foot := float(rnl.call("height_at", c.x, c.z)) if rnl != null else box.position.y
		if box.end.y < foot + 1.4 or box.position.y > foot + 3.0:
			continue  # under the ground, or floating over the lens (a sign, a balloon)
		checked += 1
		var stopped := 0
		var reach := Vector2(box.size.x, box.size.z).length() * 0.5 + 3.0
		for hgt: float in [1.2, 2.2, 3.2]:
			var y := foot + hgt
			if y > box.end.y - 0.2:
				continue
			for k in 8:
				var a := TAU * k / 8.0
				var from := Vector3(c.x + cos(a) * reach, y, c.z + sin(a) * reach)
				var to := Vector3(c.x, y, c.z)
				var q := PhysicsRayQueryParameters3D.create(from, to, mask)
				q.hit_back_faces = false
				if not space.intersect_ray(q).is_empty():
					stopped += 1
		if stopped == 0:
			open += 1
			print("CAM_OPEN %s at (%.1f, %.1f, %.1f) size (%.1f, %.1f, %.1f)" % [b[0], c.x, foot, c.z,
				box.size.x, box.size.y, box.size.z])
	print("CAM_SOLID_PROBE_OK checked=%d open=%d" % [checked, open])
	quit(0)


func _under_body(n: Node) -> bool:
	var p := n.get_parent()
	while p != null:
		if p is CharacterBody3D or p is RigidBody3D:
			return true
		p = p.get_parent()
	return false
