// The plain sheet under the levelled lawns (world/rnl_world.gd _pad_underlay): seen only where the grass has a
// gap, so it is drawn as if it stood a tenth farther off than it does.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://shaders/ahead.gdshaderinc"
uniform vec4 color : source_color = vec4(0.8, 0.86, 0.38, 1.0);

void vertex() {
	POSITION = nearer(PROJECTION_MATRIX, PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)), IN_SHADOW_PASS ? 0.0 : -0.1);
}

void fragment() {
	ALBEDO = color.rgb;
	ROUGHNESS = 1.0;
}
