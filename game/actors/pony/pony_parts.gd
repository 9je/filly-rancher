extends RefCounted
## FEWER PIECES TO A PONY (lag 1A, 2026-12-25). A model comes as nine to twelve meshes, and each was drawn by itself for the
## picture, for its ink line and again for every square of the sun's shadow map: thirty to forty draws a mare.
##   HER COAT is one mesh: body, ears and hooves are the same paint on the same bones, so they are one surface of the body's
##   own MeshInstance3D and the other two nodes are gone, as if she had been exported so. Whoever paints, tints, grays or
##   gilds "every mesh of hers", or looks for the body by name, finds what there is.
##   HER SHADOW is one mesh, "Shade": coat, head, mane and tail at a coarser step, never in the picture. Those cast none of
##   their own then. What comes and goes (wings, horn, hats) still casts its own.
## Both are made ahead (scenes/test/bake_pony_parts.gd) into data/pony_parts and worn when her body is put together
## (PonyVisuals), before anything is painted. A model that has changed since, or wears somepony else's mane, stays as she was.
const PieceScript := preload("res://actors/pony/pony_piece.gd")
const DIR := "res://data/pony_parts/"
const SHADE := &"Shade"
## On a mesh whose shadow "Shade" casts: nobody turns its own on again.
const SHADED := &"in_her_shade"
## On a mesh made here: its detail steps are in it already (pony_lod.gd leaves it).
const DONE := &"steps_in_it"
const COAT_PARTS: Array[String] = ["_bodies_", "_ears_", "_hooves_"]
## Never in her one shadow: too small to see, inside the others, or not always on her.
const NOT_IN_SHADE: Array[String] = ["eye", "iris", "teeth", "tongue", "wing", "horn", "lash", "brow", "hat", "cape", "glasses"]
static var on := not OS.get_cmdline_user_args().has("--old-ponies")
static var _coat: Resource
static var _coat_skin: Skin
## Model path -> her coat's mesh, her shade's mesh; held for the session as pony_lod.gd's are.
static var _made := {}
static var _black: ShaderMaterial


static func shade_path(model: String) -> String:
	return DIR + "shade_%s.res" % model.get_file().get_basename().to_lower()


static func sign_of(mesh: Mesh) -> String:
	var parts: Array[String] = []
	for s in mesh.get_surface_count():
		parts.append("%d/%d" % [(mesh as ArrayMesh).surface_get_array_len(s), (mesh as ArrayMesh).surface_get_array_index_len(s)])
	return ",".join(parts)


## The three meshes of her coat in COAT_PARTS' order, or none.
static func coat_of(body: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var all := body.find_children("*", "MeshInstance3D", true, false)
	for want: String in COAT_PARTS:
		for mi: MeshInstance3D in all:
			if want in String(mi.name).to_lower() and mi.mesh is ArrayMesh and mi.mesh.get_surface_count() == 1 \
					and mi.mesh.get_blend_shape_count() == 0:
				out.append(mi)
				break
	return out if out.size() == COAT_PARTS.size() else ([] as Array[MeshInstance3D])


## The meshes her one shadow is made of.
static func shade_of(body: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var called := String(mi.name).to_lower()
		if mi.skin != null and mi.mesh is ArrayMesh and mi.transform.is_equal_approx(Transform3D.IDENTITY) \
				and not NOT_IN_SHADE.any(func(k: String) -> bool: return k in called):
			out.append(mi)
	return out


## `whole`: nothing of another model is on her.
static func wear(body: Node3D, model: String, whole: bool) -> void:
	if not on or body == null:
		return
	if whole:
		_wear_shade(body, model)
	_wear_coat(body, model)


static func _wear_coat(body: Node3D, model: String) -> void:
	var parts := coat_of(body)
	if parts.is_empty():
		return
	if _coat == null:
		if not ResourceLoader.exists(DIR + "coat.res"):
			return
		_coat = load(DIR + "coat.res")
		_coat_skin = Skin.new()
		for i in _coat.bones.size():
			_coat_skin.add_named_bind(_coat.bones[i], _coat.poses[i])
	if _coat.not_on.has(model.get_file()):
		return
	var skin: Material = parts[0].mesh.surface_get_material(0)
	for i in parts.size():
		if sign_of(parts[i].mesh) != _coat.made_of[COAT_PARTS[i]] or parts[i].mesh.surface_get_material(0) != skin \
				or parts[i].get_parent() != parts[0].get_parent():
			return
	parts[0].mesh = _mesh("coat|" + model, _coat, skin, parts[0].mesh.surface_get_name(0))
	parts[0].skin = _coat_skin
	for i in range(1, parts.size()):
		parts[i].get_parent().remove_child(parts[i])
		parts[i].free()


static func _wear_shade(body: Node3D, model: String) -> void:
	var file := shade_path(model)
	if not ResourceLoader.exists(file):
		return
	var parts := shade_of(body)
	var piece: Resource = _made.get(file)
	if piece == null:
		piece = load(file)
		_made[file] = piece
	if parts.size() != piece.made_of.size():
		return
	for mi in parts:
		if piece.made_of.get(String(mi.name), "") != sign_of(mi.mesh) or mi.skin != parts[0].skin:
			return
	if _black == null:
		var s := Shader.new()
		s.code = "shader_type spatial;\nrender_mode unshaded;\nvoid fragment() {\n\tALBEDO = vec3(0.0);\n}\n"
		_black = ShaderMaterial.new()
		_black.shader = s
	var shade := MeshInstance3D.new()
	shade.name = SHADE
	shade.mesh = _mesh("shade|" + model, piece, _black, "shade")
	shade.skin = parts[0].skin
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	parts[0].get_parent().add_child(shade)
	shade.skeleton = parts[0].skeleton
	for mi in parts:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta(SHADED, true)


static func _mesh(key: String, piece: Resource, mat: Material, called: String) -> ArrayMesh:
	var mesh: ArrayMesh = _made.get(key)
	if mesh == null:
		mesh = ArrayMesh.new()
		var s: Dictionary = piece.surface.duplicate()
		s["material"] = mat
		s["name"] = called
		mesh.set("_surfaces", [s])
		mesh.set_meta(DONE, true)
		_made[key] = mesh
	return mesh


## The one shadow of a pony's body, if she wears one.
static func shade_on(body: Node) -> MeshInstance3D:
	var found := body.find_children(SHADE, "MeshInstance3D", true, false)
	return found[0] as MeshInstance3D if not found.is_empty() else null
