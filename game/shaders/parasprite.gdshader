shader_type spatial;
// One parasprite by itself (world/parasprites.gd, one()): the same animal as the thousand in parasprites.gdshader.
render_mode diffuse_toon, specular_disabled, cull_back;
#include "res://shaders/parasprite_look.gdshaderinc"

uniform vec3 coat : source_color = vec3(0.4, 0.65, 0.85);
varying float kind;
varying vec3 o;

void vertex() {
	kind = floor(COLOR.r + 0.5);
	o = VERTEX;
}

void fragment() {
	vec3 c = ps_paint(o, kind, coat, step(0.965, fract(TIME * 0.31)));
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = c * 0.42;
}
