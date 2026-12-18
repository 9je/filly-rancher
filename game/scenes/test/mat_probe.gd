extends SceneTree
## MATERIAL PROBE (headless, docs/MAP_AUDIT.md round 3): the toon materials an RnL prop wears
## after ToonStyler, by prop key substring.
##   tools/bin/godot --headless --path game -s res://scenes/test/mat_probe.gd -- --keys=haybale,tree5
const DIR := "res://assets/converted/rnl/"


func _initialize() -> void:
	var keys: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--keys="):
			keys = a.substr(7).split(",")
	var lib := (load(DIR + "props_lib.glb") as PackedScene).instantiate() as Node3D
	root.add_child(lib)
	ToonStyler.style(lib, &"prop", null, 1.0)
	for mi: MeshInstance3D in lib.find_children("*", "MeshInstance3D", true, false):
		var key := String(mi.name) if not String(mi.name).begins_with("Mesh") else String(mi.get_parent().name)
		var hit := false
		for k in keys:
			if key.contains(k):
				hit = true
		if not hit:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			var line := "%s s%d %s" % [key, i, m.resource_name if m != null else "-"]
			if m is ShaderMaterial:
				var sm := m as ShaderMaterial
				var tex: Variant = sm.get_shader_parameter(&"albedo_texture")
				line += " albedo=%s use_tex=%s tex=%s" % [sm.get_shader_parameter(&"albedo"),
					sm.get_shader_parameter(&"use_texture"), (tex as Texture2D).resource_path if tex is Texture2D else "-"]
			elif m is StandardMaterial3D:
				var st := m as StandardMaterial3D
				line += " STD albedo=%s tex=%s" % [st.albedo_color, st.albedo_texture.resource_path if st.albedo_texture != null else "-"]
			else:
				line += " %s" % m
			print("MAT ", line)
	lib.free()
	print("MAT_PROBE_OK")
	quit(0)
