shader_type spatial;
// The shield round an area not bought yet (world/region_veil.gd): seen only near you.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 you = vec3(0.0);
uniform float reach = 8.0;
uniform vec3 tint : source_color = vec3(0.86, 0.55, 0.95);
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float near = 1.0 - smoothstep(reach * 0.25, reach, distance(at, you));
	float top = 1.0 - smoothstep(0.45, 1.0, UV.y);
	float foot = 1.0 - smoothstep(0.0, 0.12, UV.y);
	vec2 cell = UV * vec2(1.0, 6.0) + vec2(0.0, -TIME * 0.12);
	// Soft bands drifting up it, and a bright line where it meets the grass.
	float band = 0.5 + 0.5 * sin(cell.x * 1.7 + sin(cell.y * 3.0 + TIME) * 1.2);
	ALBEDO = mix(tint, vec3(1.0, 0.95, 1.0), foot * 0.7 + band * 0.25);
	ALPHA = near * (top * (0.30 + 0.18 * band) + foot * 0.7);
}
