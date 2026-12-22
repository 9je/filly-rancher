shader_type spatial;
// SHINING ARMOR'S SHIELD (char_games/shiningarmor.gd): a clear pink bubble, solid at its edge and
// faint in the middle, with a slow sheen and a flash where it is struck.
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.45, 0.85, 1.0);
uniform float strength = 1.0;
uniform float flash = 0.0;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float rim = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float edge = smoothstep(0.55, 0.95, rim);
	float sheen = smoothstep(0.93, 1.0, sin(local.y * 5.0 + local.x * 2.5 - TIME * 2.2));
	ALBEDO = mix(tint.rgb, vec3(1.0, 0.94, 1.0), clamp(edge * 0.45 + sheen * 0.5 + flash, 0.0, 1.0));
	ALPHA = clamp((0.10 + edge * 0.6 + sheen * 0.16 + flash * 0.45) * strength, 0.0, 0.92);
}
