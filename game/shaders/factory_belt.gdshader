// The belt under the presses: rubber slats that move one beat at a time. The game counts the metres.
shader_type spatial;
render_mode specular_disabled;
// Scrubbed for the second shift (world/improve_press.gd).
uniform float clean = 0.0;
uniform float moved = 0.0;
varying vec3 at;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { at = VERTEX; }
void fragment() {
	float z = (at.z - moved) / 0.5;
	float slat = floor(z);
	float f = fract(z);
	vec3 c = mix(vec3(0.045, 0.045, 0.07), vec3(0.075, 0.075, 0.11), step(0.5, fract(slat * 0.5)));
	c *= mix(0.35, 1.0, smoothstep(0.03, 0.09, f) * smoothstep(0.97, 0.91, f));
	// Stains, flat and round-edged, most under the first presses.
	vec2 g = vec2(at.x * 1.1, (at.z - moved) * 0.8);
	float stain = 0.0;
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 id = floor(g) + vec2(float(i), float(j));
			vec2 p = id + 0.2 + 0.6 * vec2(hash(id), hash(id + 4.0));
			float r = 0.16 + 0.36 * hash(id + 8.0);
			stain = max(stain, step(0.45, hash(id + 1.0)) * smoothstep(r, r - 0.03, length((g - p) * vec2(1.0, 0.8 + 0.5 * hash(id + 2.0)))));
		}
	}
	stain *= (1.0 - clean) * step(6.0, at.z) * step(abs(at.x), 1.45);
	ALBEDO = mix(c, vec3(0.20, 0.006, 0.02), stain);
	ROUGHNESS = 1.0;
}
