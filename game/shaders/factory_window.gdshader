// THE LONG WINDOW OVER THE TANKS: warm light behind frosted glass, and against it the shadows of
// ponies in a line, going one step further each time a press comes down. Shapes only.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;
uniform sampler2D shadows : filter_linear_mipmap, repeat_disable;
uniform vec4 light : source_color = vec4(1.0, 0.80, 0.42, 1.0);
uniform float moved = 0.0;
uniform float hop = 0.0;
// The strip's size in metres.
uniform vec2 size = vec2(6.3, 3.3);
uniform float start = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	// Along the hall, toward its beginning: that is where the slide is.
	vec2 m = vec2(start + (1.0 - UV.x) * size.x, (1.0 - UV.y) * size.y);
	float u = (m.x + moved) / 2.6;
	float id = floor(u);
	float pick = floor(hash(vec2(id, 3.0)) * 3.99);
	float up = 0.06 * hop * step(0.3, hash(vec2(id, 7.0)));
	vec2 q = vec2((fract(u) * 2.6 - 0.05) / 2.5, 1.0 - (m.y - 0.12 - up) / 2.0);
	float ink = 0.0;
	if (q.x > 0.02 && q.x < 0.98 && q.y > 0.02 && q.y < 0.985) {
		vec2 st = vec2((q.x + pick) / 4.0, q.y);
		ink = 1.0 - textureLod(shadows, st, 3.2).r;
		ink = smoothstep(0.25, 0.75, ink);
	}
	float frost = 0.94 + 0.06 * hash(floor(m * 26.0));
	vec3 c = light.rgb * mix(1.25, 0.8, UV.y) * frost;
	c = mix(c, light.rgb * vec3(0.30, 0.16, 0.14), ink * 0.94);
	ALBEDO = c * 1.4;
}
