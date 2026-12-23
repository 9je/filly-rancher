// A beam of light: a bright middle, a soft side, and dust going along it. y runs along it, 0 to 1.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform float length_m = 10.0;
uniform float strength = 1.0;
varying vec2 uv_;
void vertex() {
	uv_ = UV;
}
void fragment() {
	float e = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float soft = pow(e, 2.6) * 0.42;
	float core = smoothstep(0.80, 0.93, e) * 0.75;
	float y = uv_.y * length_m;
	float dust = 0.85 + 0.15 * sin(y * 2.1 - TIME * 3.0) * sin(y * 0.73 + TIME);
	float mote = step(0.985, fract(sin(floor(y * 7.0 - TIME * 4.0) * 91.7) * 437.5)) * step(0.5, e) * 0.35;
	ALBEDO = mix(tint.rgb, vec3(1.0), core) * (soft + core + mote) * dust * strength;
}
