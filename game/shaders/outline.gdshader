// Inverted-hull outline, used as the next_pass of a toon material. The hull is pushed out
// along the view-space normal by a constant number of PIXELS (not meters), so a pony's line
// stays the same weight at 2 m and at 20 m, as a drawn line would. The color is the
// surface's own albedo darkened, not black: the show outlines a lilac pony in deep purple.
//
// Lines thin past `fade_start` meters to a one-pixel floor at `fade_end`; they never vanish.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_always, shadows_disabled, fog_disabled;
#include "res://shaders/bounce.gdshaderinc"
#include "res://shaders/dither.gdshaderinc"
#include "res://shaders/hair.gdshaderinc"
#include "res://shaders/gray.gdshaderinc"
#include "res://shaders/ahead.gdshaderinc"

global uniform float dread;
global uniform float night_glow;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_texture = false;
uniform float darken : hint_range(0.0, 1.0) = 0.45;
uniform float width_px : hint_range(0.0, 8.0) = 1.6;
uniform float fade_start = 18.0;
uniform float fade_end = 42.0;
// An explicit color wins over the albedo-derived one when its alpha is above zero.
uniform vec4 line_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);
// Per INSTANCE, not per material: a far pony turns her line off without her materials being
// swapped (a swap rebuilds her render instance, which is what made tier changes hitch).
instance uniform float outline_on = 1.0;
// Picked out (the beam's target, the runner you backed): a line in this colour, never faded.
// The alpha is how loud: 1 a thick solid line, a fifth of that only a shade heavier than her
// own drawing and tinted from her own coat (playtest 2026-12-21 N31: the thick yellow line
// round every lock of hair was "gross and annoying").
instance uniform vec4 highlight : source_color = vec4(0.0);

// Ponies and little animals keep the color of their line too (gray.gdshaderinc).
uniform bool keeps_color = false;
// Where the ponies' lines have run out, metres from the lens (systems/render_budget.gd: just short of where the pass is
// taken off, 4000 in a film). Taken off at two pixels, every line in the herd went out like a lamp as she walked by.
global uniform float line_ends;
varying vec3 line_at;
// Above 0: the hull is gone this near the lens (the caves: a lens inside a rock saw only its ink).
uniform float lens_gone = 0.0;

void vertex() {
	VERTEX += bounce_offset(VERTEX);
	line_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 view_n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec4 clip = PROJECTION_MATRIX * view_pos;
	vec2 dir = (PROJECTION_MATRIX * vec4(view_n, 0.0)).xy;
	float len = length(dir);
	if (len > 0.0001) {
		dir /= len;
	}
	float dist = -view_pos.z;
	// NEVER FADED TO NOTHING (P8 S6; docs/aaa-review-2026-11-08.md 2.2): a herd at 25 m lost
	// its drawing and read as colour blobs. The line thins from width_px to a one-pixel floor
	// between fade_start and fade_end instead, the way a drawn line does at a distance.
	float floor_w = min(1.0, width_px) / max(width_px, 0.0001);
	float fade = mix(1.0, floor_w, smoothstep(fade_start, fade_end, dist));
	float w = width_px;
	if (highlight.a > 0.0) {
		fade = 1.0;
		w = max(width_px, 1.6) * mix(1.0, 2.4, highlight.a);
	} else if (keeps_color) {
		fade *= 1.0 - smoothstep(line_ends * 0.7, line_ends, length(view_pos.xyz));
	}
	clip.xy += dir * w * fade * 2.0 / VIEWPORT_SIZE * clip.w;
	// Behind what it goes round: on a plank or a leaf drawn from both sides, the line of the far side lay in
	// the near side's own plane and came through it in black flecks.
	POSITION = nearer(PROJECTION_MATRIX, clip, -0.0005);
	// A line casts no shadow: in a shadow pass EVERY vertex of the hull collapses to one
	// point, so each triangle is degenerate and the rasterizer drops it. Only a test that is
	// the same for the whole draw may do this; a per-vertex one (the fade) would collapse
	// some corners of a triangle and not others and smear it across the screen.
	if (IN_SHADOW_PASS || (outline_on < 0.5 && highlight.a <= 0.0)) {
		POSITION = vec4(0.0, 0.0, 2.0, 1.0);
	}
}

void fragment() {
	dither_clip_near(FRAGCOORD.xy, -VERTEX.z);
	if (lens_gone > 0.0) {
		dither_clip_by(FRAGCOORD.xy, smoothstep(lens_gone * 0.8, lens_gone, -VERTEX.z));
	}
	vec3 base = albedo.rgb;
	if (use_texture) {
		base *= texture(albedo_texture, UV).rgb;
	}
	vec3 c = base * darken;
	if (line_color.a > 0.0) {
		c = line_color.rgb;
	}
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(lum), clamp(dread, 0.0, 1.0) * 0.5);
	if (!keeps_color) {
		c = drained(c, line_at);
	}
	// The ink darkens with the night: it is unlit, and at its day's color every far hill was ringed
	// by a pale wire (2026-12-22).
	c *= mix(1.0, 0.36, clamp(night_glow, 0.0, 1.0));
	if (highlight.a > 0.0) {
		vec3 quiet = mix(base, highlight.rgb, 0.6);
		c = mix(c, mix(quiet, highlight.rgb, smoothstep(0.3, 1.0, highlight.a)), smoothstep(0.0, 0.2, highlight.a));
	}
	ALBEDO = c;
	// ONE DRAW A LINE, NOT FIVE (lag 1A, 2026-12-25). Whatever writes alpha is left out of the depth pass and of every
	// square of the shadow map, where the line had nothing to give and was drawn all the same. It still goes down before
	// any glass or water (its material's render_priority, ToonStyler.LINE_FIRST) and still writes its depth.
	ALPHA = 1.0;
}
