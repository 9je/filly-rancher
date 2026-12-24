// The Haybrook Rainbow: seven soft bands across the arc's width (UV.y), brightest at the
// heart, fading at both ends of the arc (UV.x) and at its edges. Spectral: the dread grade
// greys everything else and leaves this, because it is what the valley is being turned into.
// `bands` lets the Rescue path take one band out per cut pylon (STORY.md section 5).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/rainbow_herd.gdshaderinc"

uniform float brightness : hint_range(0.0, 3.0) = 1.0;
uniform float alpha : hint_range(0.0, 1.0) = 0.72;
uniform int bands : hint_range(0, 7) = 7;
uniform float flow_speed = 0.06;
// The Rainboom's ring (sky_events.gd): a flat ring, so no fade at the arc's ends, and the
// bands cut crisp the way the show draws the boom, not painted soft.
uniform bool ring = false;
// How deep its colors are: at 1 as painted, not as light (the day of the Rainboom).
uniform float deep : hint_range(0.0, 1.0) = 0.0;
// 0 by day, 1 at full dark (night_lights.gd). At night the arc keeps its glow but thins, so it
// hangs in the dark sky instead of sitting on it like a sticker (Fable round 2 renders).
global uniform float night_glow;

// WHAT RAINBOW DASH FOUND UP THERE (world/rainbow_run.gd): a stripe more for each of the last few
// ponies sent to Sunny Acres, in her colors, and somepony running in every stripe. Off till then.
uniform int more : hint_range(0, 4) = 0;
uniform vec4 more_coat[4];
uniform vec4 more_mane[4];
uniform float more_row[4];
uniform float herd_on : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D herd : filter_linear_mipmap_anisotropic, repeat_disable;
// Seconds of running (below 0: the clock's), whether they have stopped, and the frame they stand in.
uniform float herd_clock = -1.0;
uniform float herd_stop : hint_range(0.0, 1.0) = 0.0;
uniform float herd_stand = 8.0;
uniform float arc_len = 420.0;
uniform float arc_wide = 36.0;
uniform float plain[10];

const vec3 COLORS[7] = vec3[](vec3(0.95, 0.27, 0.32), vec3(1.0, 0.58, 0.22), vec3(1.0, 0.9, 0.3),
	vec3(0.36, 0.84, 0.4), vec3(0.3, 0.62, 0.98), vec3(0.42, 0.36, 0.9), vec3(0.7, 0.4, 0.92));

void fragment() {
	float v = clamp(UV.y, 0.0, 0.9999);
	float n = 7.0 + float(more);
	int idx = int(floor(v * n));
	float inband = fract(v * n);
	vec3 c = idx < 7 ? COLORS[idx] : more_coat[idx - 7].rgb * 0.7;
	// Soft seams between bands, like a painted rainbow.
	vec3 next = idx + 1 < 7 ? COLORS[idx + 1] : (idx - 6 < more ? more_coat[max(idx - 6, 0)].rgb * 0.7 : c);
	c = mix(c, next, smoothstep(0.82, 1.0, inband) * (ring ? 0.0 : 0.5));
	c = mix(c, c * c * 1.12, deep);
	float shown = (idx < bands || idx >= 7 && bands > 0) ? 1.0 : 0.0;
	float soft = ring ? 0.012 : 0.06;
	float edge = smoothstep(0.0, soft, v) * (1.0 - smoothstep(1.0 - soft, 1.0, v));
	// It never gets to the ground, once you have been up and seen.
	float ends = ring ? 1.0 : smoothstep(0.0, 0.08, UV.x) * (1.0 - smoothstep(mix(0.86, 0.68, herd_on), mix(1.0, 0.8, herd_on), UV.x));
	// A slow shimmer flowing out of the Works, as if it were being poured.
	float flow = 0.9 + 0.1 * sin((UV.x * 40.0 - TIME * flow_speed * 40.0));
	float solid = 0.0;
	if (herd_on > 0.0) {
		float high = arc_wide / n;
		float box = high * 1.12;
		float wide = box * HERD_ASPECT;
		float apart = wide * 1.9;
		float t = herd_clock < 0.0 ? TIME : herd_clock;
		float b = float(idx);
		float along = UV.x * arc_len - t * high * (2.1 + 0.35 * herd_hash(vec2(b, 3.0))) + 17.0 * b;
		float who = floor(along / apart);
		float r1 = herd_hash(vec2(who, b));
		vec2 at = vec2((fract(along / apart) * apart - (0.1 + 0.6 * r1) * (apart - wide)) / wide, 1.0 - inband * high / box);
		float frame = mix(mod(floor(t * 13.0 + r1 * 8.0), 8.0), herd_stand, step(0.5, herd_stop));
		vec3 coat = mix(c, vec3(1.0), 0.6);
		vec3 mane = c * c * 0.8;
		float row = plain[int(floor(herd_hash(vec2(who, b + 9.0)) * 9.99))];
		if (idx >= 7) {
			coat = mix(more_coat[idx - 7].rgb, vec3(1.0), 0.3);
			mane = more_mane[idx - 7].rgb;
			row = more_row[idx - 7];
		}
		vec2 dx = vec2(dFdx(UV.x) * arc_len / wide, dFdx(UV.y) * arc_wide / box);
		vec2 dy = vec2(dFdy(UV.x) * arc_len / wide, dFdy(UV.y) * arc_wide / box);
		vec4 p = herd_pony(herd, at, frame, row, coat, mane, dx, dy);
		c = mix(c, p.rgb, p.a * herd_on);
		solid = p.a * herd_on;
	}
	ALBEDO = c * brightness * flow;
	// Close to, it is thicker than it looks from down there.
	float thick = mix(alpha, 0.93, herd_on * (1.0 - smoothstep(35.0, 110.0, length(VERTEX))));
	ALPHA = max(thick * edge, solid) * ends * shown * (1.0 - 0.97 * night_glow);
}
