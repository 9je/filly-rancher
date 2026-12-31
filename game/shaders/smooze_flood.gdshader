shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// The flood of it (world/gala_smooze.gd): a flat sheet that stands up as far as `reach` from `origin`, with a lip in front.
uniform vec3 top : source_color = vec3(0.72, 0.96, 0.13);
uniform vec3 mid : source_color = vec3(0.55, 0.88, 0.12);
uniform vec3 low : source_color = vec3(0.24, 0.66, 0.16);
uniform vec2 origin;
uniform float reach = 0.0;
uniform float level = 0.3;
varying float wave;
varying float inside;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME;
	inside = reach - distance(w.xz, origin) + 0.5 * sin(w.x * 1.7 + w.z * 1.1);
	float on = smoothstep(0.0, 3.0, inside);
	wave = sin(w.x * 0.9 + t * 2.0 + sin(w.z * 0.7) * 1.3) * 0.5 + sin(w.z * 1.1 - t * 2.6) * 0.5;
	float lip = exp(-pow((inside - 1.8) / 1.3, 2.0));
	VERTEX.y += on * (level + 0.13 * wave) + lip * 0.45;
	wave += lip * 0.9;
}

void fragment() {
	if (inside < 0.0) {
		discard;
	}
	vec3 c = mix(low, mid, smoothstep(-0.62, -0.54, wave));
	c = mix(c, top, smoothstep(0.30, 0.38, wave));
	c = mix(c, vec3(0.93, 1.0, 0.72), smoothstep(0.86, 0.90, wave));
	ALBEDO = c;
}
