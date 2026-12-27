// Every bulb, tube and lit window in Las Pegasus (world/las_pegasus.gd; tools/blender_props/props_vegas.py). Which color is a
// swatch of the city's palette; where across that swatch the face sits says when it is on: four steps of a slow chase, or
// always. `power` is the current: one number, and the whole city dims.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D picture : source_color, filter_nearest, repeat_disable;
uniform float power = 1.0;
uniform float night = 0.0;
varying float far;

void vertex() {
	far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	float x = UV.x * 16.0;
	float place = floor(fract(x) * 5.0);
	vec3 c = textureLod(picture, vec2((floor(x) + 0.5) / 16.0, UV.y), 0.0).rgb;
	float t = fract(TIME * 0.42 - place * 0.25);
	float on = mix(0.42, 1.0, smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.42, 0.62, t)));
	// Far off they are too small to take turns: all of them half way, and nothing glitters.
	on = mix(on, 0.8, smoothstep(45.0, 95.0, far));
	on = place > 3.5 ? 1.0 : on;
	// Colored light, not white: what is brighter than the picture holds would come out white, so its color is made deeper first.
	vec3 deep = max(mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, 1.0 + 0.45 * night), 0.0);
	vec3 lit = deep * (1.0 + 0.75 * night);
	// Off: the glass keeps its color, a shade down (by day it was gray, and the whole resort was hung with gray beads).
	vec3 dead = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, mix(1.0, 0.45, night)) * mix(0.86, 0.17, night);
	ALBEDO = mix(dead, lit, on * power);
}
