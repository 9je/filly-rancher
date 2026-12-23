// THE VALLEY, FROM CLOUDSDALE (world/cloudsdale.gd): a photograph of the real one taken from straight above
// (scenes/test/bake_from_above.gd), laid over its own hills a long way down, going to air at its edges.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;

uniform sampler2D photo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 air : source_color = vec3(0.6, 0.84, 0.97);
uniform vec3 light : source_color = vec3(1.0);
uniform float haze = 0.30;
uniform float ready = 1.0;

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q);
	vec3 c = texture(photo, UV).rgb;
	// Little clouds' shadows going over it.
	float s = sin(UV.x * 21.0 + TIME * 0.05) * sin(UV.y * 17.0 - TIME * 0.03) + 0.5 * sin(UV.x * 43.0 + UV.y * 31.0 + TIME * 0.06);
	c *= 1.0 - 0.16 * smoothstep(0.55, 0.75, s);
	ALBEDO = mix(c * light, air, clamp(haze + smoothstep(0.55, 0.98, r) * (1.0 - haze), 0.0, 1.0));
	// And to nothing at all before its corners: from under the city they could be counted.
	ALPHA = 1.0 - smoothstep(0.80, 0.99, r);
	FOG = vec4(0.0);
}
