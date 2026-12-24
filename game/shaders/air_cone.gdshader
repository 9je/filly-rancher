// THE CONE OF AIR ROUND RAINBOW DASH (world/rainboom_play.gd): a shell open at the back, its point ahead of her. UV.x goes
// round it, UV.y from the point (0) to the rim (1). It sharpens with `press`, and before it breaks there is color in the cracks.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float shown : hint_range(0.0, 1.0) = 0.0;
uniform float press : hint_range(0.0, 1.0) = 0.0;
uniform float cracks : hint_range(0.0, 1.0) = 0.0;
// Seconds since a good push: the whole of it lights.
uniform float lit : hint_range(0.0, 1.0) = 0.0;

const vec3 BOW[6] = vec3[](vec3(0.95, 0.25, 0.25), vec3(1.0, 0.56, 0.18), vec3(1.0, 0.90, 0.28),
	vec3(0.34, 0.82, 0.36), vec3(0.25, 0.62, 0.98), vec3(0.58, 0.36, 0.88));

float h(float p) {
	return fract(sin(p * 127.1) * 43758.5453);
}

void vertex() {
	// Pressed, it is narrower and longer, and it shakes.
	float r = mix(1.18, 0.86, press);
	float shake = 1.0 + 0.030 * press * sin(TIME * 47.0 + UV.x * TAU * 3.0);
	VERTEX.xy *= r * shake;
	VERTEX.z = VERTEX.z * mix(0.85, 1.12, press);
}

void fragment() {
	float rim = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	// Lines of air going back along it, each at its own pace.
	float lane = floor(UV.x * 44.0);
	float l = h(lane);
	float across = abs(fract(UV.x * 44.0) - 0.5) * 2.0;
	float run = fract(UV.y * (0.7 + l * 0.8) - TIME * (2.4 + 3.0 * l + 2.5 * press) + l * 9.0);
	float line = (1.0 - smoothstep(0.15, 0.75, across)) * smoothstep(0.55, 1.0, run) * step(0.45 - 0.35 * press, l);
	float nose = 1.0 - smoothstep(0.0, 0.42, UV.y);
	float a = pow(rim, 2.2) * 0.42 + line * 0.55 + nose * (0.22 + 0.5 * press);
	vec3 c = mix(vec3(0.72, 0.90, 1.0), vec3(1.0), clamp(line + nose * press + lit, 0.0, 1.0));
	// The cracks: jagged, from the point back, one color to a sixth of the way round.
	float jag = UV.x * 6.0 + 0.10 * sin(UV.y * 31.0) + 0.05 * sin(UV.y * 77.0 + 2.0);
	float split = abs(fract(jag) - 0.5) * 2.0;
	float wide = 0.62 * cracks * smoothstep(1.25 * cracks + 0.02, 0.0, UV.y);
	float in_it = 1.0 - smoothstep(wide * 0.8, wide + 0.001, split);
	c = mix(c, BOW[int(mod(floor(jag), 6.0))] * (1.05 + 0.3 * lit), in_it * step(0.01, cracks));
	a = max(a, in_it * 0.9 * step(0.01, cracks));
	ALBEDO = c;
	// The rim is open air again.
	ALPHA = clamp(a + 0.18 * lit, 0.0, 0.95) * shown * (1.0 - smoothstep(0.62, 1.0, UV.y));
}
