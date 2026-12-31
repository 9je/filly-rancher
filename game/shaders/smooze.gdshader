shader_type spatial;
render_mode unshaded, shadows_disabled;
// THE SMOOZE (world/gala_smooze.gd): lime on top, a darker pool low down inside it, a pale edge, and never quite still.
// Its light is its own: in a dark hall it is the brightest thing there, as in the show.
uniform vec3 top : source_color = vec3(0.72, 0.96, 0.13);
uniform vec3 mid : source_color = vec3(0.55, 0.88, 0.12);
uniform vec3 low : source_color = vec3(0.24, 0.66, 0.16);
uniform vec3 pale : source_color = vec3(0.90, 1.0, 0.62);
// How much it shakes, and how much of it there is under it to look down into (a mound of the flood has less).
uniform float shake = 1.0;
uniform float sway = 1.0;
varying float up;

void vertex() {
	up = VERTEX.y;
	float t = TIME;
	float w = sin(VERTEX.y * 7.0 - t * 3.4 + VERTEX.x * 2.0) * 0.022 + sin(VERTEX.x * 6.0 + VERTEX.z * 5.0 + t * 2.3) * 0.028;
	VERTEX += NORMAL * w * shake * smoothstep(0.0, 0.2, up + 0.05);
	VERTEX.x += sin(t * 2.1) * 0.05 * up * up * sway;
	VERTEX.z += cos(t * 1.7) * 0.04 * up * up * sway;
}

void fragment() {
	float line = up + 0.03 * sin(UV.x * 40.0 + TIME);
	vec3 c = mix(low, mid, smoothstep(0.17, 0.21, line));
	c = mix(c, top, smoothstep(0.50, 0.56, line));
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	c = mix(c, pale, smoothstep(0.66, 0.72, rim) * 0.8);
	float gloss = dot(NORMAL, normalize(vec3(-0.42, 0.62, 0.66)));
	c = mix(c, vec3(1.0, 1.0, 0.9), smoothstep(0.975, 0.982, gloss));
	ALBEDO = c;
}
