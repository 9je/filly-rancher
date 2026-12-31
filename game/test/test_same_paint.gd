extends GutTest
## systems/same_paint.gd: what it makes is what duplicate() makes, and changing the one does not change the other.

const SamePaint := preload("res://systems/same_paint.gd")
const GameProps := preload("res://world/game_props.gd")

var _was := false


func before_all() -> void:
	_was = ToonStyler.shading_enabled
	ToonStyler.shading_enabled = true


func after_all() -> void:
	ToonStyler.shading_enabled = _was


func _mats() -> Array:
	var out := []
	for id: StringName in [&"ribbon_bow", &"chaise", &"sun_tag"]:
		var n := GameProps.make(id)
		add_child_autofree(n)
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var m := mi.get_active_material(i) as ShaderMaterial
				while m != null and not out.has(m):
					out.append(m)
					m = m.next_pass as ShaderMaterial
	return out


func test_the_same_as_the_engines_copy() -> void:
	var mats := _mats()
	assert_gt(mats.size(), 1, "there is something painted to copy")
	for m: ShaderMaterial in mats:
		var a := SamePaint.of(m)
		var b := m.duplicate() as ShaderMaterial
		assert_ne(a, m)
		for p: Dictionary in b.get_property_list():
			if int(p.usage) & PROPERTY_USAGE_STORAGE and str(p.name) not in ["resource_path", "script"]:
				assert_eq(a.get(p.name), b.get(p.name), "%s of %s" % [p.name, m.resource_name])


func test_changing_one_leaves_the_other() -> void:
	for m: ShaderMaterial in _mats():
		if not SamePaint.names(m.shader).has(&"albedo"):
			continue
		var was: Variant = m.get_shader_parameter(&"albedo")
		SamePaint.of(m).set_shader_parameter(&"albedo", Color(0.123, 0.5, 0.7))
		assert_eq(m.get_shader_parameter(&"albedo"), was)
