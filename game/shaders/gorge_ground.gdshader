// GHASTLY GORGE'S GROUND (world/ghastly_gorge.gd): an olive floor with a worn way down its middle, slate in
// upright slabs where it is steep, the rim's yellow-green on top. COLOR: r the worn way, g grass, b wet, a where it rises to the wall.
shader_type spatial;
render_mode cull_back, depth_draw_opaque, specular_disabled;
#include "res://shaders/gray.gdshaderinc"
global uniform float dread;
global uniform vec3 shade_air;
uniform vec3 floor_a : source_color = vec3(0.560, 0.540, 0.330);
uniform vec3 floor_b : source_color = vec3(0.480, 0.480, 0.300);
uniform vec3 way : source_color = vec3(0.700, 0.660, 0.470);
uniform vec3 grass_a : source_color = vec3(0.590, 0.640, 0.220);
uniform vec3 grass_b : source_color = vec3(0.480, 0.570, 0.200);
uniform vec3 slate : source_color = vec3(0.385, 0.425, 0.480);
uniform vec3 slate_d : source_color = vec3(0.215, 0.240, 0.290);
uniform vec3 wet : source_color = vec3(0.350, 0.420, 0.360);
varying vec3 wp;
varying vec3 gn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	gn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	float dist = length(CAMERA_POSITION_WORLD - wp);
	float px = max(fwidth(p.x) + fwidth(p.y), 0.001);
	float n1 = gray_noise(p * 0.22) * 0.65 + gray_noise(p * 0.71 + 5.0) * 0.35;
	float n2 = gray_noise(p * 0.93 + 11.0) * 0.6 + gray_noise(p * 2.7 + 3.0) * 0.4;
	vec3 c = mix(floor_a, floor_b, smoothstep(0.50 - px, 0.52 + px, n1));
	c = mix(c, way, smoothstep(0.50, 0.54 + px, COLOR.r + (n2 - 0.5) * 0.35));
	// Flags of slate that show through it, each its own gray.
	vec2 id = floor(p * 0.45);
	vec2 best = id;
	float near = 9.0;
	float next = 9.0;
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 q = id + vec2(float(i), float(j));
			float d = distance(q + 0.15 + 0.7 * vec2(gray_hash(q), gray_hash(q + 17.0)), p * 0.45);
			if (d < near) {
				next = near;
				near = d;
				best = q;
			} else {
				next = min(next, d);
			}
		}
	}
	float flag = step(0.72, gray_hash(best + 5.0)) * smoothstep(0.06, 0.06 + px * 0.6, next - near);
	c = mix(c, mix(slate, floor_a, 0.45), flag * 0.75 * (1.0 - COLOR.g));
	// Pebbles by the lens.
	vec2 pid = floor(p * 2.2);
	vec2 pq = fract(p * 2.2) - vec2(0.25 + 0.5 * gray_hash(pid + 3.0), 0.25 + 0.5 * gray_hash(pid + 7.0));
	float peb = (1.0 - smoothstep(0.07, 0.07 + px * 2.2, length(pq * vec2(1.0, 1.4)))) * step(0.80, gray_hash(pid)) * (1.0 - smoothstep(14.0, 30.0, dist));
	c = mix(c, slate * 1.25, peb * 0.8 * (1.0 - COLOR.g));
	c = mix(c, wet, smoothstep(0.4, 0.5 + px, COLOR.b + (n2 - 0.5) * 0.3));
	vec3 gr = mix(grass_a, grass_b, smoothstep(0.50 - px, 0.53 + px, n1));
	c = mix(c, gr, smoothstep(0.50, 0.55 + px, COLOR.g + (n2 - 0.5) * 0.45));
	// Slate, where it stands up (the slabs themselves are models before it).
	float up = clamp(normalize(gn).y, 0.0, 1.0);
	float band = gray_noise(vec2(wp.y * 0.55 + n1 * 1.3, 4.0));
	vec3 r = mix(slate_d, slate, 0.35 + 0.4 * smoothstep(0.48, 0.52 + fwidth(wp.y) * 0.6, band));
	c = mix(r, c, smoothstep(0.76, 0.83, up + (n2 - 0.5) * 0.10) * (1.0 - smoothstep(0.25, 0.35, COLOR.a)));
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(lum) * vec3(0.96, 0.99, 1.02), clamp(dread, 0.0, 1.0) * 0.62);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
// toon.gdshader's light(), in what it does: one hard step, a cool shade.
uniform float band_center = 0.0;
uniform float band_softness = 0.04;
uniform vec3 shadow_tint : source_color = vec3(0.72, 0.74, 0.92);
uniform float shadow_fill = 0.34;
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float bw = max(band_softness, fwidth(ndl) * 0.75);
	float lit = smoothstep(band_center - bw, band_center + bw, ndl);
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
