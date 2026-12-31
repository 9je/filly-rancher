class_name ToonStyler
extends RefCounted
## CONVERTS ANYTHING IMPORTED INTO THE SHOW'S LOOK. Every mesh in the game comes from
## somewhere else (SFM pony ports, PonySFM prop ports, Kenney packs, our own Blender
## scripts) with its own PBR material, and those materials are why the owner's
## 2026-09-04 playtest read the world as clashing. This walks a node tree and swaps every
## StandardMaterial3D for the one toon light model (game/shaders/toon.gdshader), keeping
## the albedo color and texture and dropping everything PBR.
##
## Materials are shared through a cache keyed by the source material, so fifty fence posts
## that shared one imported material still share one converted material and still batch.
## Ponies pass their own cache (or none) because each pony's colors are her own.
##
## Overrides, never edits: the imported resource is left untouched.

const TOON := preload("res://shaders/toon.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")

## Lines are drawn before everything else that is see-through, the sky's dome (-100) too: with the solid things, in effect.
const LINE_FIRST := -110

static var _cut: Shader


## The same light on a card with holes in it (leaves, hair): shaders/toon.gdshader with CUT_OUT set. A material with
## `alpha_scissor` must wear this one; the plain one is solid.
static func cut_shader() -> Shader:
	if _cut == null:
		_cut = Shader.new()
		_cut.code = TOON.code.replace("shader_type spatial;", "shader_type spatial;\n#define CUT_OUT")
	return _cut


## MARKED AS CUT OUT, WITHOUT A HOLE IN IT: the map's converter did that to nearly every wall and roof (603 pictures of
## 658). Looked at once, by scenes/test/bake_solid_textures.gd (run it again after converting models anew), and
## such a material is drawn as solid. A picture not in the list is taken at its word.
const SOLID_LIST := "res://data/solid_textures.json"
static var _solid: Dictionary = {}


static func has_no_holes(src: BaseMaterial3D) -> bool:
	if src.albedo_color.a < 0.99:
		return false
	if src.albedo_texture == null:
		return true
	if _solid.is_empty():
		_solid[""] = false
		var list: Variant = JSON.parse_string(FileAccess.get_file_as_string(SOLID_LIST)) if FileAccess.file_exists(SOLID_LIST) else null
		for path: String in (list if list is Array else []):
			_solid[path] = true
	return _solid.get(src.albedo_texture.resource_path, false)


## Per-category defaults. `outline_px` 0 means no outline pass at all.
const PRESETS := {
	# A softer terminator on a pony (Fable AAA round 1, #6: "the toon terminator cuts faces at
	# arbitrary angles"): a low sun still shades half her face, but as a short ramp the eye
	# reads as a rounded cheek, not a line drawn across it.
	# THE SHOW'S CEL, NOT A RAMP (Fable AAA round 2, #3: "smooth-shaded, not cel-shaded ...
	# make the 3D pony match its own card"): a hard terminator, a line you can see at a glance
	# in the coat's own deep shade, and no cast self-shadow (the sun's shadow map stair-stepped
	# across necks and flanks in hard steps; the show never draws a pony shadowing herself).
	&"pony": {"outline_px": 2.6, "rim": 0.0, "shadow_fill": 0.55, "fade_end": 42.0,
		"band_softness": 0.022, "cast_shadow": 0.0, "line_value": 0.36, "keeps_color": true},
	&"prop": {"outline_px": 1.1, "rim": 0.0, "shadow_fill": 0.34, "fade_end": 60.0},
	# The little animals (encounters/critters.gd): a pony's soft lit side and firm line, so a
	# hen or a bunny beside a pony reads as drawn by the same hand; no cast self-shadow.
	&"critter": {"outline_px": 1.8, "rim": 0.0, "shadow_fill": 0.5, "fade_end": 40.0,
		"band_softness": 0.03, "cast_shadow": 0.0, "line_value": 0.4, "keeps_color": true},
	&"building": {"outline_px": 1.3, "rim": 0.0, "shadow_fill": 0.34, "fade_end": 90.0},
	&"foliage": {"outline_px": 0.9, "rim": 0.0, "shadow_fill": 0.42, "fade_end": 50.0},
	&"flat": {"outline_px": 0.0, "rim": 0.0, "shadow_fill": 0.38, "fade_end": 0.0},
}

## ONE PALETTE FOR THE KIT (FS2.3; gap list item 2, "the art reads as a kit-bash"). Measured
## 2026-11-06 (test/test_kit_palette.gd): a few families are painted far darker than the rest
## of the valley, mean brightness 0.15 to 0.33 against 0.4 to 0.9 for the rest, and read as
## black blobs under the toon shadow. Each is lifted (albedo times this) into the band, by
## file name prefix, longest first.
const FAMILY_LIFT := {
	"saa_corn_plant": 2.6, "saa_dead_tree_large": 2.2, "saa_tree_dead": 1.6,
	"school_swingframe": 2.3, "school_picnic_table": 1.4, "mlp_apple_tree_bare": 1.35,
	"mlp_bush": 1.25,
}
## The band every family's lifted mean albedo brightness must sit in.
const KIT_VALUE_MIN := 0.36
const KIT_VALUE_MAX := 0.95


## The lift for a model file (or its basename), 1.0 for most.
static func lift_for(file: String) -> float:
	var f := file.get_file().to_lower()
	var best := ""
	for k: String in FAMILY_LIFT:
		if f.begins_with(k) and k.length() > best.length():
			best = k
	return float(FAMILY_LIFT[best]) if best != "" else 1.0


## A mane, forelock or tail surface, by its mesh or material name (they carry the shine).
static func is_hair(mesh_name: String, material_name: String) -> bool:
	var n := (mesh_name + " " + material_name).to_lower()
	return "hair" in n or "mane" in n or "tail" in n or "forelock" in n


## Outline width is multiplied by this; the graphics settings set it (0 disables lines).
static var outline_scale: float = 1.0

## FALSE UNDER THE HEADLESS DUMMY RENDERER, which cannot host a ShaderMaterial on a skinned
## body that is built and freed within a frame or two (it logs "material is null" from its
## material storage, measured on Godot 4.7.2; the Forward+ renderer is fine). Headless runs
## are logic runs: every non-visual step (race parts, hidden accessories, marks) still
## happens, only the shader swap is skipped. Tests that check the materials themselves set
## this true for their own scope.
static var shading_enabled: bool = not preload("res://systems/reader.gd").no_picture

static var _shared: Dictionary = {}


## Style every surface under `root`. Returns the number of surfaces converted.
## `category` picks a preset; `cache` is the material cache to use (pass {} for a private
## one, or omit for the process-wide shared cache).
## `lift` brightens the albedo (FAMILY_LIFT); left below zero it is the model's own, from the
## scene file `root` was instanced from, so no caller can miss it (the bought decorations did).
## `till` (Time.get_ticks_usec()): no further than this moment; -1 is told if something is left, and the next call goes on
## from there (with the same `cache`).
static func style(root: Node, category: StringName = &"prop", cache: Variant = null,
		lift: float = -1.0, till := 0) -> int:
	if root == null or not shading_enabled:
		return 0
	if lift < 0.0:
		lift = lift_for(root.scene_file_path) if root.scene_file_path != "" else 1.0
	var store: Dictionary = _shared if cache == null else cache
	var preset: Dictionary = PRESETS.get(category, PRESETS[&"prop"])
	var touched := 0
	var meshes: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		meshes.append(root)
	var mark_body: MeshInstance3D = null
	if category == &"pony":
		# (Found once: painted already, she is not known by her mark any more.)
		mark_body = root.get_meta(MARK_BODY) if till > 0 and root.has_meta(MARK_BODY) else _mark_body(meshes)
		if till > 0:
			root.set_meta(MARK_BODY, mark_body)
	for node: Node in meshes:
		var mi: MeshInstance3D = node
		if mi.mesh == null:
			continue
		for i in range(mi.mesh.get_surface_count()):
			var src: Material = mi.get_active_material(i)
			if src is StandardMaterial3D:
				var key := "%d:%s" % [src.get_instance_id(), category]
				if lift != 1.0:
					key += ":lift%.2f" % lift
				# The mark is her body's; a wing or a "Circle" handed the body's material gets
				# its plain coat (see is_mark_texture).
				if mark_body != null and mi != mark_body \
						and is_mark_texture((src as StandardMaterial3D).albedo_texture):
					key += ":plain"
					if not store.has(key):
						store[key] = to_toon(_plain_coat(src as StandardMaterial3D), preset)
						# Its texture dropped ON PURPOSE (the mark is the body's alone), which
						# the material audit (test_input/pony_material_audit.gd) is told.
						(store[key] as Material).set_meta(&"plain_coat", true)
						var twin: Variant = (store[key] as Material).get_meta(BARE_META, null)
						if twin is Material:
							(twin as Material).set_meta(&"plain_coat", true)
				elif mark_body != null and mi == mark_body \
						and is_mark_texture((src as StandardMaterial3D).albedo_texture):
					key += ":mark"
					if not store.has(key):
						var body_mat := to_toon(src as StandardMaterial3D, preset)
						body_mat.set_shader_parameter(&"mark_sides_only", true)
						body_mat.set_shader_parameter(&"mark_coat", _plain_coat(src as StandardMaterial3D).albedo_color)
						store[key] = body_mat
				var out: ShaderMaterial = store.get(key)
				if out == null and category == &"pony" and src.resource_name.begins_with("eyeball") \
						and (src as StandardMaterial3D).albedo_texture != null:
					out = sfm_eye((src as StandardMaterial3D).albedo_texture)
					store[key] = out
				if out == null and category == &"pony" and is_face_line(src as StandardMaterial3D):
					out = _face_line(src.resource_name, root)
					store[key] = out
				if out == null and category == &"pony" \
						and is_placeholder((src as StandardMaterial3D).albedo_texture):
					out = to_toon(_with_sibling_texture(src as StandardMaterial3D, root), preset)
					store[key] = out
				var ao: Texture2D = baked_ao(mi) if category != &"pony" else null
				var win: Texture2D = window_mask(mi, src as StandardMaterial3D) \
					if category != &"pony" else null
				if out == null and (ao != null or win != null):
					key += (":ao" if ao != null else "") + (":win" if win != null else "")
					out = store.get(key)
				if out == null:
					out = to_toon(src as StandardMaterial3D, preset)
					if category == &"pony":
						_keep_pastel(out, src as StandardMaterial3D)
						if src.resource_name == "body":
							out.set_shader_parameter(&"mouth_rect", MOUTH_RECT)
						# The Mane Six's rig: a hot pink mouth and an orange tongue (owner 2026-12-22,
						# "mouth too"). The same dark red and pink the others have.
						elif src.resource_name == "Base_Mouth":
							out.set_shader_parameter(&"albedo", Color(0.2, 0.03, 0.07))
						elif src.resource_name == "Base_Tongue":
							out.set_shader_parameter(&"albedo", Color(0.96, 0.5, 0.6))
						elif src.resource_name == "tongue":
							# The donors' orange tongue; the show's is pink.
							out.set_shader_parameter(&"hue_remap", Vector4(0.08, 0.14, 0.95, 0.0))
							out.set_shader_parameter(&"hue_remap_sv", Vector2(0.55, 1.0))
						# (The hair shine streak is off: Fable round 5 read it, with the rim
						# light, as "glossy plastic ... a specular hotspot". is_hair() stays.)
					if lift != 1.0:
						_lift(out, lift)
					if ao != null:
						_wear_ao(out, ao)
					if win != null:
						_wear_windows(out, win)
					store[key] = out
				mi.set_surface_override_material(i, out)
				touched += 1
				if till > 0 and Time.get_ticks_usec() > till:
					return -1
	return touched


const MARK_BODY := &"mark_body"


## THE MODEL'S BAKED AMBIENT OCCLUSION (P8; tools/blender_props/bake_ao.py): <model>_ao.png
## beside the nearest .glb this mesh came out of, or null. Read once per model and remembered.
static var _ao_maps := {}


## Off only for a before-and-after render (look_world.gd --no-ao).
static var ao_enabled := true


static func baked_ao(mi: Node) -> Texture2D:
	if not ao_enabled:
		return null
	var n: Node = mi
	while n != null and not n.scene_file_path.ends_with(".glb"):
		n = n.get_parent()
	if n == null:
		return null
	var path := n.scene_file_path.get_basename() + "_ao.png"
	if not _ao_maps.has(path):
		_ao_maps[path] = load(path) if ResourceLoader.exists(path) else null
	return _ao_maps[path]


static func _wear_ao(m: ShaderMaterial, ao: Texture2D) -> void:
	for each: Variant in [m, m.get_meta(BARE_META) if m.has_meta(BARE_META) else null]:
		if each is ShaderMaterial:
			(each as ShaderMaterial).set_shader_parameter(&"use_ao", true)
			(each as ShaderMaterial).set_shader_parameter(&"ao_texture", ao)


## A PASTEL MANE STAYS ITS COLOUR IN THE SUN (playtest 2026-11-08 item 71: "Fluttershy shows a
## white mane with no pink"). Her canon mane is a pale pink, 0.96/0.71/0.82; lit by the noon
## sun through the tone mapper it reads as white. A flat (untextured) hair colour that pale
## gets more of its own hue and a touch less value, so it comes out of the light as pink.
static func _keep_pastel(m: ShaderMaterial, src: StandardMaterial3D) -> void:
	if src.albedo_texture != null or not src.resource_name.to_lower().contains("hair"):
		return
	var c := src.albedo_color
	if c.s > 0.4 or c.v < 0.75:
		return
	var deeper := Color.from_hsv(c.h, minf(c.s * 1.9, 0.55), c.v * 0.93, c.a)
	for each: Variant in [m, m.get_meta(BARE_META) if m.has_meta(BARE_META) else null]:
		if each is ShaderMaterial:
			(each as ShaderMaterial).set_shader_parameter(&"albedo", deeper)


## THE WINDOWS PAINTED INTO A HOUSE'S TEXTURE (Fable AAA round 1, #1: "no window is warm"):
## <model>_win_<image name>.png beside the .glb, keyed out by tools/window_masks.py, or null.
## The toon shader lights the masked texels by the night_glow global.
static var _win_maps := {}


## Glass all over: our own models' m_lit_* (the Palace) and Ponyville's *_window_blue panes.
static var _all_window: ImageTexture


static func window_mask(mi: Node, src: StandardMaterial3D) -> Texture2D:
	if src != null and (src.resource_name.trim_prefix("m_").begins_with("lit_") \
			or src.resource_name.ends_with("_window_blue")):
		if _all_window == null:
			var white := Image.create(2, 2, false, Image.FORMAT_L8)
			white.fill(Color.WHITE)
			_all_window = ImageTexture.create_from_image(white)
		return _all_window
	if src == null or src.albedo_texture == null:
		return null
	var n: Node = mi
	while n != null and not n.scene_file_path.ends_with(".glb"):
		n = n.get_parent()
	if n == null:
		return null
	# The import extracts each image beside the model as <model>_<image name>.png.
	var model := n.scene_file_path.get_basename()
	var tex_path := src.albedo_texture.resource_path
	var image_name := src.albedo_texture.resource_name
	if tex_path.begins_with(model + "_"):
		image_name = tex_path.substr(model.length() + 1).get_basename()
	if image_name.is_empty():
		return null
	var path := "%s_win_%s.png" % [model, image_name]
	if not _win_maps.has(path):
		_win_maps[path] = load(path) if ResourceLoader.exists(path) else null
	return _win_maps[path]


static func _wear_windows(m: ShaderMaterial, mask: Texture2D) -> void:
	for each: Variant in [m, m.get_meta(BARE_META) if m.has_meta(BARE_META) else null]:
		if each is ShaderMaterial:
			(each as ShaderMaterial).set_shader_parameter(&"use_windows", true)
			(each as ShaderMaterial).set_shader_parameter(&"window_mask", mask)
			# One amber for every window: the farm's masked panes burned nearly white beside the town's.
			(each as ShaderMaterial).set_shader_parameter(&"window_energy", 0.45 if mask == _all_window else 0.6)
			(each as ShaderMaterial).set_shader_parameter(&"window_tint", Vector3(1.0, 0.56, 0.16))


## A TEXTURE WITH HER CUTIE MARK BAKED IN (the Mane Six's exports: CutieMark_baked). Those
## exports hand the body's material to other meshes too (the folded wings, a "Circle"), which
## read the texture at their own UVs and wore slivers of the mark (owner 2026-11-05, Rainbow
## Dash's wing: "Make sure this cutie mark bug doesn't happen anywhere").
static func is_mark_texture(tex: Texture2D) -> bool:
	if tex == null:
		return false
	var p := (tex.resource_path + " " + tex.resource_name).to_lower().replace("_", "")
	return p.contains("cutiemark")


## Of `meshes`, the one that wears a mark texture over the most vertices: her body.
static func _mark_body(meshes: Array[Node]) -> MeshInstance3D:
	var best: MeshInstance3D = null
	var most := 0
	for node: Node in meshes:
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as StandardMaterial3D
			if m != null and is_mark_texture(m.albedo_texture):
				var n: int = mi.mesh.surface_get_array_len(i)
				if n > most:
					most = n
					best = mi
	return best


## `src` without its texture, in the coat colour that texture is mostly painted.
static func _plain_coat(src: StandardMaterial3D) -> StandardMaterial3D:
	var out := src.duplicate() as StandardMaterial3D
	var tex := src.albedo_texture
	out.albedo_texture = null
	out.albedo_color = coat_of(tex, src.albedo_color)
	return out


## THE CONVERTER'S MISSING-TEXTURE PLACEHOLDER (playtest note "weird eyes", 2026-10-24,
## docs/playtest_fixes/ponies.md). Every ReVAmped pony's eyebrow and eyelashes VMT is
## `$basetexture vgui/white` tinted by `$color2 {0 0 0}`; vgui/white is an engine texture no
## pony pack ships, so SourceIO wrote its magenta-and-black "missing" checker in its place
## (`<id>_missing_white.png`), and tools/sfm_rig.py wired that straight into the base colour.
## Thirty-seven canon ponies wore purple checkered brows and lashes. A placeholder is never
## drawn: the surface gets the flat colour Source meant instead (_face_line).
## Where every ReVAmped head paints the inside of its mouth (u0, v0, u1, v1), measured on all
## 43 canon textures; shaders/toon.gdshader turns its hot magenta to the show's dark red.
const MOUTH_RECT := Vector4(0.45, 0.24, 0.55, 0.285)


static func is_placeholder(tex: Texture2D) -> bool:
	if tex == null:
		return false
	var p := (tex.resource_path + " " + tex.resource_name).to_lower()
	return p.contains("_missing_") or p.contains("missing_white") or p.contains("missing_black")


## An SFM eyebrow or eyelashes surface that has no real colour of its own: the placeholder
## checker (a conversion from before tools/sfm_rig.py learned to drop it), or the flat black
## that conversion ships now. Either way the line is drawn by _face_line, so an old and a new
## conversion of one pony look the same.
static func is_face_line(src: StandardMaterial3D) -> bool:
	var n := src.resource_name.get_slice(".", 0).to_lower()
	if n != "eyebrow" and n != "eyelashes":
		return false
	if is_placeholder(src.albedo_texture):
		return true
	var c := src.albedo_color
	return src.albedo_texture == null and maxf(c.r, maxf(c.g, c.b)) < 0.02


## Lash and brow colours, the same ones PonyPaint gives a Drifter: lashes near black (Source's
## own $color2 {0 0 0}), brows her coat darkened, the way the show draws a brow line.
const LASH_COLOR := Color(0.08, 0.06, 0.1)
const BROW_DARKEN := 0.62


static func _face_line(name: String, root: Node) -> ShaderMaterial:
	var c := LASH_COLOR
	if name.to_lower().begins_with("eyebrow"):
		var coat := coat_color(root)
		c = Color(coat.r * BROW_DARKEN, coat.g * BROW_DARKEN, coat.b * BROW_DARKEN, 1.0)
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.resource_name = name
	m.set_shader_parameter(&"albedo", c)
	m.set_shader_parameter(&"use_texture", false)
	m.set_shader_parameter(&"shadow_fill", 0.38)
	m.set_meta(&"recolored", true)
	return m


## A copy of `src` wearing the real texture of its nearest sibling instead of the placeholder.
## Marble Pie's VMT asks for `MarblePie/manetop`, a file her pack never shipped (it ships
## ManeFront and ManeSide), so her forelock came out as the magenta checker; ManeSide is the
## same grey hair painted the same way. The sibling is the material sharing the longest name
## prefix (mane* for a mane), else any hair, mane or tail texture; with none the surface is
## drawn flat in the colour the checker can never be.
static func _with_sibling_texture(src: StandardMaterial3D, root: Node) -> StandardMaterial3D:
	var want := src.resource_name.get_slice(".", 0).to_lower()
	var best: Texture2D = null
	var best_score := 0
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m == null or m == src or m.albedo_texture == null or is_placeholder(m.albedo_texture):
				continue
			var n := m.resource_name.get_slice(".", 0).to_lower()
			var score := 0
			while score < mini(n.length(), want.length()) and n[score] == want[score]:
				score += 1
			for hair in ["mane", "hair", "tail"]:
				if n.contains(hair):
					score += 1
			if score > best_score:
				best_score = score
				best = m.albedo_texture
	var out := src.duplicate() as StandardMaterial3D
	out.albedo_texture = best
	if best == null:
		out.albedo_color = coat_color(root).darkened(0.3)
	return out




## The coat a body surface WEARS: a repainted pony's (player, townsfolk, Drifter: pony_paint.gd)
## own color, not that of the model she was built from, which gave her blank gray blinks
## (2026-12-22). Alpha 0 when this surface is not a body.
static func worn_coat(mi: MeshInstance3D, surface: int) -> Color:
	var src := mi.mesh.surface_get_material(surface) as StandardMaterial3D
	if src == null or src.resource_name.get_slice(".", 0) != "body":
		return Color(0, 0, 0, 0)
	var worn := mi.get_active_material(surface) as ShaderMaterial
	if worn != null and worn.has_meta(&"recolored"):
		var c: Variant = worn.get_shader_parameter(&"albedo")
		if c is Color:
			return Color(c, 1.0)
	return Color(coat_of(src.albedo_texture, src.albedo_color), 1.0)


## Her coat colour: the commonest colour of her `body` texture (the barrel covers most of it),
## or the material's flat colour. Cached per texture.
static func coat_color(root: Node) -> Color:
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m == null or m.resource_name.get_slice(".", 0) != "body":
				continue
			var tex := m.albedo_texture
			if tex == null:
				return m.albedo_color
			return coat_of(tex, m.albedo_color)
	return Color(0.5, 0.45, 0.5)


## THE COAT A BODY TEXTURE IS MOSTLY PAINTED, LOOKED UP RATHER THAN MEASURED (playtest
## 2026-12-20 P1: every phase change froze the game 0.6-2.4 s). _dominant() reads the texture
## back from the GPU, decompresses it and walks it in script: 150-240 ms a pony, paid by every
## pony built, so each herd turnover stalled for as many ponies as walked on. The answers are
## baked once into COAT_TABLE (scenes/test/bake_coat_colors.gd, on the GPU) by the texture's
## path; a texture missing from it is measured once and remembered for the session.
const COAT_TABLE := "res://data/coat_colors.json"
static var _coat_by_path: Dictionary = {}
static var _coat_table_read := false


static func coat_of(tex: Texture2D, fallback: Color) -> Color:
	if tex == null:
		return fallback
	if not _coat_table_read:
		_coat_table_read = true
		if FileAccess.file_exists(COAT_TABLE):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(COAT_TABLE))
			if parsed is Dictionary:
				for k: String in parsed:
					var c: Array = parsed[k]
					_coat_by_path[k] = Color(float(c[0]), float(c[1]), float(c[2]), 1.0)
	var key: String = tex.resource_path if not tex.resource_path.is_empty() \
		else "rid:%d" % tex.get_rid().get_id()
	if not _coat_by_path.has(key):
		_coat_by_path[key] = _dominant(tex, fallback)
	return _coat_by_path[key]


static func coat_table() -> Dictionary:
	return _coat_by_path


static func _dominant(tex: Texture2D, fallback: Color) -> Color:
	var img := tex.get_image()
	if img == null or img.is_empty():
		return fallback
	if img.is_compressed():
		img.decompress()
	img = img.duplicate() as Image
	img.convert(Image.FORMAT_RGBA8)
	img.resize(32, 32, Image.INTERPOLATE_NEAREST)
	var counts := {}
	var sums := {}
	for y in 32:
		for x in 32:
			var px := img.get_pixel(x, y)
			if px.a < 0.5:
				continue
			var q := Vector3i(int(px.r * 12.0), int(px.g * 12.0), int(px.b * 12.0))
			counts[q] = int(counts.get(q, 0)) + 1
			sums[q] = (sums.get(q, Color(0, 0, 0, 0)) as Color) + px
	var best: Variant = null
	for q: Vector3i in counts:
		if best == null or int(counts[q]) > int(counts[best]):
			best = q
	if best == null:
		return fallback
	var s: Color = sums[best]
	var n := float(counts[best])
	return Color(s.r / n, s.g / n, s.b / n, 1.0)


## A canon PonySFM pony's eyeball: the eye shader with her own iris colours and the iris shrunk
## to the size Source drew it (shaders/pony_eye.gdshader, iris_scale).
const EYE_SHADER := preload("res://shaders/pony_eye.gdshader")
const SFM_IRIS_SCALE := 1.2


## DERPY'S EYES, each its own way (owner 2026-11-05: "make sure derpy has her silly crossed
## eyes"): the gaze of her eyeball_l and eyeball_r, in iris texture UV (shaders/pony_eye.gdshader).
const CROSS_EYED := {
	&"derpyhooves": {&"eyeball_l": Vector2(-0.02, 0.13), &"eyeball_r": Vector2(0.02, -0.13)},
}


## Roll a named pony's eyes the way CROSS_EYED has them; a no op for everyone else.
static func cross_eyes(body: Node, id: StringName) -> void:
	var sides: Dictionary = CROSS_EYED.get(id, {})
	if sides.is_empty() or body == null:
		return
	for node: Node in body.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var m := mi.get_active_material(i) as ShaderMaterial
			if src == null or m == null or m.shader != EYE_SHADER:
				continue
			var side := StringName(src.resource_name.get_slice(".", 0))
			if sides.has(side):
				m.set_shader_parameter(&"gaze", sides[side])


static func sfm_eye(tex: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = EYE_SHADER
	m.set_shader_parameter(&"eye_texture", tex)
	m.set_shader_parameter(&"recolor", false)
	m.set_shader_parameter(&"iris_scale", SFM_IRIS_SCALE)
	return m


## One StandardMaterial3D as a toon ShaderMaterial (plus its outline pass, and its twin
## without one: see BARE_META).
static func to_toon(src: StandardMaterial3D, preset: Dictionary) -> ShaderMaterial:
	var m := _toon_from(src, preset)
	var px: float = float(preset.get("outline_px", 0.0)) * outline_scale
	if px > 0.0 and src.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
		m.next_pass = make_outline(src.albedo_color, src.albedo_texture, px, float(preset.get("fade_end", 42.0)))
		if preset.has("line_value"):
			(m.next_pass as ShaderMaterial).set_shader_parameter(&"darken", float(preset.line_value))
		if preset.has("keeps_color"):
			(m.next_pass as ShaderMaterial).set_shader_parameter(&"keeps_color", true)
		m.set_meta(BARE_META, _toon_from(src, preset))
	return m


## THE SAME MATERIAL WITHOUT ITS OUTLINE PASS, built beside it. A pony far off wears this
## (pony.gd _outline) so the pass costs no draw call at all; made here, at build time, because
## copying a material on the spot was 370 us a surface, a spike every time the camera turned.
const BARE_META := &"bare_of_outline"


## Wear or shed the outline pass on every surface of `meshes` (pony.gd's detail tiers, npc.gd
## off in the distance). Shedding swaps a surface to its BARE_META twin, so the pass costs no
## draw call; `worn` remembers each swap, so wearing it again restores exactly those, and a
## surface somebody else changed meanwhile keeps theirs. A material with no twin is left be.
static func wear_outline(meshes: Array, on: bool, worn: Dictionary) -> void:
	for node in meshes:
		var mi := Alive.or_null(node) as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for k in mi.mesh.get_surface_count():
			var key := mi.get_instance_id() * 64 + k
			if on:
				var pair: Array = worn.get(key, [])
				if not pair.is_empty():
					if mi.get_surface_override_material(k) == pair[1]:
						mi.set_surface_override_material(k, pair[0])
					worn.erase(key)
				continue
			var mat := mi.get_surface_override_material(k)
			if mat == null or mat.next_pass == null:
				continue
			var bare: Material = mat.get_meta(BARE_META, null)
			if bare == null:
				continue
			mi.set_surface_override_material(k, bare)
			worn[key] = [mat, bare]


## A MATERIAL'S PLACE IN LINE where two lie in one plane (shaders/ahead.gdshaderinc). The ground is last,
## what is set into a wall is first, and the rest go by name, so two never share a place for long.
const PALETTES := {"m_pal": Vector2(16, 8), "m_cloudpal": Vector2(16, 8), "m_galacloth": Vector2(16, 16)}
const FLOOR_NAMES := ["grass", "ground", "dirt", "concrete", "sand", "floor", "carpet"]
const FRONT_NAMES := ["window", "door", "sign", "lit_pane", "glass"]


static func ahead_of(called: String) -> float:
	var f := called.to_lower()
	# (Times 7919: the kits number their materials, and one letter on is one place on.)
	var part := float(f.hash() * 7919 % 997) / 997.0
	for k: String in FRONT_NAMES:
		if f.contains(k):
			return 0.0008 + 0.0002 * part
	for k: String in FLOOR_NAMES:
		if f.contains(k):
			return 0.0001 * part
	return 0.0002 + 0.0005 * part


static func _toon_from(src: StandardMaterial3D, preset: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.resource_name = src.resource_name
	m.set_shader_parameter(&"albedo", src.albedo_color)
	var tex: Texture2D = src.albedo_texture
	m.set_shader_parameter(&"use_texture", tex != null)
	if tex != null:
		m.set_shader_parameter(&"albedo_texture", tex)
	m.set_shader_parameter(&"shadow_fill", float(preset.get("shadow_fill", 0.34)))
	m.set_shader_parameter(&"rim_strength", float(preset.get("rim", 0.0)))
	if preset.has("keeps_color"):
		m.set_shader_parameter(&"keeps_color", true)
	if preset.has("band_softness"):
		m.set_shader_parameter(&"band_softness", float(preset.band_softness))
	if preset.has("cast_shadow"):
		m.set_shader_parameter(&"cast_shadow", float(preset.cast_shadow))
	if not preset.has("keeps_color"):
		var pal: Vector2 = PALETTES.get(src.resource_name, Vector2.ZERO)
		m.set_shader_parameter(&"ahead", ahead_of(src.resource_name))
		m.set_shader_parameter(&"ahead_swatches", pal)
	if src.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and has_no_holes(src):
		pass
	elif src.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
		m.shader = cut_shader()
		m.set_shader_parameter(&"alpha_scissor", src.alpha_scissor_threshold)
	elif src.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		# Hair cards and leaves imported as blended alpha read better cut than sorted.
		m.shader = cut_shader()
		m.set_shader_parameter(&"alpha_scissor", 0.5)
	if src.emission_enabled:
		m.set_shader_parameter(&"emission", src.emission)
		m.set_shader_parameter(&"emission_energy", src.emission_energy_multiplier)
		if src.emission_texture != null:
			m.set_shader_parameter(&"emission_pictured", 1.0)
	return m


static func make_outline(color: Color, tex: Texture2D, px: float, fade_end: float) -> ShaderMaterial:
	var o := ShaderMaterial.new()
	o.shader = OUTLINE
	o.render_priority = LINE_FIRST
	o.set_shader_parameter(&"albedo", color)
	o.set_shader_parameter(&"use_texture", tex != null)
	if tex != null:
		o.set_shader_parameter(&"albedo_texture", tex)
	o.set_shader_parameter(&"width_px", px)
	o.set_shader_parameter(&"fade_start", fade_end * 0.45)
	o.set_shader_parameter(&"fade_end", fade_end)
	return o


## The preset a prop file reads best with: soft thin lines for plants, the prop line for
## everything else.
## Brighten a toon material, its outline pass and its outline-free twin by `lift`.
static func _lift(m: ShaderMaterial, lift: float) -> void:
	for mat: Variant in [m, m.next_pass, m.get_meta(BARE_META, null)]:
		if mat is ShaderMaterial:
			var c: Color = (mat as ShaderMaterial).get_shader_parameter(&"albedo")
			(mat as ShaderMaterial).set_shader_parameter(&"albedo",
				Color(c.r * lift, c.g * lift, c.b * lift, c.a))


static func category_for(file: String) -> StringName:
	var f := file.to_lower()
	for k in ["tree", "bush", "grass", "flower", "leaf", "hedge", "plant"]:
		if f.contains(k):
			return &"foliage"
	return &"prop"


## True when `mi` surface `i` carries a toon material (for tests and gates).
static func is_toon(mi: MeshInstance3D, i: int) -> bool:
	var m: Material = mi.get_active_material(i)
	return m is ShaderMaterial and is_toon_shader((m as ShaderMaterial).shader)


static func is_toon_shader(s: Shader) -> bool:
	return s == TOON or (s != null and s == _cut)


static func clear_cache() -> void:
	_shared.clear()
