// RAINBOW DASH'S BORROWED BIT OF RAINBOW (world/rainbow_run.gd): seven stripes and one more, and
// whoever is running in it. UV.x is metres along it (`len` round), UV.y across, 0 the top.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_always, shadows_disabled;
#include "res://shaders/rainbow_herd.gdshaderinc"

uniform sampler2D herd : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float len = 100.0;
uniform float tall = 2.0;
uniform float alpha = 1.0;
// The eighth stripe, and how much of it there is.
uniform vec3 more = vec3(1.0);
uniform float eighth = 1.0;
// metres along, frame, row, how much of her is here; and her box's height in metres.
uniform vec4 runner[6];
uniform vec4 coat[6];
uniform vec4 mane[6];
uniform int runners = 0;
uniform float pony = 2.2;
uniform float flow = 1.0;
uniform float ends = 0.0;

const vec3 COLORS[7] = vec3[](vec3(0.92, 0.16, 0.22), vec3(1.0, 0.48, 0.12), vec3(1.0, 0.86, 0.18),
	vec3(0.22, 0.76, 0.28), vec3(0.16, 0.5, 0.96), vec3(0.3, 0.24, 0.84), vec3(0.6, 0.28, 0.86));

void fragment() {
	float v = clamp(UV.y, 0.0, 0.9999);
	float n = 7.0 + eighth;
	float k = v * n;
	int idx = int(floor(k));
	vec3 c = idx < 7 ? COLORS[idx] : more;
	vec3 next = idx < 6 ? COLORS[idx + 1] : (eighth > 0.01 ? more : COLORS[6]);
	c = mix(c, next, smoothstep(0.86, 1.0, fract(k)) * 0.5);
	float a = alpha * smoothstep(0.0, 0.03, v) * (1.0 - smoothstep(0.97, 1.0, v));
	a *= mix(1.0, smoothstep(0.0, 3.0, UV.x) * smoothstep(0.0, 3.0, len - UV.x), ends);
	c *= 0.94 + 0.06 * sin(UV.x * 1.7 - TIME * 5.0 * flow) + 0.05 * step(0.93, sin(UV.x * 0.9 - TIME * 4.0 * flow));
	float wide = pony * HERD_ASPECT;
	vec2 dx = vec2(dFdx(UV.x) / wide, dFdx(UV.y) * tall / pony);
	vec2 dy = vec2(dFdy(UV.x) / wide, dFdy(UV.y) * tall / pony);
	for (int i = 0; i < runners; i++) {
		float d = UV.x - runner[i].x;
		d -= len * round(d / len);
		vec2 at = vec2(d / wide + 0.5, 1.0 - ((1.0 - v) * tall - 0.02) / pony);
		vec4 p = herd_pony(herd, at, runner[i].y, runner[i].z, coat[i].rgb, mane[i].rgb, dx, dy);
		c = mix(c, p.rgb, p.a * runner[i].w);
		a = max(a, p.a * runner[i].w);
	}
	if (a < 0.02) {
		discard;
	}
	ALBEDO = c;
	ALPHA = a;
}
