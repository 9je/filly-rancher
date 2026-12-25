extends SceneTree
## WHICH "CUT OUT" PICTURES HAVE NO HOLES (lag 1A, 2026-12-25): the map's converter marked nearly every material as cut
## out, and a cut-out is the dearest way there is to draw a wall (systems/toon_styler.gd cut_shader). This looks at every
## such picture once and writes the ones without a single hole to data/solid_textures.json.
##   headless: -s res://scenes/test/bake_solid_textures.gd        SOLID_BAKE_DONE
const FILES := ["res://assets/converted/rnl/", "res://assets/converted/props/", "res://assets/models/", "res://assets/converted/"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var files: Array[String] = []
	for d: String in FILES:
		_glbs(d, files)
	var solid := {}
	var holes := {}
	var n := 0
	for f in files:
		var scene := load(f) as PackedScene
		if scene == null:
			continue
		var node := scene.instantiate()
		for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			for i in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
				var m := mi.get_active_material(i) as BaseMaterial3D
				if m == null or m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED or m.albedo_texture == null:
					continue
				n += 1
				var key := m.albedo_texture.resource_path
				if key.is_empty() or solid.has(key) or holes.has(key):
					continue
				(holes if _holed(m.albedo_texture) else solid)[key] = f.get_file()
		node.free()
	var keys := solid.keys()
	keys.sort()
	var out := FileAccess.open("res://data/solid_textures.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(keys, "\t") + "\n")
	print("SOLID_BAKE files=%d cut surfaces=%d solid=%d with holes=%d" % [files.size(), n, solid.size(), holes.size()])
	for h: String in holes:
		print("HOLED %s (%s)" % [h.get_file(), holes[h]])
	print("SOLID_BAKE_DONE")
	quit()


static func _holed(t: Texture2D) -> bool:
	var img := t.get_image()
	if img == null:
		return true
	if img.is_compressed():
		img.decompress()
	if img.detect_alpha() == Image.ALPHA_NONE:
		return false
	img.convert(Image.FORMAT_RGBA8)
	var d := img.get_data()
	var end := img.get_width() * img.get_height() * 4
	for i in range(3, end, 4):
		if d[i] < 250:
			return true
	return false


func _glbs(dir: String, into: Array[String]) -> void:
	for f in ResourceLoader.list_directory(dir):
		if f.ends_with("/"):
			if dir + f != "res://assets/converted/rnl/" or dir.ends_with("rnl/"):
				_glbs(dir + f, into)
		elif f.ends_with(".glb") and not into.has(dir + f):
			into.append(dir + f)
