extends SceneTree
## MAP PROBE (headless, docs/MAP_AUDIT.md): what stands near each point of the RnL valley.
##   tools/bin/godot --headless --path game -s res://scenes/test/map_probe.gd -- --at=x,z;x,z [--r=4]
const BootIntentScript := preload("res://world/boot_intent.gd")
var pts: Array = []
var radius := 4.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			for p in a.substr(5).split(";"):
				var xz := p.split(",")
				pts.append(Vector2(float(xz[0]), float(xz[1])))
		if a.begins_with("--r="):
			radius = float(a.substr(4))
	_run.call_deferred()


func _run() -> void:
	BootIntentScript.driven = true
	BootIntentScript.request_new_game()
	change_scene_to_file("res://world/ranch.tscn")
	var ranch: Node = null
	for i in 1200:
		await process_frame
		ranch = current_scene
		if ranch != null and ranch.get("rnl_world") != null and ranch.get_node_or_null(^"Rnl/Props") != null:
			break
	for i in 5:
		await process_frame
	var rnl: Node3D = ranch.get("rnl_world")
	for p: Vector2 in pts:
		print("== PROBE (%.1f, %.1f) ground=%.2f" % [p.x, p.y, float(rnl.call("height_at", p.x, p.y))])
		var pl: Dictionary = rnl.get("placements")
		for key: String in pl:
			var e: Dictionary = pl[key]
			var lo := Vector3(float(e.aabb[0][0]), float(e.aabb[0][1]), float(e.aabb[0][2]))
			var hi := Vector3(float(e.aabb[1][0]), float(e.aabb[1][1]), float(e.aabb[1][2]))
			var local := AABB(Vector3(lo.x, lo.z, -hi.y), Vector3(hi.x - lo.x, hi.z - lo.z, hi.y - lo.y))
			for i in (e.xf as Array).size():
				var xf := RnlWorld.to_godot(e.xf[i])
				var box := xf * local
				var r := Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(radius)
				if r.has_point(p):
					print("  prop %s #%d at %s size %s cleared=%s" % [key, i, xf.origin, box.size, RnlLayout.cleared(xf.origin.x, xf.origin.z)])
		for mi: MeshInstance3D in rnl.find_children("*", "MeshInstance3D", true, false):
			var box := mi.global_transform * mi.get_aabb()
			if box.size.x > 150.0 and box.size.z > 150.0 and not OS.get_cmdline_user_args().has("--big"):
				continue
			var r := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
			if r.has_point(p):
				var mats := []
				for si in mi.mesh.get_surface_count():
					var m := mi.mesh.surface_get_material(si)
					mats.append(m.resource_name if m != null else "-")
				print("  mesh %s box %s mats %s" % [mi.get_path(), box, mats])
		for mi: MeshInstance3D in ranch.find_children("*", "MeshInstance3D", true, false):
			if rnl.is_ancestor_of(mi) or not mi.is_visible_in_tree() or mi.mesh == null:
				continue
			var gb := mi.global_transform * mi.get_aabb()
			if gb.size.x > 100.0:
				continue
			if Rect2(gb.position.x, gb.position.z, gb.size.x, gb.size.z).grow(radius).has_point(p):
				print("  game mesh %s box %s" % [ranch.get_path_to(mi), gb])
		for n: Node in ranch.get_children():
			if n is Node3D and n != rnl and (n as Node3D).global_position.distance_to(Vector3(p.x, (n as Node3D).global_position.y, p.y)) < radius * 2.0:
				print("  ranch child %s at %s" % [n.name, (n as Node3D).global_position])
	print("MAP_PROBE_OK")
	quit(0)
