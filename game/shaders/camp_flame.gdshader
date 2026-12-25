// THE CRUSADERS' FIRE (world/crusader_camp.gd): three tongues with hard edges, as the show draws them, and sparks going up out of
// them. One sheet that turns to the lens about its foot. All of it here; nothing runs for it.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled, depth_draw_opaque;
uniform float high : hint_range(0.0, 1.0) = 1.0;
// It has caught something (a marshmallow).
uniform float flare = 0.0;
uniform float seed = 0.0;

void vertex() {
	vec3 to = normalize((INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz) * vec3(1.0, 0.0, 1.0));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to));
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 at = MODEL_MATRIX[3].xyz + (side * VERTEX.x + vec3(0.0, 1.0, 0.0) * VERTEX.y + to * 0.12) * s;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

float hash(float n) { return fract(sin(n * 91.7 + seed) * 43758.5); }

float tongue(vec2 p, float x, float h, float w, float ph) {
	float y = p.y / h;
	if (y < 0.0 || y > 1.0) {
		return 0.0;
	}
	float sway = (0.1 * sin(TIME * 6.0 + ph + y * 3.4) + 0.05 * sin(TIME * 13.0 + ph * 2.0 + y * 7.0)) * y;
	float body = w * sqrt(min(1.0, y / 0.2 + 0.25)) * pow(1.0 - y, 0.85);
	return 1.0 - abs(p.x - x - sway) / max(body, 0.001);
}

void fragment() {
	// The sheet is 1.6 wide and 3.2 high; the fire is in the lowest part of it.
	vec2 p = vec2((UV.x - 0.5) * 1.6, (1.0 - UV.y) * 3.2);
	float up = high * (1.0 + 0.5 * flare);
	float beat = 1.0 + 0.09 * sin(TIME * 7.3 + seed) + 0.05 * sin(TIME * 17.0);
	float f = max(tongue(p, 0.0, 1.25 * up * beat, 0.34, seed), max(tongue(p, -0.2, 0.78 * up * (2.0 - beat), 0.22, 2.1 + seed), tongue(p, 0.21, 0.88 * up * beat, 0.21, 4.4 + seed)));
	vec3 c = vec3(1.0, 0.36, 0.08);
	c = mix(c, vec3(1.0, 0.66, 0.14), smoothstep(0.24, 0.3, f));
	c = mix(c, vec3(1.0, 0.93, 0.6), smoothstep(0.55, 0.62, f - 0.25 * p.y));
	float a = step(0.02, f);
	float spark = 0.0;
	for (int i = 0; i < 9; i++) {
		float n = float(i);
		float k = fract(TIME * (0.24 + 0.16 * hash(n)) + hash(n + 9.0));
		vec2 q = vec2((hash(n + 3.0) - 0.5) * 0.5 + 0.22 * sin(TIME * 1.7 + n * 2.0) * k, 0.5 + k * 2.6);
		spark = max(spark, step(length(p - q), 0.022 * (1.0 - k) + 0.004) * step(0.3, high));
	}
	c = mix(c, vec3(1.0, 0.75, 0.3), spark * (1.0 - a));
	if (max(a, spark) < 0.5 || high < 0.02) {
		discard;
	}
	ALBEDO = c * 1.35;
}
