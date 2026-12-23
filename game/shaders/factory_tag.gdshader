// A name card out of the sheet (tools/factory_tags.py): the instance says which of the 256.
shader_type spatial;
render_mode specular_disabled, cull_back, shadows_disabled;
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;
varying flat vec2 cell;
void vertex() { cell = INSTANCE_CUSTOM.xy; }
void fragment() {
	ALBEDO = texture(sheet, (cell + clamp(UV, 0.01, 0.99)) / 16.0).rgb;
	EMISSION = ALBEDO * 0.12;
	ROUGHNESS = 1.0;
}
