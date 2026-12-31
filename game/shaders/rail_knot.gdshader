// A STRIP OF CLOTH TIED ON A RAIL (world/home_knots.gd). They hang in the wind by day. After dark there is none (`still`),
// and those with INSTANCE_CUSTOM.y stand out straight, all the same way (`toward`).
shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;
#include "res://shaders/gray.gdshaderinc"
uniform float still = 0.0;
uniform vec2 toward = vec2(1.0, 0.0);
uniform float len = 0.36;
varying vec3 at;
varying float weave;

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
	weave = INSTANCE_CUSTOM.z;
}

void fragment() {
	vec3 c = COLOR.rgb;
	vec3 pale = mix(c, vec3(1.0), 0.62);
	if (weave < 0.25) {
		c = mix(c, pale, step(0.66, fract(UV.y * 3.0)));
	} else if (weave < 0.75) {
		vec2 q = vec2(UV.x - 0.5, fract(UV.y * 3.0) - 0.5) * vec2(0.13, 0.12);
		c = mix(pale, c, smoothstep(0.022, 0.026, length(q)));
	} else {
		c = mix(c, pale, smoothstep(0.55, 0.62, UV.y));
	}
	c = drained(c, at);
	ALBEDO = c;
	// Thin cloth with the day behind it: the light comes through. (Lit from one side only it was a dark rag on three rails of four.)
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	EMISSION = c * 0.32 * (1.0 - still);
	ROUGHNESS = 1.0;
}
