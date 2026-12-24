// The caves' rock, wood and floor: the props' own palette in the props' own light, gray till it wakes.
shader_type spatial;
render_mode cull_back, depth_draw_opaque, specular_disabled;
#include "res://shaders/cave.gdshaderinc"
#include "res://shaders/bounce.gdshaderinc"
#include "res://shaders/dither.gdshaderinc"
#include "res://shaders/cave_light.gdshaderinc"
#include "res://shaders/ahead.gdshaderinc"
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;
uniform bool by_vertex = false;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = nearer(PROJECTION_MATRIX, PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)),
			IN_SHADOW_PASS ? 0.0 : place_in_line(UV));
}
// Flat slabs in the floor past the first room, as the timbered one has its patches: a hash each.
vec2 slab(vec2 p) {
	vec2 cell = floor(p);
	float best = 9.0;
	vec2 id = cell;
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 q = cell + vec2(float(i), float(j));
			vec2 h = fract(sin(vec2(dot(q, vec2(127.1, 311.7)), dot(q, vec2(269.5, 183.3)))) * 43758.5453);
			vec2 d = q + h - p;
			float m = abs(d.x) * 0.8 + abs(d.y) + 0.35 * abs(d.x - d.y);
			if (m < best) {
				best = m;
				id = q;
			}
		}
	}
	return fract(sin(vec2(dot(id, vec2(41.3, 97.1)), dot(id, vec2(17.7, 59.9)))) * 24634.6345);
}
void fragment() {
	if (by_vertex) {
		dither_clip_near(FRAGCOORD.xy, -VERTEX.z);
	} else {
		// Nothing big between her and the lens.
		dither_clip_by(FRAGCOORD.xy, dither_fade * smoothstep(0.8, 1.9, -VERTEX.z));
	}
	vec3 c = by_vertex ? COLOR.rgb : texture(albedo_texture, UV).rgb;
	vec2 k = woken(at);
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	// The nook's gray is the nook's: the hall's end wall, high up and to either side of its door, is the hall's.
	float along = at.x - cave_o.x;
	along -= step(150.0, along) * 16.0 * max(smoothstep(3.0, 6.0, at.y - cave_o.y), smoothstep(5.5, 7.5, abs(at.z - cave_o.z)));
	vec3 hue = room_mix(rock_hue, along);
	if (by_vertex) {
		float past = smoothstep(room_end[0] - 2.0, room_end[0] + 4.0, at.x - cave_o.x);
		vec2 h = slab(at.xz * 0.42);
		l *= mix(1.0, 0.84 + 0.30 * h.x, past);
		hue = mix(hue, room_mix(hue_b, at.x - cave_o.x) * 0.8, past * 0.2 * step(0.78, h.y));
	}
	vec3 gray = vec3(0.86, 0.90, 1.0) * l * 0.85;
	// Stone takes the room's breath; what has a color of its own keeps it.
	float own = smoothstep(0.10, 0.32, max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b)));
	vec3 warm = mix(hue * (0.25 + l * 1.35), c * 0.92, own * 0.85);
	ALBEDO = mix(gray, warm, k.x);
	EMISSION = hue * k.y * 0.5;
	ROUGHNESS = 1.0;
}
