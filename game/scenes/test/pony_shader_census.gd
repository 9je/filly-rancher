extends SceneTree
## How many distinct shaders (by code) do the ponies' materials use? A shader with new code is
## a compile the first time it draws. Prints SHADERS lines.
const Boot := preload("res://scenes/test/ps_boot.gd")


func _initialize() -> void:
	_run.call_deferred()


func _walk(m: Material, out: Dictionary, who: String) -> void:
	while m != null:
		if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
			var sh := (m as ShaderMaterial).shader
			var key := sh.code.md5_text().left(8)
			if not out.has(key):
				out[key] = {"path": sh.resource_path, "who": {}, "len": sh.code.length(), "inst": {}}
			out[key].who[who] = true
			out[key].inst[sh.get_instance_id()] = true
		m = m.next_pass


func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	await Boot.frames(self, 30)
	var out := {}
	for p in ranch.get_tree().get_nodes_in_group(&"shaded"):
		var who := String((p as Node).name)
		for mi in (p as Node).find_children("*", "MeshInstance3D", true, false):
			var g := mi as MeshInstance3D
			_walk(g.material_override, out, who)
			_walk(g.material_overlay, out, who)
			if g.mesh != null:
				for k in g.mesh.get_surface_count():
					_walk(g.get_surface_override_material(k), out, who)
					_walk(g.mesh.surface_get_material(k), out, who)
	for key in out:
		print("SHADERS %s len=%d shader_objects=%d ponies=%d path=%s e.g. %s" % [key, out[key].len, out[key].inst.size(), out[key].who.size(), out[key].path, (out[key].who.keys() as Array).slice(0, 3)])
	print("SHADERS_DONE distinct=%d" % out.size())
	quit(0)
