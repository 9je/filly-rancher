// WHAT IS IN THE VAT (world/cloud_shift.gd): the colors of whoever you sent, folded into each other, slowly,
// and warm.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec4 colors[8];
varying vec2 p;

void vertex() { p = VERTEX.xz; }

void fragment() {
	float r = length(p);
	float a = atan(p.y, p.x);
	float turn = a / 6.28318 * 2.0 + r * 1.5 - TIME * 0.07 + 0.12 * sin(a * 3.0 + TIME * 0.5 + r * 4.0);
	float k = fract(turn) * 8.0;
	int i = int(k);
	vec3 c = mix(colors[i].rgb, colors[(i + 1) % 8].rgb, smoothstep(0.65, 1.0, fract(k)));
	float shine = smoothstep(0.55, 0.75, sin(r * 17.0 - TIME * 1.1 + a * 2.0)) * 0.22;
	ALBEDO = mix(c, vec3(1.0, 0.97, 0.9), shine) * mix(1.05, 0.72, smoothstep(0.9, 1.27, r));
}
