extends RefCounted
## THE GAMES' MODELLED PROPS (playtest 2026-12-21 N25: "a circle red isn't an apple"). Every
## prop a pony's catching game lays out, and the wild food's fruit, is a small model built by
## tools/blender_props/build_game_props.py. make(&"apple") stands one up in the toon look.
##
## ONE DRAW CALL A PROP: all of them wear the same material (their colours are swatches of one
## little palette picture), so nothing new compiles when a game sets itself out. Only the parts a
## game recolours (m_tint, m_tint_l, m_tint_d) get their own copy, and a copied material keeps
## its shader.

const DIR := "res://assets/models/games/"

static var _shared: Dictionary = {}
static var _glass: StandardMaterial3D = null
static var _pal: ShaderMaterial = null


static func make(id: StringName) -> Node3D:
	var from := BootClock.now()
	var read := load(DIR + id + ".glb") as PackedScene
	from = BootClock.lap("read " + id if BootClock.on else "", from)
	var n := read.instantiate() as Node3D
	from = BootClock.lap("stand " + id if BootClock.on else "", from)
	dress(n)
	BootClock.lap("dress " + id if BootClock.on else "", from)
	_mark(n, id)
	return bright(n, _layers if id in IN_LAYERS else _bright) if id in STAYS_GOLD else n


## Their sun never goes gray, over the door or on a tag: it is the last yellow thing in a gray valley, and a gray
## card on Tumble's neck said nothing (tumble_tag_probe.gd, 2026-12-24).
const STAYS_GOLD: Array[StringName] = [&"home_tag", &"sun_tag", &"sun_card", &"acres_sun"]
static var _bright := {}
## Made in layers that lie 3 mm apart. The place in line each swatch has (shaders/ahead.gdshaderinc) is a share of the
## distance: 5 m off the gold edge came through the paper, and the tag was a plain yellow card with no sun on it.
const IN_LAYERS: Array[StringName] = [&"home_tag", &"sun_tag", &"sun_card"]
static var _layers := {}


## This one keeps its color, however gray it gets round it (shaders/gray.gdshaderinc).
static func bright(n: Node3D, made := _bright) -> Node3D:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var was := m.get_active_material(i) as ShaderMaterial
			if was == null or was in made.values():
				continue
			if not made.has(was):
				var own := was.duplicate() as ShaderMaterial
				own.set_shader_parameter(&"keeps_color", true)
				if was.next_pass is ShaderMaterial:
					own.next_pass = was.next_pass.duplicate()
					(own.next_pass as ShaderMaterial).set_shader_parameter(&"keeps_color", true)
				if is_same(made, _layers):
					own.set_shader_parameter(&"ahead_swatches", Vector2.ZERO)
				made[was] = own
			m.set_surface_override_material(i, made[was])
	return n


## The ones with Sunny Acres' sun on them, for world/sun_signs.gd: prop -> the place it counts for.
const SUNS := {&"ap_caboose": "train", &"ap_tank": "train", &"ap_box": "train", &"ap_engine": "train", &"bch_wreck": "wreck",
	&"bch_pipe": "pipe", &"cl_vat": "vat", &"sunny_back": "back"}


## The sun by itself (sun_badge), hung on something of theirs.
static func theirs(n: Node3D, place: String) -> void:
	n.add_to_group(&"acres_suns")
	n.set_meta(&"sun_place", place)


static func _mark(n: Node3D, id: StringName) -> void:
	if SUNS.has(id):
		n.add_to_group(&"acres_suns")
		n.set_meta(&"sun_place", SUNS[id])


## Every prop there is, for the shader tour (systems/shader_warmup.gd). Their scenes stay loaded,
## so a game's props also come out without a read from the disk.
static var _scenes: Array[Resource] = []


static func all_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for f in ResourceLoader.list_directory(DIR):
		if f.ends_with(".glb"):
			out.append(StringName(f.get_basename()))
	return out


static func keep(id: StringName) -> void:
	_scenes.append(load(DIR + id + ".glb"))


static func dress(root: Node3D) -> void:
	if not ToonStyler.shading_enabled:
		return
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if src == null:
				continue
			if src.resource_name == "m_pal":
				mi.set_surface_override_material(i, palette())
			elif src.resource_name == "m_cloudpal":
				mi.set_surface_override_material(i, cloud_palette())
			elif src.resource_name == "m_vegaspal":
				mi.set_surface_override_material(i, vegas_palette())
			elif src.resource_name == "m_vegasbulb":
				mi.set_surface_override_material(i, vegas_bulbs())
			elif src.resource_name == "m_cloud":
				mi.set_surface_override_material(i, cloud())
			elif src.resource_name == "m_glass":
				mi.set_surface_override_material(i, glass())
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			else:
				if not _shared.has(src.resource_name):
					_shared[src.resource_name] = ToonStyler.to_toon(src, ToonStyler.PRESETS[&"prop"])
				mi.set_surface_override_material(i, _shared[src.resource_name])


## Never cut away on the line from the lens to the player (toon.gdshader see_through): what somepony hangs on, sits on or leans on
## stays, and so does she. (Trees near the lens: RnlWorld.bark_stays.)
static func uncut(root: Node) -> void:
	for g: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		g.set_instance_shader_parameter(&"see_exempt", 1.0)


## Ground cues (world/ground_cue.gd decals) shine on the grass round this prop, not on it.
const UNCUED := 1 << 18


static func no_cues(root: Node3D) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		mi.layers = UNCUED


static func palette() -> ShaderMaterial:
	if _pal == null:
		var src := StandardMaterial3D.new()
		src.resource_name = "m_pal"
		src.albedo_texture = load(DIR + "palette.png")
		_pal = ToonStyler.to_toon(src, ToonStyler.PRESETS[&"prop"])
	return _pal


## CLOUDSDALE'S (world/cloudsdale.gd; tools/blender_props/props_cloud.py): packed cloud, with its own
## little picture of colours, and cloud, all of it one material so that one call dents all of it.
const CLOUD_DIR := "res://assets/models/cloud/"
static var _cloud_pal: ShaderMaterial = null
static var _cloud: ShaderMaterial = null


static func make_cloud(id: StringName) -> Node3D:
	var n := (load(CLOUD_DIR + id + ".glb") as PackedScene).instantiate() as Node3D
	dress(n)
	_mark(n, id)
	return n


## LAS PEGASUS' (world/las_pegasus.gd; tools/blender_props/props_vegas.py): its own picture of colors, and one material
## for every light there is.
const VEGAS_DIR := "res://assets/models/vegas/"
static var _vegas_pal: ShaderMaterial = null
static var _vegas_bulbs: ShaderMaterial = null


static func make_vegas(id: StringName) -> Node3D:
	var n := (load(VEGAS_DIR + id + ".glb") as PackedScene).instantiate() as Node3D
	dress(n)
	return n


static func vegas_palette() -> ShaderMaterial:
	if _vegas_pal == null:
		var src := StandardMaterial3D.new()
		src.resource_name = "m_vegaspal"
		src.albedo_texture = load(VEGAS_DIR + "vegas_palette.png")
		_vegas_pal = ToonStyler.to_toon(src, ToonStyler.PRESETS[&"prop"])
	return _vegas_pal


static func vegas_bulbs() -> ShaderMaterial:
	if _vegas_bulbs == null:
		_vegas_bulbs = ShaderMaterial.new()
		_vegas_bulbs.resource_name = "m_vegasbulb"
		_vegas_bulbs.shader = load("res://shaders/vegas_bulb.gdshader")
		_vegas_bulbs.set_shader_parameter(&"picture", load(VEGAS_DIR + "vegas_palette.png"))
	return _vegas_bulbs


static func cloud_palette() -> ShaderMaterial:
	if _cloud_pal == null:
		var src := StandardMaterial3D.new()
		src.resource_name = "m_cloudpal"
		src.albedo_texture = load(CLOUD_DIR + "cloud_palette.png")
		_cloud_pal = ToonStyler.to_toon(src, ToonStyler.PRESETS[&"prop"])
		_cloud_pal.set_shader_parameter(&"shadow_tint", Color(0.74, 0.73, 0.98))
		_cloud_pal.set_shader_parameter(&"shadow_fill", 0.46)
		_cloud_pal.set_shader_parameter(&"band_softness", 0.07)
	return _cloud_pal


static func cloud() -> ShaderMaterial:
	if _cloud == null:
		_cloud = ShaderMaterial.new()
		_cloud.resource_name = "m_cloud"
		_cloud.shader = load("res://shaders/cloud.gdshader")
	return _cloud


## One flat-lit see-through material for every jug and hourglass (the shader warm-up draws the
## same kind at load).
static func glass() -> StandardMaterial3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.albedo_color = Color(0.82, 0.94, 1.0, 0.3)
	return _glass


## Colour a prop's tintable parts, with `glow` light of its own. Cheap to call every frame: the
## first call gives the node its own copies, later ones only set their colours.
static func tint(root: Node3D, color: Color, glow := 0.0) -> void:
	if root == null or not ToonStyler.shading_enabled:
		return
	var mine: Array = root.get_meta(&"tints", [])
	if mine.is_empty():
		var parts := root.find_children("*", "MeshInstance3D", true, false)
		if root is MeshInstance3D:
			parts.append(root)
		for mi: MeshInstance3D in parts:
			for i in mi.mesh.get_surface_count():
				var m := mi.get_surface_override_material(i) as ShaderMaterial
				if m == null or not m.resource_name.begins_with("m_tint"):
					continue
				var own := m.duplicate() as ShaderMaterial
				if m.next_pass != null:
					own.next_pass = m.next_pass.duplicate()
				# And its far-off twin (ToonStyler.BARE_META): a shirt went black where its pony lost its lines.
				if m.has_meta(ToonStyler.BARE_META):
					own.set_meta(ToonStyler.BARE_META, (m.get_meta(ToonStyler.BARE_META) as Material).duplicate())
				mi.set_surface_override_material(i, own)
				mine.append(own)
		root.set_meta(&"tints", mine)
	for m: ShaderMaterial in mine:
		var c := color
		if m.resource_name == "m_tint_l":
			c = color.lerp(Color.WHITE, 0.45)
		elif m.resource_name == "m_tint_d":
			c = Color.from_hsv(color.h, minf(color.s * 1.12 + 0.03, 1.0), color.v * 0.76)
		for each: Variant in [m, m.get_meta(ToonStyler.BARE_META) if m.has_meta(ToonStyler.BARE_META) else null]:
			if each != null:
				(each as ShaderMaterial).set_shader_parameter(&"albedo", c)
				(each as ShaderMaterial).set_shader_parameter(&"emission", c)
				(each as ShaderMaterial).set_shader_parameter(&"emission_energy", glow)
		if m.next_pass != null:
			(m.next_pass as ShaderMaterial).set_shader_parameter(&"albedo", color)
