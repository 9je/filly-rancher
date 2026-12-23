// Clear glass drawn flat: nothing in the middle, a pale line at the edge and one slanting shine.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_back;
uniform vec4 tint : source_color = vec4(0.86, 0.95, 1.0, 1.0);
uniform float shine_at = 0.55;
uniform float strength = 1.0;
// How far in from the edge the pale line reaches, and a breath of white over all of it.
uniform float rim_to = 0.30;
uniform float body = 0.0;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	float e = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = 1.0 - smoothstep(rim_to - 0.08, rim_to, e);
	float streak = smoothstep(0.985, 0.99, dot(NORMAL, normalize(vec3(-shine_at, 0.15, 1.0)))) ;
	ALBEDO = tint.rgb;
	ALPHA = min(1.0, body + max(rim * 0.34, streak * 0.3) * strength);
}
