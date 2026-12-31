// INSIDE A CLOUD (world/cloud_shift.gd _fog): the white between the valley and Cloudsdale. It was one flat gray; now it is billows,
// in three flat tones as the show paints them, and they go past.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform vec4 white : source_color = vec4(0.90, 0.91, 0.98, 1.0);
// How much of it: 0 clear, 1 nothing else.
uniform float much = 1.0;
// Metres it has gone past you so far.
uniform float gone = 0.0;

varying vec3 at;

float dice(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1137, 0.0973));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

float soft(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(dice(i), dice(i + vec3(1, 0, 0)), f.x), mix(dice(i + vec3(0, 1, 0)), dice(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(dice(i + vec3(0, 0, 1)), dice(i + vec3(1, 0, 1)), f.x), mix(dice(i + vec3(0, 1, 1)), dice(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 p = at * vec3(0.16, 0.24, 0.16) + vec3(0.0, gone * 0.24, 0.0);
	float h = soft(p) * 0.68 + soft(p * 2.3 + 7.0) * 0.32;
	float w = fwidth(h) * 1.5 + 0.012;
	vec3 deep = white.rgb * vec3(0.76, 0.84, 0.97);
	vec3 mid = white.rgb * vec3(0.90, 0.94, 1.0);
	vec3 c = mix(deep, mid, smoothstep(0.42 - w, 0.42 + w, h));
	ALBEDO = mix(c, min(white.rgb * 1.08, vec3(1.0)), smoothstep(0.55 - w, 0.55 + w, h));
	ALPHA = much;
}
