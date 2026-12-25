// THE PAPER SCREEN (world/improve_press.gd): a lantern behind it, and on it the shadows of whoever is on the
// belt, going left, and of the press. When the press has bitten, the paper takes the color.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;
uniform sampler2D shadows : filter_linear_mipmap, repeat_disable;
uniform vec2 size = vec2(8.4, 2.2);
// Where each is (metres from the left), which of the six, how high off the ground, how tall (1, or less).
uniform vec4 who[8];
// The face of the press: metres up from the foot of the paper; and where it is, and half as wide.
uniform float face = 3.0;
uniform vec2 bite = vec2(1.8, 1.45);
uniform vec3 color : source_color = vec3(1.0);
uniform float flush = 0.0;
uniform vec4 light : source_color = vec4(1.0, 0.86, 0.55, 1.0);
uniform float dim = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 m = vec2(UV.x * size.x, (1.0 - UV.y) * size.y);
	float ink = 0.0;
	for (int i = 0; i < 8; i++) {
		vec4 w = who[i];
		if (w.y < 0.0) { continue; }
		// 1.95 m to the picture's height; the hooves are at its foot.
		float h = 1.85 * max(w.w, 0.02);
		float wide = 2.31 / sqrt(max(w.w, 0.06));
		vec2 q = vec2((m.x - w.x) / wide + 0.42, 1.0 - (m.y - 0.02 - w.z) / h);
		if (q.x > 0.015 && q.x < 0.985 && q.y > 0.01 && q.y < 0.985) {
			ink = max(ink, smoothstep(0.3, 0.72, 1.0 - textureLod(shadows, vec2((q.x + w.y) / 6.0, q.y), 1.6).r));
		}
	}
	// The press: a flat face, its bolts, the post it hangs from.
	float dx = abs(m.x - bite.x);
	float over = smoothstep(face - 0.03, face + 0.03, m.y);
	float shape = max(over * (1.0 - smoothstep(bite.y - 0.03, bite.y + 0.03, dx)) * (1.0 - smoothstep(face + 1.0, face + 1.06, m.y)),
		smoothstep(face + 1.0, face + 1.03, m.y) * (1.0 - smoothstep(0.62, 0.68, dx)));
	ink = max(ink, shape * 0.92);
	vec2 c = (m - vec2(size.x * 0.52, size.y * 0.42)) / vec2(size.x * 0.62, size.y * 0.95);
	float fall = 1.0 - 0.42 * smoothstep(0.1, 1.2, length(c));
	float frost = 0.965 + 0.035 * hash(floor(m * 60.0));
	// Folds of the paper between the posts, and a printed sun where they are to stand.
	float fold = 0.03 * sin(m.x * 5.98);
	vec3 paper = light.rgb * (fall + fold) * frost;
	vec2 s = m - vec2(bite.x, 0.95);
	float r = length(s);
	float ray = 0.60 + 0.10 * cos(atan(s.y, s.x) * 12.0);
	float sun = smoothstep(0.075, 0.03, abs(r - ray)) + smoothstep(0.06, 0.02, abs(r - 0.46));
	paper = mix(paper, paper * vec3(1.0, 0.62, 0.30), clamp(sun, 0.0, 1.0) * 0.9);
	float spread = smoothstep(1.0, 0.0, distance(m, vec2(bite.x, 0.3)) / (0.6 + 7.5 * (1.0 - flush) + 2.0));
	vec3 lit = mix(paper, color * (0.75 + 0.5 * fall), clamp(flush * 1.5, 0.0, 1.0) * spread);
	lit *= 1.0 - 0.55 * dim * smoothstep(0.2, 1.1, length((m - vec2(bite.x + 0.6, 0.8)) / vec2(3.2, 1.8)));
	ALBEDO = mix(lit, light.rgb * vec3(0.20, 0.10, 0.13), ink * 0.95) * 1.25;
}
