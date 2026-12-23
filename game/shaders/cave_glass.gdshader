// A crystal looking glass: you see the far side through a breath of color, with two slanted shines drawn on it.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(0.75, 0.9, 1.0, 1.0);
uniform float body = 0.14;
uniform vec2 size = vec2(2.6, 4.4);
void fragment() {
	vec2 p = UV * size;
	float s = p.x + p.y * 0.55 + CAMERA_POSITION_WORLD.x * 0.25 + CAMERA_POSITION_WORLD.z * 0.25;
	float f = fract(s / 5.2);
	float shine = step(0.30, f) * step(f, 0.38) + step(0.41, f) * step(f, 0.43);
	ALBEDO = mix(tint.rgb, vec3(1.0), shine);
	ALPHA = body + shine * 0.16;
}
