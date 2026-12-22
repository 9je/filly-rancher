extends SceneTree
## BAKES THE MIX-AND-MATCH GALLERIES (character customization 2026-12-11). For every adult
## donor (and each hair-only one) and each part kind (mane, tail, head), the part grafted onto
## one plain body in the
## tint keys (ui/style_icon_tint.gd recolours them to hers), into
## res://assets/ui/style_icons/part_<kind>_<donor>.png, and the list of donors offering a
## distinct part into res://data/part_catalog.json. Run again when the donor list changes:
##   scratchpad/gpu_run.sh parts <png> -s res://scenes/test/part_icons.gd
const PonyVisualsScript := preload("res://actors/pony/pony_visuals.gd")
const PonyPaintScript := preload("res://systems/pony_paint.gd")
const PonyLookScript := preload("res://systems/pony_look.gd")
const PartGraftScript := preload("res://systems/part_graft.gd")
const StockPaletteScript := preload("res://systems/stock_palette.gd")
const OUT := "res://assets/ui/style_icons"
const SIZE := 128
const BASE := &"bonbon"
## kind: [view direction, target, half height]
const VIEWS := {
	&"mane": [Vector3(0.7, 0.15, -1.0), Vector3(0, 1.62, -0.35), 0.62],
	&"tail": [Vector3(1.0, 0.12, 0.35), Vector3(0, 0.95, 0.75), 0.8],
	&"head": [Vector3(0.45, 0.05, -1.0), Vector3(0, 1.68, -0.55), 0.42],
}
var only := ""
## --new: leave the pictures that exist alone.
var only_new := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
		elif a == "--new":
			only_new = true
	_run.call_deferred()


## Donor ids with a distinct part of `kind` (by mesh name), first donor wins.
func _distinct(kind: StringName) -> Array[StringName]:
	var table := DonorTable.load_table()
	var seen := {}
	# The Mane Six's own hair leads the strip: it is what most players look for first (N2).
	var out: Array[StringName] = []
	var ids: Array[StringName] = DonorTable.HAIR_ONLY.duplicate()
	for d: Dictionary in table.donors:
		var id := StringName(d.get("id", ""))
		# A filly's head, or one off a body that is not whole, stays out. Their hair is fine: the
		# Crusaders and Kerfuffle wear adult manes on the shared rig (left out until N2).
		if kind == &"head" and (bool(d.get("foal", false)) or id in DonorTable.NOT_WHOLE):
			continue
		ids.append(id)
	for id in ids:
		var ps := load(DonorTable.part_path(id)) as PackedScene
		if ps == null:
			continue
		var inst: Node = ps.instantiate()
		var parts := PartGraftScript.parts_of(inst, kind)
		if not parts.is_empty():
			var key := String(parts[0].name).to_lower()
			if not seen.has(key):
				seen[key] = true
				out.append(id)
		inst.free()
	return out


func _run() -> void:
	root.get_window().size = Vector2i(600, 600)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.93, 0.9, 0.84)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 1, 1)
	e.ambient_light_energy = 0.55
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 50, 0)
	root.add_child(sun)
	var reg := preload("res://systems/pony_registry.gd").new()
	reg.load_all("res://data/ponies")
	var cam := Camera3D.new()
	cam.fov = 30.0
	root.add_child(cam)
	var catalog := {}
	var made := 0
	for kind: StringName in [&"mane", &"tail", &"head"]:
		var ids := _distinct(kind)
		catalog[String(kind)] = ids.map(func(x: StringName) -> String: return String(x))
		if only != "" and only != String(kind):
			continue
		for id in ids:
			if only_new and FileAccess.file_exists(OUT.path_join("part_%s_%s.png" % [kind, id])):
				continue
			var body: Node3D = PonyVisualsScript.build(reg.by_id(StockPaletteScript.IDS[0]),
				DonorTable.model_path(BASE), {kind: id} if id != BASE else {})
			if body == null:
				continue
			root.add_child(body)
			for sim: SkeletonModifier3D in body.find_children("*", "SpringBoneSimulator3D", true, false):
				sim.active = false
			var look := PonyLookScript.new()
			look.donor = BASE
			look.race = &"earth"
			look.coat = StyleIconTint.KEY_COAT
			look.mane = StyleIconTint.KEY_MANE
			look.tail = look.mane
			look.mane2 = look.mane
			PonyPaintScript.apply(body, look)
			var v: Array = VIEWS[kind]
			var dist: float = float(v[2]) / tan(deg_to_rad(cam.fov * 0.5))
			cam.global_position = (v[1] as Vector3) + (v[0] as Vector3).normalized() * dist
			cam.look_at(v[1])
			cam.make_current()
			for k in 8:
				await process_frame
			var img := root.get_texture().get_image()
			var side := mini(img.get_width(), img.get_height())
			var crop := img.get_region(Rect2i((img.get_width() - side) / 2, (img.get_height() - side) / 2, side, side))
			crop.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
			crop.save_png(ProjectSettings.globalize_path(OUT.path_join("part_%s_%s.png" % [kind, id])))
			body.free()
			made += 1
	var f := FileAccess.open(PartGraftScript.CATALOG_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(catalog, "\t"))
	f.close()
	print("PART_CATALOG mane=%d tail=%d head=%d" % [catalog["mane"].size(), catalog["tail"].size(), catalog["head"].size()])
	print("PART_ICONS_OK %d" % made)
	print("SHOT_OK")
	quit(0)
