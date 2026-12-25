shader_type spatial;
// GOLD PAINT (world/gold_ranch.gd): laid over whatever is there, up to a height. It knows nothing of the
// valley going gray (gray.gdshaderinc): that is the point of it.
// BLENDED, not solid: toon.gdshader is drawn with the see-through things (alpha_to_coverage), so a solid
// coat was laid down first and the house drawn over it. A little nearer the lens than what it lies on, and only a little:
// at 21 m it stood 1.3 m nearer, so the far sides of beams and sills were painted through the near ones, and whichever
// part was drawn last showed; for one picture here and there it was another (motion_book.gd's gold leg, 2026-12-25).
// It is a hair past the end of the line (ahead.gdshaderinc) and keeps its own depth, so the nearest gold is what you see.
render_mode blend_mix, cull_back, depth_draw_always, shadows_disabled;
#include "res://shaders/ahead.gdshaderinc"

uniform float up_to = 1000.0;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = nearer(PROJECTION_MATRIX, PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)), 0.0012);
}

void fragment() {
	float edge = up_to + sin(at.x * 5.0 + at.z * 7.0) * 0.12;
	if (at.y > edge) {
		discard;
	}
	// Painted light, in three fat bands, as the show draws gold.
	vec3 n = normalize(NORMAL);
	n = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float m = n.y * 0.42 + n.x * 0.22 + n.z * 0.12 + 0.5;
	vec3 c = mix(vec3(0.86, 0.44, 0.03), vec3(1.0, 0.68, 0.08), smoothstep(0.30, 0.36, m));
	c = mix(c, vec3(1.0, 0.86, 0.36), smoothstep(0.76, 0.82, m));
	// A glint walks over it now and then.
	float walk = fract((at.x + at.z) * 0.045 + at.y * 0.06 - TIME * 0.11);
	c += vec3(1.0, 0.9, 0.6) * smoothstep(0.965, 0.985, walk) * smoothstep(1.0, 0.985, walk) * 0.8;
	// Wet, just where the brush is.
	c += vec3(0.5, 0.42, 0.2) * smoothstep(0.35, 0.0, edge - at.y);
	ALBEDO = c;
	// Windows, timbers and shadows show through a little.
	ALPHA = 0.88;
	EMISSION = c * 0.24;
	ROUGHNESS = 0.45;
	SPECULAR = 0.4;
}
