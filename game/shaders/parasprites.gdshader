shader_type spatial;
// A THOUSAND PARASPRITES IN ONE DRAW (world/parasprites.gd). Everything they do is done here: hanging about what they
// eat, falling in behind the band, bobbing along the way it went, all on the beat. The game moves two numbers.
render_mode diffuse_toon, specular_disabled, cull_back;
#include "res://shaders/parasprite_look.gdshaderinc"

#include "res://shaders/parasprites_move.gdshaderinc"

void fragment() {
	vec3 c = ps_paint(o, kind, coat, step(0.965, fract(TIME * 0.31 + mine * 7.0)));
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = c * 0.42;
}
