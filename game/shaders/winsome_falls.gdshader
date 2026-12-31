// WINSOME FALLS (world/place_falls.gd): the show's rainbow water, six flat bands side by side, with pale lines that run down
// them. UV.x across (0 to 1), UV.y along in meters. `pool` 1: the same water lying still, spread out from the foot of the falls.
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_opaque, specular_disabled;
#include "res://shaders/gray.gdshaderinc"
global uniform float dread;
uniform float pool = 0.0;
uniform float pace = 4.5;

vec3 band(float k) {
	k = clamp(floor(k), 0.0, 5.0);
	if (k < 1.0) { return vec3(0.840, 0.110, 0.140); }
	if (k < 2.0) { return vec3(0.930, 0.330, 0.080); }
	if (k < 3.0) { return vec3(0.960, 0.700, 0.080); }
	if (k < 4.0) { return vec3(0.180, 0.620, 0.170); }
	if (k < 5.0) { return vec3(0.070, 0.430, 0.850); }
	return vec3(0.330, 0.130, 0.640);
}

void fragment() {
	float v = UV.y - TIME * mix(pace, 0.55, pool);
	float px = max(fwidth(UV.y), 0.002);
	float n = gray_noise(vec2(UV.x * 7.0, v * mix(0.30, 0.8, pool)));
	float side = UV.x + (n - 0.5) * mix(0.035, 0.09, pool);
	vec3 c = band(side * 6.0);
	float lines = gray_noise(vec2(UV.x * mix(34.0, 12.0, pool), v * mix(0.20, 0.9, pool) + 20.0));
	c = mix(c, vec3(0.930, 0.970, 1.0), smoothstep(0.70 - px, 0.74 + px, lines) * mix(0.75, 0.45, pool));
	float rim = min(UV.x, 1.0 - UV.x);
	c = mix(c, vec3(0.950, 0.980, 1.0), (1.0 - smoothstep(0.02, 0.035, rim + (n - 0.5) * 0.02)) * (1.0 - pool));
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	ALBEDO = mix(c, vec3(lum) * vec3(0.92, 0.95, 1.0), clamp(dread, 0.0, 1.0) * 0.8);
	ALPHA = mix(1.0, COLOR.a * 0.72, pool);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
