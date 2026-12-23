// WHAT RUNS OUT OF THE SMILE (world/tide_beach.gd): color, in ropes, down the sand and into the sea.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform float flow = 1.0;
varying vec2 uv;
void vertex() {
	uv = UV;
}
void fragment() {
	float x = uv.x + sin(uv.y * 0.55 - TIME * 1.3 * flow) * 0.05 + sin(uv.y * 1.7 - TIME * 2.6 * flow) * 0.02;
	float k = clamp(x, 0.0, 0.999) * 6.0;
	vec3 cs[6] = {vec3(0.86, 0.10, 0.16), vec3(0.98, 0.42, 0.10), vec3(0.98, 0.80, 0.16), vec3(0.22, 0.66, 0.26), vec3(0.10, 0.42, 0.86), vec3(0.42, 0.16, 0.66)};
	int i = int(k);
	vec3 c = cs[i];
	// Thick: a lit edge down one side of every rope, and slow lumps in it.
	c = mix(c, c * 1.35 + 0.08, smoothstep(0.16, 0.10, fract(k)));
	c *= 1.0 - 0.18 * smoothstep(0.86, 0.96, fract(k));
	c = mix(c, c * 1.2 + 0.05, smoothstep(0.75, 0.95, sin(uv.y * 2.3 - TIME * 3.4 * flow + float(i) * 1.9)) * 0.5);
	float edge = 0.04 + 0.05 * sin(uv.y * 0.9 + TIME * 0.4) + 0.03 * sin(uv.y * 2.1);
	if (uv.x < edge || uv.x > 1.0 - edge) {
		discard;
	}
	ALBEDO = pow(c, vec3(2.0)) * 1.1;
}
