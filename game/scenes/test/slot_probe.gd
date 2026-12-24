extends SceneTree
## HOW MANY OBJECTS HOLD PER-OBJECT SHADER VALUES (dither_fade and the like), and what happens to one
## that gets none: -- --fill=<n> puts n toon boxes in first, then Spike. --ranch counts the real game.
##   SLOTS <where> <objects> of <room>        SLOT_DONE
func _initialize() -> void:
	_run.call_deferred()


static func uses(m: Material) -> bool:
	while m != null:
		if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
			var c := (m as ShaderMaterial).shader.code
			if c.contains("dither") or c.contains("bounce.gdshaderinc") or c.contains("instance uniform") or c.contains("hair.gdshaderinc"):
				return true
		m = m.next_pass
	return false


static func holds(g: GeometryInstance3D) -> bool:
	if uses(g.material_override) or uses(g.material_overlay):
		return true
	var mesh: Mesh = null
	if g is MeshInstance3D:
		mesh = (g as MeshInstance3D).mesh
	elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
		mesh = (g as MultiMeshInstance3D).multimesh.mesh
	if mesh == null:
		return false
	for i in mesh.get_surface_count():
		if g is MeshInstance3D and uses((g as MeshInstance3D).get_surface_override_material(i)):
			return true
		if uses(mesh.surface_get_material(i)):
			return true
	return false


func _count(where: String) -> void:
	var n := 0
	var by := {}
	for g: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		if not holds(g):
			continue
		n += 1
		var p: Node = g
		while p.get_parent() != null and p.get_parent() != current_scene and p.get_parent() != root:
			p = p.get_parent()
		by[String(p.name)] = int(by.get(String(p.name), 0)) + 1
	var room := int(ProjectSettings.get_setting("rendering/limits/global_shader_variables/buffer_size", 65536)) / 16
	print("SLOTS %s %d of %d (drawn things in all %d)" % [where, n, room, root.find_children("*", "GeometryInstance3D", true, false).size()])
	var ks := by.keys()
	ks.sort_custom(func(a: String, b: String) -> bool: return by[a] > by[b])
	for k: String in ks.slice(0, 14):
		print("   %5d %s" % [by[k], k])


func _run() -> void:
	ToonStyler.shading_enabled = true
	var out := ""
	var fill := 0
	var ranch := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--fill="):
			fill = int(a.substr(7))
		ranch = ranch or a == "--ranch"
	if ranch:
		var r: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
		while not bool(r.get("boot_done")):
			await process_frame
		for i in 60:
			await process_frame
		_count("boot")
		var last := root.find_children("*", "GeometryInstance3D", true, false).size()
		for id: String in ["deep_everfree", "appleloosa", "crystal_caves", "tide_beach", "cloudsdale", "rainbow_factory"]:
			var a: Node3D = r.call(id)
			for i in 5:
				await process_frame
			if a != null and a.has_method("_build") and not bool(a.get("_built")):
				a.call("_build")
			for i in 400:
				await process_frame
			var now := root.find_children("*", "GeometryInstance3D", true, false).size()
			var held := 0
			for g: GeometryInstance3D in (a.find_children("*", "GeometryInstance3D", true, false) if a != null else []):
				held += int(holds(g))
			print("SLOTS place %s +%d, all now %d, built %s, holding %d" % [id, now - last, now, a.get("_built") if a != null else "-", held])
			last = now
		var one: PonyData = load("res://data/ponies/twilight.tres")
		var b := PonyVisuals.build(one)
		root.add_child(b)
		var per := 0
		for g: GeometryInstance3D in b.find_children("*", "GeometryInstance3D", true, false):
			per += 1
		print("SLOTS one pony %d" % per)
	else:
		DirAccess.make_dir_recursive_absolute(out)
		var w := Node3D.new()
		root.add_child(w)
		var cam := Camera3D.new()
		w.add_child(cam)
		cam.position = Vector3(0, 0.9, 3.2)
		cam.make_current()
		var sun := DirectionalLight3D.new()
		w.add_child(sun)
		sun.rotation = Vector3(-0.8, 0.4, 0)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/toon.gdshader")
		var box := BoxMesh.new()
		box.size = Vector3.ONE * 0.05
		for i in fill:
			var mi := MeshInstance3D.new()
			mi.mesh = box
			mi.material_override = m
			w.add_child(mi)
			mi.position = Vector3((i % 100) * 0.1 - 5.0, 2.4 + (i / 100) * 0.1, -6)
		for i in 5:
			await process_frame
		var s := SpikeActor.new()
		w.add_child(s)
		for i in 30:
			await process_frame
		_count("fill %d" % fill)
		if DisplayServer.get_name() != "headless":
			root.get_texture().get_image().save_png(out.path_join("fill_%d.png" % fill))
	print("SLOT_DONE")
	quit(0)
