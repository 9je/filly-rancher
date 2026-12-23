// The caves' rock, wood and floor: the props' own palette in the props' own light, gray till it wakes.
shader_type spatial;
render_mode cull_back, depth_draw_opaque, specular_disabled;
#include "res://shaders/cave.gdshaderinc"
#include "res://shaders/bounce.gdshaderinc"
#include "res://shaders/dither.gdshaderinc"
#include "res://shaders/cave_light.gdshaderinc"
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;
uniform bool by_vertex = false;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	dither_clip_near(FRAGCOORD.xy, -VERTEX.z);
	vec3 c = by_vertex ? COLOR.rgb : texture(albedo_texture, UV).rgb;
	vec2 k = woken(at);
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 hue = room_mix(rock_hue, at.x - cave_o.x);
	vec3 gray = vec3(0.86, 0.90, 1.0) * l * 0.85;
	// Stone takes the room's breath; what has a color of its own keeps it.
	float own = smoothstep(0.10, 0.32, max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b)));
	vec3 warm = mix(hue * (0.25 + l * 1.35), c * 0.92, own * 0.85);
	ALBEDO = mix(gray, warm, k.x);
	EMISSION = hue * k.y * 0.5;
	ROUGHNESS = 1.0;
}
