extends RefCounted
## EVERY KIND OF PLAIN MATERIAL THE GAME DRAWS (lag 1A, 2026-12-25). Godot writes a shader for each combination of a
## StandardMaterial3D's switches and makes it the moment the first one like it is built, on the main thread: 100 to 220
## ms for a halo round a lantern, in the first frame of a scene. shader_warmup.gd makes one of each at load. Which there
## are is not guessed: data/std_looks.json is what the places and scenes were seen to use, written by any probe with
##   -- --hitches --looks-noted=<abs path of data/std_looks.json>       (scenes/test/frame_book.gd)
const FILE := "res://data/std_looks.json"
const SWITCHES: Array[StringName] = [&"transparency", &"blend_mode", &"cull_mode", &"depth_draw_mode", &"no_depth_test", &"shading_mode",
	&"diffuse_mode", &"specular_mode", &"disable_ambient_light", &"disable_fog", &"vertex_color_use_as_albedo", &"vertex_color_is_srgb",
	&"emission_enabled", &"emission_operator", &"normal_enabled", &"rim_enabled", &"clearcoat_enabled", &"ao_enabled", &"backlight_enabled",
	&"detail_enabled", &"uv1_triplanar", &"texture_filter", &"texture_repeat", &"disable_receive_shadows", &"shadow_to_opacity",
	&"billboard_mode", &"billboard_keep_scale", &"grow", &"fixed_size", &"use_point_size", &"proximity_fade_enabled", &"distance_fade_mode"]
static var _plain := StandardMaterial3D.new()


## The switches that are not as a new one has them.
static func of(m: BaseMaterial3D) -> Dictionary:
	var out := {}
	for k in SWITCHES:
		var v: Variant = m.get(k)
		if v != _plain.get(k):
			out[String(k)] = v
	return out


static func all() -> Array[StandardMaterial3D]:
	var out: Array[StandardMaterial3D] = []
	var list: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	for looks: Dictionary in (list if list is Array else []):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1, 1, 1, 0.5 if looks.has("transparency") else 1.0)
		for k: String in looks:
			m.set(k, looks[k] if looks[k] is bool else int(looks[k]))
		out.append(m)
	return out
