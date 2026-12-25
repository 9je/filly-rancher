extends SceneTree
## WHAT EACH PONY IS DRAWN AS: every mesh and surface of a few ponies as the game builds them, and by what each differs.
##   -- [--who=a,b]    PART lines; PONY_PARTS_DONE
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	ToonStyler.shading_enabled = true
	var who := "twilight,rainbowdash,lyra,derpyhooves,trixie,applebloom,caramel,octavia,carrottop"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--who="):
			who = a.substr(6)
	for id in who.split(","):
		var data := load("res://data/ponies/%s.tres" % id) as PonyData
		if data == null:
			print("PART no ", id)
			continue
		var p := PonyVisuals.build(data)
		root.add_child(p)
		await process_frame
		await process_frame
		var seen := 0
		for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
			var said: Array[String] = []
			for i in mi.mesh.get_surface_count():
				var m := mi.get_active_material(i)
				var s := ""
				if m is ShaderMaterial:
					var sm := m as ShaderMaterial
					s = sm.shader.resource_path.get_file() if sm.shader.resource_path != "" else "copy"
					for u: Dictionary in sm.shader.get_shader_uniform_list():
						var v: Variant = sm.get_shader_parameter(u.name)
						if v != null:
							s += " %s=%s" % [u.name, (v as Resource).resource_path.get_file() if v is Resource else (str(v) if not v is float else "%.3f" % v)]
				elif m != null:
					s = "STD " + str((m as BaseMaterial3D).albedo_color)
				said.append("<%s ln=%s %s tris=%d fmt=%x>" % [mi.mesh.surface_get_material(i).resource_name if mi.mesh.surface_get_material(i) != null else "?", m != null and m.next_pass != null, s, (mi.mesh as ArrayMesh).surface_get_array_index_len(i) / 3, (mi.mesh as ArrayMesh).surface_get_format(i)])
			if mi.is_visible_in_tree():
				seen += said.size()
			print("PART %s %s vis=%s binds=%d blends=%d skel=%s %s" % [id, mi.name, mi.is_visible_in_tree(), mi.skin.get_bind_count() if mi.skin != null else -1, mi.mesh.get_blend_shape_count(), mi.skeleton, " ".join(said)])
		print("PONY %s surfaces seen=%d" % [id, seen])
		p.queue_free()
	print("PONY_PARTS_DONE")
	quit()
