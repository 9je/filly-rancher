// THE BEACH (world/tide_beach.gd): what the sand and the sea both know. One height map of the bed,
// so the foam lies where the water really ends, with no depth buffer read back.
#include "res://shaders/gray.gdshaderinc"
global uniform float dread;
uniform vec3 shore_o;
uniform vec4 bed_rect; // x, z, width, length in the beach's own measure
uniform sampler2D bed : filter_linear, repeat_disable;
uniform sampler2D cells : filter_linear_mipmap_anisotropic, repeat_enable;
// The sea: its height, how high it lately stood, and the wall of water of the last run.
uniform float sea = -0.75;
uniform float wet_to = -0.75;
uniform vec4 wall = vec4(1000.0, 0.0, 0.0, 0.0); // where (z), how high, the sea's height behind it, how much longer than 3.6 its face is (world/beach_boat.gd)
uniform vec3 sun_way = vec3(0.9, 0.2, 0.2);
uniform vec3 sun_gold : source_color = vec3(1.0, 0.80, 0.42);
uniform vec3 air : source_color = vec3(1.0, 0.68, 0.46);
// The one night there is (world/beach_after.gd): 0 the evening it always is, 1 that night.
uniform float night = 0.0;

vec2 shore_xz(vec3 w) {
	return vec2(shore_o.z - w.z, w.x - shore_o.x);
}

float bed_at(vec2 p) {
	return texture(bed, (p - bed_rect.xy + 0.5 * bed_rect.zw / vec2(textureSize(bed, 0) - 1)) / (bed_rect.zw * vec2(textureSize(bed, 0)) / vec2(textureSize(bed, 0) - 1))).r;
}
