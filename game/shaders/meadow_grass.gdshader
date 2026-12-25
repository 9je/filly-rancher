// GRASS THAT STANDS (owner, 2026-12-25: "that's still 2d texture ... like 3d and subtle almost genshin impact like").
// world/meadow_grass.gd lays 8 m squares of short clumps round the lens; here each blade finds its own ground: the map
// (data/grass_map.webp.bytes, from scenes/test/bake_grass_map.gd) says how high the ground is under its root, what color
// it is painted there and whether grass grows at all. At the root a blade IS the ground's color, so it melts into it.
// The light is the toon light of the ground (toon.gdshader), asked at the blade: shadows fall over standing grass.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, specular_disabled, world_vertex_coords;
#include "res://shaders/gray.gdshaderinc"
global uniform float dread;
global uniform vec3 shade_air;
// Her chest, while the lens follows her (camera_rig.gd): the grass bends out of her way.
global uniform vec4 see_through;
uniform sampler2D paint : source_color, filter_linear, repeat_disable;
uniform sampler2D ground : filter_linear, repeat_disable;
// Above 0 where something low was put down on it since.
uniform sampler2D mown : filter_nearest, repeat_disable, hint_default_black;
uniform vec4 bounds;  // x, z, wide, deep
uniform float reach = 30.0;
uniform float tall = 0.18;
uniform vec3 shadow_tint : source_color = vec3(0.74, 0.78, 0.92);
uniform float shadow_fill = 0.48;
uniform float band_softness = 0.03;
varying vec3 color;
varying vec3 up_world;
varying vec3 at;

void vertex() {
	// UV: across the blade and up it. UV2: its root in the clump. COLOR.r: its own luck.
	vec3 root = (MODEL_MATRIX * vec4(UV2.x, 0.0, UV2.y, 1.0)).xyz;
	vec2 uv = (root.xz - bounds.xy) / bounds.zw;
	vec4 p = textureLod(paint, uv, 0.0);
	float y = textureLod(ground, uv, 0.0).r;
	vec2 px = vec2(1.0, 0.0) / bounds.zw;
	float yx = textureLod(ground, uv + px.xy, 0.0).r - textureLod(ground, uv - px.xy, 0.0).r;
	vec2 pz = vec2(0.0, 1.0) / bounds.zw;
	float yz = textureLod(ground, uv + pz, 0.0).r - textureLod(ground, uv - pz, 0.0).r;
	up_world = normalize(vec3(-yx, 2.0, -yz));
	float luck = fract(COLOR.r + INSTANCE_CUSTOM.x);
	float far = distance(CAMERA_POSITION_WORLD.xz, root.xz);
	float edge = reach * (0.30 + 0.70 * luck * luck);
	float h = smoothstep(0.55, 0.95, p.a) * (1.0 - smoothstep(edge - 3.0, edge, far));
	h *= 1.0 - step(0.002, textureLod(mown, uv, 0.0).r);
	h *= step(0.0, min(uv.x, uv.y)) * step(max(uv.x, uv.y), 1.0);
	vec3 off = VERTEX - (MODEL_MATRIX * vec4(UV2.x, 0.0, UV2.y, 1.0)).xyz;
	float t = UV.y;
	// Drifts of taller and shorter grass, and a slow breath of wind going over them.
	float drift = 0.5 + 0.95 * smoothstep(0.2, 0.85, gray_noise(root.xz / 1.9) * 0.7 + gray_noise(root.xz / 7.0) * 0.3);
	float gust = gray_noise(root.xz / 6.0 - vec2(TIME * 0.55, TIME * 0.22));
	vec2 wind = vec2(0.9, 0.4) * ((gust - 0.35) * 0.10 + 0.012 * sin(TIME * 2.3 + luck * 40.0 + root.x));
	off.y *= tall * drift * h;
	off.xz *= mix(0.6, 1.0, h) * step(0.02, h);
	off.xz += wind * t * t * h;
	if (see_through.w > 0.5) {
		vec2 from = root.xz - see_through.xz;
		float d = length(from);
		float push = (1.0 - smoothstep(0.25, 0.75, d)) * step(abs(see_through.y - y), 2.2);
		off.xz += from / max(d, 0.05) * push * 0.12 * t;
		off.y *= 1.0 - 0.55 * push;
	}
	VERTEX = vec3(root.x, y - 0.01, root.z) + off;
	at = VERTEX;
	color = p.rgb * mix(vec3(0.74, 0.86, 0.76), mix(vec3(1.05, 1.05, 0.98), vec3(1.22, 1.17, 0.92), luck), t);
	NORMAL = up_world;
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(up_world, 0.0)).xyz);
	vec3 rgb = color;
	float lum = dot(rgb, vec3(0.299, 0.587, 0.114));
	rgb = mix(rgb, vec3(lum) * vec3(0.96, 0.99, 1.02), clamp(dread, 0.0, 1.0) * 0.62);
	rgb = drained(rgb, at);
	if (snow_on > 0.001) {
		rgb = snowed(rgb, at, up_world.y);
	}
	ALBEDO = rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float lit = smoothstep(-band_softness, band_softness, dot(NORMAL, LIGHT));
	float falloff = 1.0;
	if (LIGHT_IS_DIRECTIONAL) {
		float aw = max(0.3, fwidth(ATTENUATION) * 0.6);
		lit = min(lit, smoothstep(0.5 - aw, 0.5 + aw, ATTENUATION));
		SPECULAR_LIGHT += shade_air * (1.0 - lit);
	} else {
		falloff = ATTENUATION;
	}
	DIFFUSE_LIGHT += LIGHT_COLOR * mix(shadow_tint * shadow_fill, vec3(1.0), lit) * falloff;
}
