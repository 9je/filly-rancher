// The inside of a pane's crystal (world/cave_light.gd _niche): dark blue glass going back, facets by the
// way each side lies; awake, full of its own color.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 hue : source_color = vec4(0.6, 0.8, 1.0, 1.0);
uniform float wake = 0.0;
void fragment() {
	float up = UV.x;
	float back = UV.y;
	float band = step(0.5, fract(up * 1.6 + back * 0.9 + 0.2));
	vec3 dull = mix(vec3(0.17, 0.19, 0.27), vec3(0.09, 0.10, 0.17), back) + 0.02 * band;
	vec3 lit = hue.rgb * mix(0.95, 0.55, back) + 0.08 * band;
	ALBEDO = mix(dull, lit, wake);
}
