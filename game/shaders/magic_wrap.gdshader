// THE SAME GLOW ROUND WHAT IS HELD (systems/horn_glow.gd): a band that follows its outline, pale where it touches the
// thing and deep in the caster's color along its own edge, waving a little. The far side of a hull drawn bigger than
// the thing: the thing itself hides the middle of it.
shader_type spatial;
render_mode unshaded, blend_mix, cull_front, depth_draw_always, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(0.9, 0.25, 0.6, 1.0);
// Metres in the world.
uniform float wide = 0.06;
uniform float power = 1.0;
uniform float shown = 1.0;
uniform float seed = 0.0;
// 1: a baked outline, two shells in the one mesh (UV.x: 0 the deep outer one, 1 the pale one inside it). 0: a thing's own
// meshes wear it, and the rim is guessed at.
uniform float shells = 0.0;
const float GAIN = 1.6;
varying float inner;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 hub = MODEL_MATRIX[3].xyz;
	vec3 rel = at - hub;
	float wave = abs(sin(dot(rel, vec3(5.1, 6.7, 4.3)) - TIME * 2.1 + seed)) * 0.6 + abs(sin(dot(rel, vec3(-9.0, 7.7, 8.1)) + TIME * 1.6)) * 0.4;
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	inner = UV.x * shells;
	v.xyz += n * wide * power * (0.72 + 0.5 * wave) * mix(1.0, 0.52, inner);
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float rim = 1.0 - smoothstep(0.25, 0.5, facing);
	rim = mix(rim, 1.0 - step(0.5, inner), shells);
	ALBEDO = mix(mix(tint.rgb, vec3(1.0), 0.4), tint.rgb, rim) * GAIN;
	ALPHA = mix(0.62, 0.82, rim) * smoothstep(0.0, 0.3, power) * shown;
}
