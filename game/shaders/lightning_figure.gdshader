// Somepony black against the lightning (world/home_slumber.gd): a cell of the tales' own shadows, turned to you, upright.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D sheet : filter_linear_mipmap;
uniform vec2 cell;

void vertex() {
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(cross(side, vec3(0.0, 1.0, 0.0)), 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	if (texture(sheet, (cell + UV) / vec2(8.0, 7.0)).r < 0.5) {
		discard;
	}
	ALBEDO = vec3(0.012, 0.012, 0.03);
}
