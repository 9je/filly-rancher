shader_type spatial;
// WHAT FLIES ROUND THE WATER (world/hurricane_spout.gd): foam at its foot, wisps up its side. One MultiMesh; a round flat blot
// each, turned to the lens. INSTANCE_CUSTOM: where round it (0 to 1), how high (0 to 1), how far out in metres, size.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float t = 0.0;
uniform float tall = 34.0;
/** 0 to 1 how much of it there is; 0 to 1 a gust is coming. */
uniform float much = 1.0;
uniform float gust = 0.0;
varying float shade;

void vertex() {
	float h = INSTANCE_CUSTOM.y;
	float own = fract(INSTANCE_CUSTOM.x * 71.7);
	float a = INSTANCE_CUSTOM.x * TAU - t * mix(1.9, 1.1, h) * (0.8 + 0.4 * own);
	float up = fract(own + t * 0.25);
	float low = step(h, 0.08);
	vec3 at = vec3(cos(a), 0.0, sin(a)) * (INSTANCE_CUSTOM.z + low * up * 3.0);
	at.xz += vec2(sin(t * 0.7 - h * 2.2), cos(t * 0.55 - h * 1.8)) * h * h * 2.4;
	at.y = h * tall + low * 4.0 * up * (1.0 - up) * 2.6;
	float size = INSTANCE_CUSTOM.w * much * (1.0 + gust * 0.8) * mix(1.0, 1.0 - up, low);
	shade = own;
	vec3 mid = (MODEL_MATRIX * vec4(at, 1.0)).xyz;
	// (Small before the lens: a blot there is a gray egg.)
	size *= smoothstep(1.5, 13.0, distance(mid, CAMERA_POSITION_WORLD));
	vec3 r = INV_VIEW_MATRIX[0].xyz;
	vec3 u = INV_VIEW_MATRIX[1].xyz;
	// Drawn out along the way it flies, the more in a gust.
	vec3 fly = vec3(sin(a), 0.0, -cos(a));
	vec3 off = (r * VERTEX.x + u * VERTEX.y) * size;
	off += fly * dot(off, fly) * (0.8 + 2.5 * gust);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(mid + off, 1.0);
}

void fragment() {
	if (length(UV - 0.5) > 0.5) {
		discard;
	}
	ALBEDO = mix(vec3(0.74, 0.83, 0.90), vec3(0.97, 0.99, 1.0), step(0.4, shade)) * 1.3;
}
