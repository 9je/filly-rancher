// RARITY'S GOSSAMER WINGS (docs/SHOW_MOMENTS.md 5; world/rainboom_play.gd): thin glass a butterfly would wear, lit from
// behind, and burning away from the rim in when `burn` goes to 1. One quad a side; its hinge is x 0.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D wing : source_color, filter_linear_mipmap, repeat_disable;
uniform float burn : hint_range(0.0, 1.0) = 0.0;
// How far they fold back at the top of a beat (radians), and beats a second.
uniform float beat = 0.55;
uniform float rate = 1.7;
uniform float glow = 1.15;

float h(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	// Round the hinge (the model's y), and the tip is late.
	float a = 0.32 + beat * sin(TIME * TAU * rate - UV.x * 0.9);
	float x = VERTEX.x;
	VERTEX.x = x * cos(a);
	VERTEX.z += abs(x) * sin(a);
}

void fragment() {
	vec4 t = texture(wing, UV);
	float eaten = n(UV * 9.0) * 0.5 + n(UV * 23.0) * 0.25 + (1.0 - length(UV - vec2(0.0, 0.38))) * 0.42;
	float edge = eaten - burn * 1.25;
	// Panes turn their color a little as they beat, the way a soap bubble does.
	float s = sin(TIME * 2.1 + UV.x * 7.0 + UV.y * 5.0);
	vec3 c = t.rgb * glow + vec3(0.06, 0.02, 0.10) * s;
	float ember = (1.0 - smoothstep(0.0, 0.10, edge)) * step(0.001, burn);
	c = mix(c, vec3(1.0, 0.55, 0.12) * 1.7, ember);
	c = mix(c, vec3(0.25, 0.10, 0.08), (1.0 - smoothstep(0.0, 0.025, edge)) * step(0.001, burn));
	ALBEDO = c;
	ALPHA = t.a * mix(1.0, step(0.0, edge), step(0.001, burn));
}
