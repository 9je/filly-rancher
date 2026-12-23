shader_type spatial;
// GOLD PAINT (world/gold_ranch.gd): laid over whatever is there, up to a height. It knows nothing of the
// valley going gray (gray.gdshaderinc): that is the point of it.
render_mode cull_disabled, depth_draw_opaque;

uniform float up_to = 1000.0;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float edge = up_to + sin(at.x * 5.0 + at.z * 7.0) * 0.12;
	if (at.y > edge) {
		discard;
	}
	// Painted light, in three fat bands, as the show draws gold.
	vec3 n = normalize(NORMAL);
	float m = n.y * 0.55 + n.x * 0.25 + 0.5;
	vec3 c = mix(vec3(0.62, 0.30, 0.03), vec3(0.98, 0.62, 0.07), smoothstep(0.30, 0.36, m));
	c = mix(c, vec3(1.0, 0.86, 0.36), smoothstep(0.76, 0.82, m));
	// A glint walks over it now and then.
	float walk = fract((at.x + at.z) * 0.045 + at.y * 0.06 - TIME * 0.11);
	c += vec3(1.0, 0.9, 0.6) * smoothstep(0.965, 0.985, walk) * smoothstep(1.0, 0.985, walk) * 0.8;
	// Wet, just where the brush is.
	c += vec3(0.5, 0.42, 0.2) * smoothstep(0.35, 0.0, edge - at.y);
	ALBEDO = c;
	EMISSION = c * 0.16;
	ROUGHNESS = 0.45;
	SPECULAR = 0.4;
}
