// THE STREAM IN GHASTLY GORGE: the show's flat turquoise, two tones, pale lines that run with it. UV.x across
// (0 to 1), UV.y along in meters. `fall` 1 for where it goes over the edge.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, specular_disabled;
#include "res://shaders/gray.gdshaderinc"
global uniform float dread;
uniform vec3 body : source_color = vec3(0.330, 0.800, 0.810);
uniform vec3 deep : source_color = vec3(0.220, 0.690, 0.760);
uniform vec3 foam : source_color = vec3(0.880, 0.980, 0.970);
uniform float pace = 1.5;
uniform float fall = 0.0;

void fragment() {
	float v = UV.y - TIME * pace;
	float px = max(fwidth(UV.y), 0.002);
	float n = gray_noise(vec2(UV.x * 5.0, v * mix(0.7, 0.35, fall)));
	vec3 c = mix(body, deep, smoothstep(0.50 - px, 0.54 + px, n));
	float lines = gray_noise(vec2(UV.x * mix(9.0, 16.0, fall) + sin(UV.y * 0.6) * 0.8, v * mix(0.42, 0.16, fall) + 20.0));
	c = mix(c, foam, smoothstep(0.76 - px, 0.80 + px, lines) * 0.85);
	float rim = min(UV.x, 1.0 - UV.x);
	c = mix(c, foam, 1.0 - smoothstep(0.05, 0.075, rim + (n - 0.5) * 0.05));
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	ALBEDO = mix(c, vec3(lum) * vec3(0.92, 0.95, 1.0), clamp(dread, 0.0, 1.0) * 0.6);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
