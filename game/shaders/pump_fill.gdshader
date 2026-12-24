shader_type spatial;
// WHAT IS IN THE PUMP'S TANK (world/pump.gd): the coats of those you sent, one over another, up to a mark that
// anypony can read from the other end of the valley. It gives a little light of its own, so by night too.
render_mode cull_disabled, specular_disabled;

const int MANY = 8;
uniform vec3 coats[MANY] : source_color;
uniform int count = 1;
uniform float level : hint_range(0.0, 1.0) = 0.0;
// It sloshes when it has swallowed.
uniform float slosh = 0.0;
// 1: every color there is, after the last night.
uniform float all_of_them = 0.0;
uniform float foot = 3.85;
uniform float high = 4.15;

varying vec3 own;

void vertex() {
	own = VERTEX;
}

void fragment() {
	float u = (own.y - foot) / high;
	float a = atan(own.x, own.z);
	float wave = sin(a * 2.0 + TIME * 2.1) * (0.006 + 0.035 * slosh) + sin(a * 3.0 - TIME * 3.4) * 0.018 * slosh;
	if (u > level + wave) {
		discard;
	}
	// The bands lie on each other, and creep.
	float n = float(max(count, 1));
	float q = u / max(level, 0.02) * n + 0.22 * sin(a * 2.0 + u * 9.0 + TIME * 0.7) + 0.10 * sin(a * 5.0 - TIME * 1.1);
	q = mix(q, (u + a / 6.2832) * float(MANY) + TIME * 0.35, all_of_them);
	int i = all_of_them > 0.5 ? int(mod(floor(q), float(MANY))) : clamp(int(floor(q)), 0, max(count, 1) - 1);
	int j = all_of_them > 0.5 ? int(mod(floor(q) + 1.0, float(MANY))) : min(i + 1, max(count, 1) - 1);
	vec3 c = mix(coats[i], coats[j], smoothstep(0.82, 1.0, fract(q)));
	// A bright line where it ends, and one in its middle for the light.
	c = mix(c, vec3(1.0), 0.45 * smoothstep(0.03, 0.0, level + wave - u));
	ALBEDO = c;
	EMISSION = c * 0.34;
	ROUGHNESS = 1.0;
}
