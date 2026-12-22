// THE HERD IN THE RAINBOW. assets/textures/herd.png, baked by scenes/test/bake_herd.gd: a row a
// pony, eight frames of a gallop, then standing, then her head coming round to look out at you.
// Red coat, green mane, blue the whites of her eyes, black her pupils; the cut-out edge is found
// again here, so she is as sharp a hoof away as she is across the valley.
const float HERD_CELLS = 12.0;
const float HERD_ROWS = 41.0;
const float HERD_ASPECT = 1.142857;

// `at` in her own box (0 to 1, x the way she runs, y down). Her color, and how much of her is here.
vec4 herd_pony(sampler2D tex, vec2 at, float frame, float row, vec3 coat, vec3 mane, vec2 ddx, vec2 ddy) {
	if (at.x <= 0.01 || at.x >= 0.99 || at.y <= 0.01 || at.y >= 0.99) {
		return vec4(0.0);
	}
	vec2 cell = vec2(1.0 / HERD_CELLS, 1.0 / HERD_ROWS);
	vec4 m = textureGrad(tex, (vec2(frame, row) + at) * cell, ddx * cell, ddy * cell);
	float soft = clamp(length(ddx) * 40.0, 0.08, 0.5);
	float body = smoothstep(0.5 - soft, 0.5 + soft, m.a);
	float inked = 1.0 - smoothstep(0.55, 0.95, m.a);
	vec3 c = coat;
	if (row > 27.5 && row < 28.5) {
		// Rainbow Dash: every color of it.
		float k = fract(at.x * 1.7 + at.y * 1.9) * 6.0;
		mane = k < 1.0 ? vec3(0.93, 0.2, 0.22) : k < 2.0 ? vec3(0.98, 0.55, 0.2) : k < 3.0 ? vec3(0.99, 0.91, 0.33) : k < 4.0 ? vec3(0.4, 0.82, 0.33) : k < 5.0 ? vec3(0.2, 0.62, 0.92) : vec3(0.48, 0.32, 0.72);
	}
	c = mix(c, mane, smoothstep(0.4, 0.6, m.g));
	c = mix(c, vec3(1.0), smoothstep(0.4, 0.6, m.b));
	c = mix(c, vec3(0.12, 0.08, 0.2), 1.0 - smoothstep(0.25, 0.55, m.r + m.g + m.b));
	c *= 1.0 - 0.6 * inked;
	// A thin light all round her, so she stands out of a stripe of her own color.
	float rim = smoothstep(0.08, 0.3, m.a) * 0.85;
	return vec4(mix(vec3(1.0), c, body), max(body, rim));
}

float herd_hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}
