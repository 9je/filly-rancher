shader_type spatial;
// A rainbow with an end to it (world/last_night.gd): drawn from one foot to the other, seen by day and by night.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform float drawn : hint_range(0.0, 1.0) = 1.0;
uniform float faint : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * (1.0 - faint) * (1.0 - smoothstep(drawn * 1.05 - 0.05, drawn * 1.05, UV.x));
}
