extends RefCounted
## THINNING SOMETHING OUT, AND BACK (2027-01-01). Never by GeometryInstance3D.transparency: what has it is drawn by pipelines of its
## own, which Godot only makes the moment it is first drawn, and the game stood still for about a second when Applejack's eyes were.
## Our own shaders thin out in dots (shaders/dither.gdshaderinc) at no such price. What cannot do that is gone below half.
##   ThinOut.to(meshes, k)     k 1: all of it there, 0: nothing
const LAYERS := &"thin_layers"


static func to(meshes: Array, k: float) -> void:
	for m: Variant in meshes:
		if not is_instance_valid(m) or not m is GeometryInstance3D:
			continue
		var g := m as GeometryInstance3D
		if can(g):
			g.set_instance_shader_parameter(&"dither_fade", k)
			continue
		# (Not `visible`: that is often somebody else's, a blink or a prop put away.)
		if k >= 0.5 and g.has_meta(LAYERS):
			g.layers = int(g.get_meta(LAYERS))
			g.remove_meta(LAYERS)
		elif k < 0.5 and not g.has_meta(LAYERS):
			g.set_meta(LAYERS, g.layers)
			g.layers = 0


## Is every material on it one of ours that knows the dots?
static func can(g: GeometryInstance3D) -> bool:
	if g.material_override != null:
		return _knows(g.material_override)
	var mi := g as MeshInstance3D
	if mi == null or mi.mesh == null:
		return false
	for i in mi.mesh.get_surface_count():
		if not _knows(mi.get_active_material(i)):
			return false
	return true


static func _knows(m: Material) -> bool:
	var s := (m as ShaderMaterial).shader if m is ShaderMaterial else null
	return s != null and "dither" in s.code
