// The jar room's floor: dark polished stone. Under it hang the same jars upside down, so it shines.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform vec4 stone : source_color = vec4(0.05, 0.05, 0.13, 1.0);
void fragment() {
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 g = fract(w.xz / 1.5);
	float line = 1.0 - smoothstep(0.012, 0.02, min(min(g.x, 1.0 - g.x), min(g.y, 1.0 - g.y)));
	float odd = mod(floor(w.x / 1.5) + floor(w.z / 1.5), 2.0);
	float e = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(stone.rgb * (1.0 + 0.5 * odd), vec3(0.55, 0.42, 0.16), line);
	ALPHA = mix(mix(0.45, 0.9, smoothstep(0.05, 0.75, e)), 0.95, line);
}
