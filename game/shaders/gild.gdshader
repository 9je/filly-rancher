shader_type spatial;
// GOLD PAINT (world/gold_ranch.gd): laid over whatever is there, up to a height. It knows nothing of the
// valley going gray (gray.gdshaderinc): that is the point of it.
// BLENDED, not solid: toon.gdshader is drawn with the see-through things (alpha_to_coverage), so a solid
// coat was laid down first and the house drawn over it. A little nearer the lens than what it lies on.
render_mode blend_mix, cull_back, depth_draw_never, shadows_disabled;

uniform float up_to = 1000.0;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.z += 0.0004 * POSITION.w * clamp(8.0 / max(POSITION.w, 0.1), 0.02, 1.0);
}

void fragment() {
	float edge = up_to + sin(at.x * 5.0 + at.z * 7.0) * 0.12;
	if (at.y > edge) {
		discard;
	}
	// Painted light, in three fat bands, as the show draws gold.
	vec3 n = normalize(NORMAL);
	n = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float m = n.y * 0.42 + n.x * 0.22 + n.z * 0.12 + 0.5;
	vec3 c = mix(vec3(0.62, 0.30, 0.03), vec3(0.98, 0.62, 0.07), smoothstep(0.30, 0.36, m));
	c = mix(c, vec3(1.0, 0.86, 0.36), smoothstep(0.76, 0.82, m));
	// A glint walks over it now and then.
	float walk = fract((at.x + at.z) * 0.045 + at.y * 0.06 - TIME * 0.11);
	c += vec3(1.0, 0.9, 0.6) * smoothstep(0.965, 0.985, walk) * smoothstep(1.0, 0.985, walk) * 0.8;
	// Wet, just where the brush is.
	c += vec3(0.5, 0.42, 0.2) * smoothstep(0.35, 0.0, edge - at.y);
	ALBEDO = c;
	// Windows, timbers and shadows show through a little.
	ALPHA = 0.84;
	EMISSION = c * 0.16;
	ROUGHNESS = 0.45;
	SPECULAR = 0.4;
}
