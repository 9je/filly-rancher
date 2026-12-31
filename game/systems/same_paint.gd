extends RefCounted
## A MATERIAL OF ITS OWN, LIKE ANOTHER. ShaderMaterial.duplicate() makes a list of all the shader's numbers each time it
## is asked, half a millisecond a material (lag map, 2026-12-31): nine keepsakes and a cord of bows on Spike's lawn were
## 60 ms in one frame. The names are the shader's and are written down once.

## Shader -> [its numbers' names]. (A shader whose text is changed while it is used: forget() it.)
static var _names := {}


static func of(m: ShaderMaterial) -> ShaderMaterial:
	if m == null:
		return null
	var own := ShaderMaterial.new()
	var shader := m.shader
	if shader != null:
		own.shader = shader
		for id: StringName in names(shader):
			var worth: Variant = m.get_shader_parameter(id)
			if worth != null:
				own.set_shader_parameter(id, worth)
	own.resource_name = m.resource_name
	own.render_priority = m.render_priority
	own.next_pass = m.next_pass
	for key in m.get_meta_list():
		own.set_meta(key, m.get_meta(key))
	return own


static func names(shader: Shader) -> Array:
	if not _names.has(shader):
		_names[shader] = shader.get_shader_uniform_list().map(func(u: Dictionary) -> StringName: return StringName(str(u.name)))
	return _names[shader]


static func forget(shader: Shader) -> void:
	_names.erase(shader)
