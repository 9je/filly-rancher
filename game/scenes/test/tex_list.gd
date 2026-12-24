extends SceneTree
## WHERE THE TEXTURE MEMORY GOES: every texture anything in the valley holds (materials, sprites, fonts left out),
## the largest first, and sums by folder and format. Works headless.
##   -s res://scenes/test/tex_list.gd -- [--top=60]   TEX_DONE
var seen := {}
var textures := {}


func _initialize() -> void:
	_run.call_deferred()


func _look(v: Variant, depth: int, who: String) -> void:
	if v is Array:
		for x: Variant in v:
			_look(x, depth, who)
		return
	if not v is Resource or seen.has(v) or depth > 7:
		return
	seen[v] = true
	if v is Texture2D or v is TextureLayered:
		textures[v] = who
	if v is ArrayMesh:
		for i in (v as ArrayMesh).get_surface_count():
			_look((v as ArrayMesh).surface_get_material(i), depth + 1, who)
	if v is ShaderMaterial and (v as ShaderMaterial).shader != null:
		for u: Dictionary in (v as ShaderMaterial).shader.get_shader_uniform_list():
			_look((v as ShaderMaterial).get_shader_parameter(u.name), depth + 1, who)
	for p: Dictionary in v.get_property_list():
		if int(p.type) in [TYPE_OBJECT, TYPE_ARRAY] and int(p.usage) & PROPERTY_USAGE_STORAGE:
			_look(v.get(p.name), depth + 1, who)


## Bytes on the card, as its import file has it (headless has no formats): lossless is 4 a pixel, packed 1.
func _kind(t: Texture) -> String:
	if t.resource_path == "" or not FileAccess.file_exists(t.resource_path + ".import"):
		return "raw?"
	var c := ConfigFile.new()
	c.load(t.resource_path + ".import")
	return "packed" if int(c.get_value("params", "compress/mode", 0)) == 2 else "RAW"


func _size(t: Texture) -> int:
	var w: int = t.call("get_width")
	var h: int = t.call("get_height")
	return int(w * h * (1.0 if _kind(t) == "packed" else 4.0) * 1.33) * (int(t.call("get_layers")) if t is TextureLayered else 1)


func _run() -> void:
	var top := 60
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--top="):
			top = int(a.substr(6))
	(load("res://world/boot_intent.gd") as Script).set("bot", true)
	var ranch: Node = await (load("res://scenes/test/ps_boot.gd") as Script).call("boot", self)
	while not bool(ranch.get("boot_done")):
		await process_frame
	Cinematic.shared(self).skip()
	for i in 200:
		await process_frame
	for n: Node in root.find_children("*", "", true, false):
		var who := String(n.get_path()).right(60)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			for i in (n as MeshInstance3D).get_surface_override_material_count():
				_look((n as MeshInstance3D).get_active_material(i), 0, who)
		for p: Dictionary in n.get_property_list():
			if int(p.type) in [TYPE_OBJECT, TYPE_ARRAY] and int(p.usage) & (PROPERTY_USAGE_STORAGE | PROPERTY_USAGE_SCRIPT_VARIABLE):
				_look(n.get(p.name), 0, who)
	var rows := []
	var by := {}
	var total := 0
	for t: Texture in textures:
		var b := _size(t)
		var f := _kind(t)
		rows.append([b, t.call("get_width"), t.call("get_height"), f, t.resource_path, textures[t]])
		var k := (t.resource_path.get_base_dir() if t.resource_path != "" else "(made at run time)") + " " + f
		by[k] = [int(by.get(k, [0, 0])[0]) + b, int(by.get(k, [0, 0])[1]) + 1]
		total += b
	rows.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	print("TEX total %d textures %.0f MB" % [rows.size(), total / 1048576.0])
	var ks := by.keys()
	ks.sort_custom(func(a: Variant, b: Variant) -> bool: return int(by[a][0]) > int(by[b][0]))
	for k: Variant in ks.slice(0, 30):
		print("TEXSUM %7.1f MB  n=%d %s" % [int(by[k][0]) / 1048576.0, by[k][1], k])
	for r: Array in rows.slice(0, top):
		print("TEX %6.1f MB %dx%d %s %s   <- %s" % [int(r[0]) / 1048576.0, r[1], r[2], r[3], r[4], r[5]])
	print("TEX_DONE")
	quit()
