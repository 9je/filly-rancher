// The one light model for everything on screen: ponies, props, buildings.
// Two tones (a hard step on N.L with a narrow soft band), a cool tinted shadow instead of
// grey, and an optional stepped rim. Shadow casts and self-shadow land on the same band, so
// a pony standing in a barn's shadow reads exactly like the shadow side of her own body.
//
// `dread` is a global (project.godot [shader_globals]) set by WorldTone: it pulls albedo
// toward its own luminance so the valley grays out together, except materials flagged
// `spectral`, which stay saturated, because in the dread grade the only color left is the
// Works' output.
shader_type spatial;
render_mode cull_back, depth_draw_opaque, specular_disabled;
// ONLY WHAT IS CUT OUT OF A CARD WRITES ALPHA (lag 1A, 2026-12-25). A shader that does is drawn with the glass: sorted
// by distance, one at a time, whatever it is made of. For a year that was the whole valley. CUT_OUT is set by
// ToonStyler.cut_shader() for leaves and hair cards; everything else is drawn as the solid thing it is.
#ifdef CUT_OUT
render_mode alpha_to_coverage;
#endif
#include "res://shaders/bounce.gdshaderinc"
#include "res://shaders/dither.gdshaderinc"
#include "res://shaders/hair.gdshaderinc"
#include "res://shaders/gray.gdshaderinc"
#include "res://shaders/ahead.gdshaderinc"

global uniform float dread;
// 0 by day, 1 after dark: set by NightLights. Lights the windows painted into a house's
// texture (window_mask, from tools/window_masks.py) so a night street has warm panes.
global uniform float night_glow;
// The violet a low sun leaves in the shade (world/sky_rig.gd PHASE_SHADE_AIR). Added, not multiplied:
// no light color turns the shade of green grass violet, it only goes olive.
global uniform vec3 shade_air;
// THE PLAYER IS NEVER BEHIND A LEAF (docs/MAP_AUDIT.md round 3, review top fix 1): xyz is her
// chest in world space, w is 1 while the gameplay lens is live (camera_rig.gd). Anything that
// is not ground and stands between the lens and her, inside a narrow tube along that line,
// screen-doors away, so a tree crown, an eave or a sign over her never hides her.
global uniform vec4 see_through;
// 1 on the player's own meshes (camera_rig.gd): she is what the tube keeps in view.
instance uniform float see_exempt = 0.0;
// COLOR STOPS HERE (world/gray_pony.gd): above this world height she is gray, so color can climb
// her from the hooves up and drain away again. Far overhead: everypony else keeps her colors.
instance uniform float color_to : instance_index(9) = 100000.0;
// The height of the water she stands in (world/character_shade.gd): a line of foam goes round her
// where she meets it. Without it a wading pony read as standing on glass.
instance uniform float water_line : instance_index(10) = -1000.0;
// world_shade (in the shade as a whole) is declared in hair.gdshaderinc, for the slots.
varying float v_world_shade;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_texture = false;
// Trees (rnl_world.gd): they screen-door away within 3.4 m of the lens, not 1 m,
// so a lens that passes through a crown looks out of a hollow, not into one big leaf.
uniform bool foliage = false;
// RnL ground (core-loop): Source "blend" brushes mix two textures by a painted vertex weight.
uniform bool use_blend = false;
uniform bool blend_crisp = false;
uniform sampler2D blend_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// The blend texture's own tiling (town paving: one stone size whether it is the brush's own
// texture or blended into the grass, whose UVs repeat twice as often).
uniform float blend_uv_scale = 1.0;
uniform float albedo_uv_scale = 1.0;
uniform vec3 shadow_tint : source_color = vec3(0.72, 0.74, 0.92);
// How much of the sun still reaches the shadow side, before the tint. Ambient sky light
// adds on top, so this stays low.
uniform float shadow_fill : hint_range(0.0, 1.0) = 0.32;
uniform float band_center : hint_range(-1.0, 1.0) = 0.0;
uniform float band_softness : hint_range(0.0, 0.5) = 0.035;
// LIT BY THE FACE'S OWN WAY, not by its corners' (world/rnl_world.gd OWN_FACES). The map's boxes came with each corner's
// normal averaged over three sides: a flat wall was half in light and half in shade along a slant, and where two boxes share a
// wall the picture jumped from one's slant to the other's with every step (tools/twin_faces.py, motion_book.gd).
uniform bool own_face = false;
// How much of the sun's cast shadow lands on this surface (ponies 0: see ToonStyler's preset).
uniform float cast_shadow : hint_range(0.0, 1.0) = 1.0;
// A mane or tail (ToonStyler.is_hair): one crisp lighter streak, the show's hair shine.
uniform float hair_shine : hint_range(0.0, 1.0) = 0.0;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.0;
uniform float rim_width : hint_range(0.0, 1.0) = 0.22;
uniform bool spectral = false;
// Ponies and little animals: they still have theirs when the valley has not (gray.gdshaderinc).
uniform bool keeps_color = false;
uniform float alpha_scissor : hint_range(0.0, 1.0) = 0.0;
// BAKED AO (P8; tools/blender_props/bake_ao.py): the props and buildings carry a Cycles ambient
// occlusion map on their second UV set, beside the model as <name>_ao.png; ToonStyler hands it
// in and it is multiplied here by this much. Off (use_ao) for ponies and anything unbaked.
uniform bool use_ao = false;
uniform sampler2D ao_texture : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform float ao_strength : hint_range(0.0, 1.0) = 0.85;
uniform bool use_windows = false;
// How hard the lit panes glow: softer where the whole material is glass (big flat panes).
uniform float window_energy = 2.2;
uniform vec3 window_tint = vec3(1.0, 0.80, 0.46);
uniform sampler2D window_mask : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 emission : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
// 1 where the glow comes from a picture (a lit sign): its own colors shine, a little by day and
// more after dark. Without it the sign was one white board (the burger joint, 2026-12-22).
uniform float emission_pictured = 0.0;

// A Mane Six body whose cutie mark the export stretched over its whole texture: the texture is
// drawn only where she faces sideways (her flanks), and her plain coat everywhere else, so the
// back of her rump does not wear a sliver of the mark (ToonStyler.is_mark_texture).
uniform bool mark_sides_only = false;
// A HUE REMAP (P9 item 71: Spike's texture is a mauve pink, the show draws him purple). Texels
// within hue_remap.y (0..1 hue units) of hue hue_remap.x with some colour in them are turned to
// hue_remap.z, their saturation and value scaled by hue_remap_sv. Off while hue_remap.x < 0.
uniform vec4 hue_remap = vec4(-1.0, 0.0, 0.0, 0.0);
uniform vec2 hue_remap_sv = vec2(1.0, 1.0);
uniform vec4 mark_coat : source_color = vec4(1.0);
// THE INSIDE OF THE MOUTH (cinema proof 2026-12-15): every ReVAmped head paints it hot magenta
// in the same UV box, which the grade turns neon. Texels of that paint in mouth_rect (u0, v0, u1,
// v1; off while u1 <= u0) become the show's dark red. Matched on the paint itself, the same on
// all 38 textures: "any warm saturated texel" also took the lip line and coat of a dozen purple,
// pink and tan ponies, who stood about with a gaping red mouth (2026-12-22).
uniform vec4 mouth_rect = vec4(0.0);
uniform vec3 mouth_paint : source_color = vec3(0.71, 0.11, 0.451);
uniform vec3 mouth_color : source_color = vec3(0.19, 0.035, 0.07);
varying vec3 model_normal;

// A COAT MARKING (PS7, playtest 2026-11-05 item 6): 0 none, 1 socks, 2 a blaze, 3 a star,
// 4 dapples (PonyLook.Marking), in marking_color. Masked on her REST pose, which PonyPaint
// bakes into CUSTOM0 on the coat meshes of a pony who has one, in model metres facing -Z.
uniform int marking = 0;
uniform vec4 marking_color : source_color = vec4(0.98, 0.97, 0.94, 1.0);
varying vec3 rest_pos;
varying vec3 hair_mid_view;

// THE MEADOW'S GRASS (map round 2, owner 2026-12-18: "I want the map to be spotless"). The RnL
// grass textures are flat fills, so under the noon sun the open ground read as one pale lime
// wash. A ground surface with ground_var > 0 paints its green texels (paving and dirt are left
// alone) in world space: a deeper base (ground_tint), large crisp-edged patches of a darker and
// a sunnier green, and near the lens small ink tufts like the RnL trees' sketch marks.
uniform float ground_var : hint_range(0.0, 1.0) = 0.0;
uniform vec3 ground_tint : source_color = vec3(1.0);
uniform float ground_marks : hint_range(0.0, 1.0) = 0.0;
varying vec3 ground_pos;

float g_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float g_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(g_hash(i), g_hash(i + vec2(1.0, 0.0)), u.x),
		mix(g_hash(i + vec2(0.0, 1.0)), g_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// The distance from p to a blade from a to b, thinned toward its tip b.
float g_blade(vec2 p, vec2 a, vec2 b, float w) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - w * (1.0 - 0.75 * h);
}

float g_tuft_d(vec2 xz, float w, float dens) {
	vec2 id = floor(xz / 1.4);
	vec2 f = fract(xz / 1.4) * 1.4;
	if (g_hash(id + 3.1) > dens) {
		return 9.0;
	}
	vec2 q = f - vec2(0.4 + 0.6 * g_hash(id + 7.7), 0.4 + 0.6 * g_hash(id + 1.3));
	float s = 0.22 + 0.12 * g_hash(id + 5.5);
	float a = g_hash(id + 9.2) * 6.2831853;
	q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q / s;
	float d = g_blade(q, vec2(-0.3, 0.0), vec2(-0.75, -0.85), w / s);
	d = min(d, g_blade(q, vec2(0.0, 0.08), vec2(0.08, -1.15), w / s));
	d = min(d, g_blade(q, vec2(0.3, 0.0), vec2(0.8, -0.75), w / s));
	return d * s;
}

// A tuft of three splayed blades, about two cells in five (1.4 m cells): < 0 on a blade.
float g_tuft(vec2 xz, float w) {
	return g_tuft_d(xz, w, 0.42);
}

// The same tuft at `cell` metres a cell, `dens` of the cells holding one, offset by `seed`.
float g_tuft_c(vec2 xz, float w, float cell, float dens, float seed) {
	float k = 1.4 / cell;
	return g_tuft_d(xz * k + vec2(seed * 31.7, seed * 17.3), w * k, dens) / k;
}

// THE GROUND AT HER HOOVES (owner, 2026-12-18: "the floor in the first view still looks like
// shit": a flat smear right in front of the player). Near the lens only: fine grass strokes in a
// darker and a lighter green, three-leaf clover and the odd pebble, all world space and toon flat,
// each faded out before it is thinner than a pixel. Returns the painted color.
vec3 ground_near(vec3 painted, vec3 base, vec2 xz, float dist, float up_y) {
	// One pixel's width in metres here, taken before any branch (a derivative inside a
	// per-cell branch is undefined at the cell's edge and drew dotted lines).
	float px = max(length(fwidth(xz)) * 0.7, 0.001);
	float near = (1.0 - smoothstep(14.0, 26.0, dist)) * smoothstep(0.72, 0.86, up_y);
	// A mottle at two scales, so the near ground is never one flat fill.
	float m = g_noise(xz / 0.9 + 5.0) * 0.6 + g_noise(xz / 2.6 + 11.0) * 0.4;
	painted *= mix(1.0, mix(0.9, 1.08, m), near);
	// Crisp-edged darker clumps about a metre across, the toon way to draw a lawn's tussocks.
	float cl = g_noise(xz / 1.1 + 23.0) * 0.7 + g_noise(xz / 0.45 + 3.0) * 0.3;
	float cw = max(0.01, fwidth(cl));
	painted *= mix(1.0, 0.86, smoothstep(0.6 - cw, 0.6 + cw, cl) * near);
	float lw = 0.021;
	// Three layers of blades: deep, mid and sunlit, dense enough to read as a lawn.
	float da = g_tuft_c(xz, lw, 0.30, 0.85, 1.0);
	float aa = px;
	float fa = (1.0 - smoothstep(-aa, aa, da)) * (1.0 - smoothstep(0.6, 1.4, aa / lw));
	float db = g_tuft_c(xz, lw, 0.27, 0.75, 2.0);
	float ab = px;
	float fb = (1.0 - smoothstep(-ab, ab, db)) * (1.0 - smoothstep(0.6, 1.4, ab / lw));
	float dm = g_tuft_c(xz, lw * 1.3, 0.55, 0.6, 3.0);
	float am = px;
	float fm = (1.0 - smoothstep(-am, am, dm)) * (1.0 - smoothstep(0.6, 1.4, am / (lw * 1.3)));
	painted = mix(painted, base * vec3(0.66, 0.80, 0.60), fa * near * 0.85);
	painted = mix(painted, base * vec3(0.82, 0.94, 0.74), fm * near * 0.6);
	painted = mix(painted, base * vec3(1.18, 1.16, 0.88), fb * near * 0.9);
	// Clover: three round leaves round a point, in one cell of eight (0.9 m cells).
	vec2 cid = floor(xz / 0.9);
	if (g_hash(cid + 4.4) < 0.22) {
		vec2 c = (cid + vec2(0.3 + 0.4 * g_hash(cid + 2.2), 0.3 + 0.4 * g_hash(cid + 6.6))) * 0.9;
		float a0 = g_hash(cid + 8.8) * 6.2831853;
		float dc = 9.0;
		for (int i = 0; i < 3; i++) {
			float a = a0 + float(i) * 2.0943951;
			dc = min(dc, length(xz - c - vec2(cos(a), sin(a)) * 0.055) - 0.05);
		}
		float ac = px;
		float leaf = (1.0 - smoothstep(-ac, ac, dc)) * (1.0 - smoothstep(0.6, 1.4, ac / 0.05));
		painted = mix(painted, base * vec3(0.66, 0.92, 0.70), leaf * near);
		// One in three wears a little white bloom.
		if (g_hash(cid + 1.9) < 0.33) {
			float dw = length(xz - c) - 0.022;
			float bloom = 1.0 - smoothstep(-ac, ac, dw);
			painted = mix(painted, vec3(0.97, 0.96, 0.90), bloom * near);
		}
	}
	// Pebbles: a small warm-grey oval in one cell of fourteen (1.7 m cells), with a shaded lip.
	vec2 pid = floor(xz / 1.7);
	if (g_hash(pid + 9.9) < 0.10) {
		vec2 c = (pid + vec2(0.25 + 0.5 * g_hash(pid + 3.3), 0.25 + 0.5 * g_hash(pid + 7.1))) * 1.7;
		float r = 0.025 + 0.02 * g_hash(pid + 5.2);
		vec2 q = (xz - c) / vec2(r * 1.45, r);
		float dp = (length(q) - 1.0) * r;
		float ap = px;
		float peb = (1.0 - smoothstep(-ap, ap, dp)) * (1.0 - smoothstep(0.6, 1.4, ap / r));
		vec3 stone = base * mix(vec3(0.95, 0.90, 0.95), vec3(1.25, 1.18, 1.15), smoothstep(-0.3, 0.6, -q.y));
		painted = mix(painted, stone, peb * near);
	}
	return painted;
}


// A HILLSIDE IS PAINTED TOO (2026-12-22). The meadow's paint is laid out flat in x and z and is let go
// on a steep face, so every hill over the valley was one blank green slab. Here the face is painted
// in its own plane, along the hill and up it: broad strokes that follow the contour, big tufts,
// a cool foot where the hill meets the meadow and a sunnier brow.
vec3 slope_paint(vec3 base, vec3 wp, vec3 gn, float dist) {
	float along = abs(gn.x) > abs(gn.z) ? wp.z : wp.x;
	float up = wp.y + (g_noise(wp.xz / 9.0 + 5.0) - 0.5) * 3.0;
	float broad = g_noise(vec2(along / 13.0, up / 3.6)) * 0.65 + g_noise(vec2(along / 4.5 + 9.0, up / 1.5)) * 0.35;
	float aw = max(0.012, fwidth(broad));
	vec3 c = mix(base, base * vec3(0.76, 0.87, 0.80), smoothstep(0.56 - aw, 0.56 + aw, broad));
	c = mix(c, base * vec3(1.12, 1.08, 0.84), 1.0 - smoothstep(0.38 - aw, 0.38 + aw, broad));
	c *= mix(vec3(0.80, 0.90, 0.90), vec3(1.0), smoothstep(1.0, 9.0, up));
	c *= mix(vec3(1.0), vec3(1.07, 1.05, 0.94), smoothstep(16.0, 34.0, up));
	float lw = 0.04;
	float d = g_tuft(vec2(along, wp.y * 1.15) * 0.42, lw);
	float aa = max(fwidth(d), 0.003);
	float ink = (1.0 - smoothstep(-aa, aa, d)) * (1.0 - smoothstep(0.5, 1.2, aa / lw)) * (1.0 - smoothstep(45.0, 80.0, dist));
	return mix(c, base * vec3(0.60, 0.73, 0.62), ink * 0.8);
}

vec3 ground_paint(vec3 rgb, vec3 wp, float dist, vec3 gn) {
	float up_y = abs(gn.y);
	float green = smoothstep(0.015, 0.08, rgb.g - max(rgb.r, rgb.b) * 0.97);
	vec2 xz = wp.xz;
	float big = g_noise(xz / 21.0) * 0.6 + g_noise(xz / 7.0 + 17.0) * 0.4;
	float aw = max(0.01, fwidth(big));
	float dark = smoothstep(0.56 - aw, 0.56 + aw, big);
	float sunny = 1.0 - smoothstep(0.42 - aw, 0.42 + aw, big);
	float drift = g_noise(xz / 70.0 + 41.0);
	vec3 base = rgb * ground_tint * mix(0.94, 1.05, drift);
	vec3 painted = mix(base, base * vec3(0.74, 0.86, 0.76), dark * ground_var);
	painted = mix(painted, base * vec3(1.12, 1.08, 0.80), sunny * ground_var);
	float lw = 0.035;
	float d = g_tuft(xz, lw);
	float aa = max(fwidth(d), 0.003);
	float ink = (1.0 - smoothstep(-aa, aa, d)) * (1.0 - smoothstep(12.0, 26.0, dist));
	// A stroke thinner than its own pixel would only shimmer: fade it where it is that thin.
	ink *= 1.0 - smoothstep(0.5, 1.2, aa / lw);
	// The tufts are laid out flat in x and z, so on a steep face they stretch into long pale
	// shards (docs/MAP_AUDIT.md round 3, the Night Meadow): only on ground flat enough to stand on.
	ink *= smoothstep(0.72, 0.86, up_y);
	painted = mix(painted, base * vec3(0.62, 0.74, 0.60), ink * ground_marks);
	if (ground_marks > 0.0) {
		painted = ground_near(painted, base, xz, dist, up_y);
	}
	painted = mix(slope_paint(base, wp, gn, dist), painted, smoothstep(0.78, 0.90, up_y));
	return mix(rgb, painted, green);
}

// How flat the ground is here, from the triangle itself (screen derivatives), not the vertex
// normal: the RnL brushes carry smoothed normals that point up across a 60 degree bank.
vec3 ground_up(vec3 view_vertex, mat4 inv_view) {
	vec3 wp = (inv_view * vec4(view_vertex, 1.0)).xyz;
	vec3 gn = cross(dFdx(wp), dFdy(wp));
	return gn / max(length(gn), 1e-6);
}

float marking_hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

// Cellular: the distance to the nearest of one jittered point per cell.
float marking_cells(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float best = 8.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 g = vec3(float(x), float(y), float(z));
				vec3 o = vec3(marking_hash(i + g), marking_hash(i + g + 17.0), marking_hash(i + g + 41.0));
				best = min(best, length(g + o - f));
			}
		}
	}
	return best;
}

float marking_star(vec2 q, float r) {
	// A five point star of outer radius r, as a 0..1 coverage with a soft edge.
	float a = atan(q.x, q.y);
	float seg = 6.2831853 / 5.0;
	float k = cos(seg * 0.5) / cos(mod(a, seg) - seg * 0.5);
	float edge = mix(r * 0.45, r, pow(clamp(k, 0.0, 1.0), 6.0));
	return 1.0 - smoothstep(edge - 0.006, edge + 0.006, length(q));
}

float marking_mask(vec3 p) {
	if (marking == 1) {
		return 1.0 - smoothstep(0.27, 0.31, p.y);
	}
	if (marking == 2) {
		// Narrow between the eyes, wider down the nose, ending at its tip.
		float face = smoothstep(-0.70, -0.78, p.z);
		float half_w = mix(0.022, 0.05, smoothstep(1.62, 1.25, p.y));
		float stripe = 1.0 - smoothstep(half_w - 0.008, half_w + 0.004, abs(p.x));
		float band = smoothstep(1.17, 1.21, p.y) * (1.0 - smoothstep(1.66, 1.72, p.y));
		return face * stripe * band;
	}
	if (marking == 3) {
		float face = smoothstep(-0.66, -0.74, p.z);
		return face * marking_star(vec2(p.x, p.y - 1.63), 0.075);
	}
	if (marking == 4) {
		float rear = smoothstep(-0.12, 0.05, p.z) * smoothstep(0.62, 0.72, p.y) * step(p.y, 1.3);
		// Freckles, not blobs (P9 item 54): small dots, about 1.5 cm across with gaps between,
		// where they were 3-4 cm white patches that ran together.
		float spot = 1.0 - smoothstep(0.17, 0.22, marking_cells(p * 15.0));
		return rear * spot;
	}
	return 0.0;
}

void vertex() {
	v_world_shade = world_shade;
	model_normal = NORMAL;
	rest_pos = CUSTOM0.xyz;
	VERTEX += bounce_offset(VERTEX);
	hair_mid_view = (MODELVIEW_MATRIX * vec4(hair_center.xyz, 1.0)).xyz;
	ground_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = nearer(PROJECTION_MATRIX, PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)),
			IN_SHADOW_PASS ? 0.0 : place_in_line(UV));
}

void fragment() {
	if (own_face) {
		vec3 own = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		NORMAL = dot(own, VERTEX) > 0.0 ? -own : own;
	}
	// Never in the shadow map (P9 item 57): a faded pony still casts her whole shadow, and the
	// near-lens test read the LIGHT's depth there, so a faded body cast a checkerboard.
	// Not the ground (docs/MAP_AUDIT.md M7): a slope the lens rests against screen-doored
	// into a see-through hill face. The lens guard keeps it off the grass instead.
	if (!IN_SHADOW_PASS && ground_var <= 0.0) {
		dither_clip_near(FRAGCOORD.xy, -VERTEX.z);
		if (foliage) {
			dither_clip_by(FRAGCOORD.xy, smoothstep(3.0, 3.4, -VERTEX.z));
		}
		if (see_through.w > 0.5 && see_exempt < 0.5) {
			vec3 cam = CAMERA_POSITION_WORLD;
			vec3 seg = see_through.xyz - cam;
			float len2 = max(dot(seg, seg), 0.01);
			vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
			float t = dot(wp - cam, seg) / len2;
			// Only in front of her by more than half a body: what stands right at her stays.
			float stop = 1.0 - 0.5 / sqrt(len2);
			if (t > 0.0 && t < stop) {
				float r = length(wp - cam - seg * t);
				float tube = mix(0.45, 1.15, clamp(t, 0.0, 1.0));
				float keep = smoothstep(tube * 0.75, tube, r);
				keep = max(keep, smoothstep(stop - 0.12, stop, t));
				dither_clip_by(FRAGCOORD.xy, keep);
			}
		}
	}
	vec4 c = albedo;
	if (use_texture) {
		vec4 tc = texture(albedo_texture, UV * albedo_uv_scale);
		if (use_blend) {
			float bw = clamp((COLOR.r + COLOR.g + COLOR.b) / 3.0, 0.0, 1.0);
			if (blend_crisp) {
				bw = smoothstep(0.42, 0.58, bw);
				// No bare earth on a steep bank: the map has lone painted corners up the hills, and
				// each showed as a tan diamond hung on the green.
				bw *= smoothstep(0.80, 0.88, abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y));
			}
			tc = mix(tc, texture(blend_texture, UV * blend_uv_scale), bw);
		}
		if (mark_sides_only) {
			float side = smoothstep(0.35, 0.6, abs(normalize(model_normal).x));
			tc = mix(mark_coat, tc, side);
		}
		if (mouth_rect.z > mouth_rect.x && UV.x > mouth_rect.x && UV.x < mouth_rect.z
				&& UV.y > mouth_rect.y && UV.y < mouth_rect.w) {
			float mx = max(tc.r, max(tc.g, tc.b));
			float k = 1.0 - smoothstep(0.08, 0.14, distance(tc.rgb, mouth_paint));
			tc.rgb = mix(tc.rgb, mouth_color * (0.55 + 0.45 * mx / 0.72), k);
		}
		if (hue_remap.x >= 0.0) {
			vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
			vec4 P = mix(vec4(tc.bg, K.wz), vec4(tc.gb, K.xy), step(tc.b, tc.g));
			vec4 Q = mix(vec4(P.xyw, tc.r), vec4(tc.r, P.yzx), step(P.x, tc.r));
			float dd = Q.x - min(Q.w, Q.y);
			vec3 hsv = vec3(abs(Q.z + (Q.w - Q.y) / (6.0 * dd + 1e-10)), dd / (Q.x + 1e-10), Q.x);
			float dh = abs(fract(hsv.x - hue_remap.x + 0.5) - 0.5);
			float k = (1.0 - smoothstep(hue_remap.y * 0.8, hue_remap.y, dh)) * smoothstep(0.06, 0.14, hsv.y);
			vec3 to = vec3(hue_remap.z, clamp(hsv.y * hue_remap_sv.x, 0.0, 1.0), hsv.z * hue_remap_sv.y);
			vec3 rgb2 = to.z * mix(vec3(1.0), clamp(abs(fract(to.x + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0), to.y);
			tc.rgb = mix(tc.rgb, rgb2, k);
		}
		c *= tc;
	}
	// Cut hair cards and leaves through the engine's scissor with alpha to coverage, so under
	// MSAA their edges are smoothed rather than stair-stepped (Fable round 4: "slab manes
	// with serrated edges"). Surfaces with no cut pass at alpha 1.
#ifdef CUT_OUT
	ALPHA = alpha_scissor > 0.0 ? c.a : 1.0;
	ALPHA_SCISSOR_THRESHOLD = max(alpha_scissor, 0.001);
	ALPHA_ANTIALIASING_EDGE = alpha_scissor > 0.0 ? alpha_scissor * 0.85 : 0.0;
#endif
	if (marking > 0) {
		c.rgb = mix(c.rgb, marking_color.rgb, marking_mask(rest_pos));
	}
	if (ground_var > 0.0) {
		c.rgb = ground_paint(c.rgb, ground_pos, -VERTEX.z, ground_up(VERTEX, INV_VIEW_MATRIX));
	}
	vec3 rgb = c.rgb;
	if (use_ao) {
		// Squared: open wall stays white, the crease under an eave reads as one.
		float ao = texture(ao_texture, UV2).r;
		rgb *= mix(1.0, ao * ao, ao_strength);
	}
	if (!spectral) {
		float lum = dot(rgb, vec3(0.299, 0.587, 0.114));
		// Toward a slightly cool grey, not neutral: dread reads as damp, not as sepia.
		vec3 grey = vec3(lum) * vec3(0.96, 0.99, 1.02);
		rgb = mix(rgb, grey, clamp(dread, 0.0, 1.0) * 0.62);
	}
	if (!spectral && !keeps_color) {
		rgb = drained(rgb, ground_pos);
		if (snow_on > 0.001 && hair_shine <= 0.0) {
			rgb = snowed(rgb, ground_pos, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
		}
	}
	float lit_window = 0.0;
	if (use_windows && night_glow > 0.0) {
		lit_window = texture(window_mask, UV).r * clamp(night_glow, 0.0, 1.0);
		// Lamplight behind the glass: the pane itself turns warm, and it glows.
		rgb = mix(rgb, window_tint, lit_window * 0.9);
	}
	if (color_to < 50000.0) {
		float gone = smoothstep(color_to - 0.12, color_to + 0.12, ground_pos.y);
		rgb = mix(rgb, vec3(dot(rgb, vec3(0.299, 0.587, 0.114)) * 0.42 + 0.2) * vec3(0.98, 0.99, 1.02), gone);
	}
	ALBEDO = rgb;
	if (hair_center.w > 0.0) {
		NORMAL = normalize(mix(NORMAL, normalize(VERTEX - hair_mid_view), hair_center.w));
	}
	if (hair_shine > 0.0) {
		// THE SHOW'S MANE SHINE (Fable AAA round 2, #3: "the mane is one dark mass"): one crisp
		// lighter streak across the upper curve of the hair, a flat band, not a gloss.
		float up = NORMAL.y;
		float streak = smoothstep(0.40, 0.44, up) * (1.0 - smoothstep(0.64, 0.68, up));
		ALBEDO = mix(ALBEDO, min(ALBEDO * 1.4 + vec3(0.09), vec3(1.0)), streak * 0.8 * hair_shine);
	}
	if (water_line > -500.0) {
		float up = ground_pos.y - water_line;
		float lap = 0.028 + 0.012 * sin(TIME * 2.6 + (ground_pos.x + ground_pos.z) * 9.0);
		// Wet above the foam, in the water's own blue, so it reads on a white coat too.
		ALBEDO = mix(ALBEDO, ALBEDO * vec3(0.38, 0.68, 0.92), 0.85 * (1.0 - smoothstep(0.06, 0.24, up)));
		ALBEDO = mix(ALBEDO, vec3(0.94, 0.98, 1.0), 1.0 - smoothstep(lap, lap + 0.012, up));
	}
	EMISSION = emission * emission_energy * mix(vec3(1.0), ALBEDO * (0.12 + 0.55 * clamp(night_glow, 0.0, 1.0)), emission_pictured)
		+ window_tint * vec3(1.0, 0.9, 0.83) * lit_window * window_energy;
	ROUGHNESS = 1.0;
	// No sky reflection: the engine's default 0.5 specular laid a Fresnel sheen of the sky
	// round every silhouette, the glossy plastic look (Fable AAA round 2, #3).
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// SCREEN-SPACE SOFTENED STEPS (P9 item 57, "jagged toon bands" at 1440p): a fixed band
	// is a sub-pixel step on a surface seen at a slant, which MSAA cannot touch (it resolves
	// edges, not shading). Widening each step to at least one pixel's worth of its own
	// gradient (fwidth) keeps it crisp head-on and stops it stair-stepping at a slant.
	float bw = max(band_softness, fwidth(ndl) * 0.75);
	float lit = smoothstep(band_center - bw, band_center + bw, ndl);
	float falloff = 1.0;
	if (LIGHT_IS_DIRECTIONAL) {
		// ATTENUATION is the sun's (or the moon's) shadow term, stepped like N.L so a cast
		// shadow is a flat, the same flat as the shadow side of a body. It was ramped 0.2..0.8
		// while the ranch ran PCSS soft shadows, whose noisy penumbra a hard step turned to salt
		// and pepper (playtest 2026-10-24); the shadows are hard now (P8 S4), so there is no
		// noise to hide and the ramp only smeared every shadow edge.
		float aw = max(0.3, fwidth(ATTENUATION) * 0.6);
		lit = min(lit, mix(1.0, smoothstep(0.5 - aw, 0.5 + aw, ATTENUATION), cast_shadow));
		lit = min(lit, 1.0 - v_world_shade);
		SPECULAR_LIGHT += shade_air * (1.0 - lit);
	} else {
		// Omni and spot lights keep a soft distance falloff but still band the surface.
		falloff = ATTENUATION;
	}
	vec3 shade = mix(shadow_tint * shadow_fill, vec3(1.0), lit);
	DIFFUSE_LIGHT += LIGHT_COLOR * shade * falloff;
	if (rim_strength > 0.0) {
		float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		rim = smoothstep(1.0 - rim_width, 1.0 - rim_width + 0.04, rim) * lit;
		SPECULAR_LIGHT += LIGHT_COLOR * rim * rim_strength * falloff;
	}
}
