shader_type spatial;
render_mode cull_back;
// The far hills' trees, painted by their corners, once the valley can go gray (world/gray_valley.gd _hill()).
#include "res://shaders/gray.gdshaderinc"
uniform vec4 tint : source_color = vec4(1.0);
uniform bool paint_srgb = false;
uniform float rough = 1.0;
uniform float spec = 0.5;
varying vec3 at;

void vertex() {
	if (paint_srgb) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92), lessThan(COLOR.rgb, vec3(0.04045)));
	}
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = drained(COLOR.rgb * tint.rgb, at);
	ROUGHNESS = rough;
	SPECULAR = spec;
}
