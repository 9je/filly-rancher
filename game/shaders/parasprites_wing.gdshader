shader_type spatial;
// The wings of the thousand in parasprites.gdshader.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/parasprite_look.gdshaderinc"
#include "res://shaders/parasprites_move.gdshaderinc"

void fragment() {
	vec4 g = ps_gauze(UV);
	// (Bright enough to come out white in the game's own light.)
	ALBEDO = g.rgb * 1.35;
	ALPHA = g.a;
}
