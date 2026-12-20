extends SceneTree
## Bakes data/coat_colors.json (ToonStyler.COAT_TABLE): every pony and donor model's body
## texture, measured once on the GPU so no pony build reads a texture back again.
##   gpu: godot --path game -s res://scenes/test/bake_coat_colors.gd
const DonorTableScript := preload("res://systems/donor_table.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var out := {}
	var dirs := ["res://assets/converted/ponies/", DonorTableScript.MODEL_DIR]
	var n := 0
	for d: String in dirs:
		for f in ResourceLoader.list_directory(d):
			if not f.ends_with(".glb"):
				continue
			var scene := load(d + f) as PackedScene
			if scene == null:
				continue
			var inst := scene.instantiate()
			for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh == null:
					continue
				for i in mi.mesh.get_surface_count():
					var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
					if m == null or m.albedo_texture == null:
						continue
					# Every texture: a body that wears its mark (the Mane Six's Base_Body) is
					# asked for its coat too (ToonStyler._plain_coat).
					var p := m.albedo_texture.resource_path
					if p.is_empty() or out.has(p):
						continue
					var c := ToonStyler._dominant(m.albedo_texture, m.albedo_color)
					out[p] = [snappedf(c.r, 0.0001), snappedf(c.g, 0.0001), snappedf(c.b, 0.0001)]
					n += 1
			inst.free()
	var keys := out.keys()
	keys.sort()
	var sorted := {}
	for k in keys:
		sorted[k] = out[k]
	var fa := FileAccess.open("res://data/coat_colors.json", FileAccess.WRITE)
	fa.store_string(JSON.stringify(sorted, "\t") + "\n")
	fa.close()
	print("COAT_BAKE textures=%d" % n)
	print("COAT_BAKE_DONE")
	FileAccess.open("/home/admin/Documents/filly-rancher/scratchpad/coat.done", FileAccess.WRITE).store_string("ok")
	quit(0)
