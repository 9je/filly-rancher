// A STRIP OF CLOTH TIED ON A RAIL (world/home_knots.gd). They hang in the wind by day. After dark there is none (`still`),
// and those with INSTANCE_CUSTOM.y stand out straight, all the same way (`toward`).
shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;
#include "res://shaders/gray.gdshaderinc"
uniform float still = 0.0;
uniform vec2 toward = vec2(1.0, 0.0);
uniform float len = 0.52;
varying vec3 at;

void vertex() {
	// UV.y: 0 at the knot, 1 at the end of the strip.
	float k = UV.y;
	float luck = INSTANCE_CUSTOM.x * 6.283;
	float gust = 0.55 + 0.45 * sin(TIME * 0.43 + VERTEX.x * 0.21);
	vec2 blow = vec2(0.8, 0.6) * (0.35 + 0.65 * sin(TIME * 2.1 + luck + k * 2.4)) * 0.17 * k * gust;
	VERTEX.xz += blow * (1.0 - still);
	float pull = INSTANCE_CUSTOM.y * still;
	VERTEX.xz += toward * len * k * pull;
	VERTEX.y += len * k * pull * 0.96 + sin(TIME * 13.0 + luck + k * 5.0) * 0.010 * k * pull;
	at = VERTEX;
}

void fragment() {
	ALBEDO = drained(COLOR.rgb * mix(1.0, 0.82, step(0.5, fract(UV.x * 1.5)) * step(0.02, UV.y)), at);
	ROUGHNESS = 1.0;
}
