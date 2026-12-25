// A WALL OF PAINT, DRYING (world/pinkie_day.gd). Wide strokes of one color, wet where it is dark and shines, and drying in
// from the edges. What is left wet at the very end has a shape (the herd's own pictures: rainbow_herd.gdshaderinc).
shader_type spatial;
render_mode cull_back, specular_disabled;
#include "res://shaders/rainbow_herd.gdshaderinc"

uniform vec3 paint : source_color = vec3(0.45, 0.35, 0.75);
uniform vec2 size = vec2(5.1, 2.8);
// 1 just painted, 0 dry all over.
uniform float wet : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D herd : filter_linear_mipmap_anisotropic, repeat_disable;
// Whoever is in it: x and foot (metres from the left and the bottom), how tall, how much of her is there.
uniform vec4 who[6];
// Which picture, which row, and which way she goes (-1, 1).
uniform vec4 what[6];
uniform int many = 0;
// How much of the color is its own, whatever the weather.
uniform float own = 0.0;
// The boards show through at the edges of the strokes.
uniform vec3 board : source_color = vec3(0.98, 0.94, 0.84);

float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 m = vec2(UV.x, 1.0 - UV.y) * size;
	// Strokes: up and down, as wide as a brush, no two as dark, ragged at the ends.
	float stroke = floor(m.x / 0.36 + 0.25 * noise(m * vec2(2.0, 0.6)));
	float hair = noise(vec2(m.x * 38.0, m.y * 1.1 + stroke * 7.0));
	float edge = min(min(m.x, size.x - m.x) - 0.10 - 0.05 * noise(m * 3.0), min(m.y - 0.10 - 0.22 * h1(vec2(stroke, 1.0)) * hair, size.y - m.y - 0.08 - 0.16 * h1(vec2(stroke, 2.0)) * hair));
	float on = smoothstep(0.0, 0.025, edge);
	// It dries from the edge in, in patches.
	float far = length((m - size * vec2(0.5, 0.46)) / size) * 1.35;
	float dry_at = clamp(1.05 - far + 0.28 * (noise(m * 1.7 + 4.0) - 0.5), 0.02, 1.0);
	float w = smoothstep(-0.02, 0.02, dry_at - (1.0 - wet) * 1.06);
	vec2 dx = dFdx(m);
	vec2 dy = dFdy(m);
	for (int i = 0; i < many; i++) {
		float tall = who[i].z;
		vec2 at = vec2((m.x - who[i].x) * what[i].z / (tall * HERD_ASPECT) + 0.5, 1.0 - (m.y - who[i].y) / tall);
		vec4 p = herd_pony(herd, at, what[i].x, what[i].y, vec3(0.0), vec3(0.35), dx / tall, dy / tall);
		// (Her outline's light is left out; her eyes are not.)
		float body = smoothstep(0.35, 0.65, p.a) * (1.0 - smoothstep(0.75, 0.95, min(p.r, p.b)) * 0.75);
		w = max(w, body * who[i].w);
	}
	vec3 dry = paint * (0.90 + 0.12 * hair + 0.06 * h1(vec2(stroke, 3.0)));
	vec3 soak = paint * (0.60 + 0.10 * hair);
	// The light on it, sliding: only wet paint has that.
	float shine = smoothstep(0.80, 0.98, noise(vec2(m.x * 9.0 + m.y * 1.4, m.y * 1.2 - 0.12 * TIME)));
	vec3 c = mix(dry, soak + vec3(0.30) * shine, w);
	ALBEDO = mix(board, c, on) * (1.0 - own);
	EMISSION = mix(board * 0.5, c, on) * own;
	ROUGHNESS = 1.0;
}
