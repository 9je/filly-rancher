// CLOUD YOU CAN STAND ON (world/cloud_feel.gd, docs/AREA_CLOUDSDALE.md). Thick and soft: a lit side a
// little under white (a white coat has to read against it), a lavender shade that is never gray, a soft
// band between the two, lavender in every crease (vertex color r, from tools/blender_props/props_cloud.py),
// light coming a little way through at the edges. Where a hoof lands it gives: `dents`, set every frame.
shader_type spatial;
render_mode cull_back, depth_draw_opaque, specular_disabled;
#include "res://shaders/dither.gdshaderinc"

global uniform vec4 see_through;

// What it carries: white, rain blue, snow's ice, thunder's dark violet. a: how much of it.
instance uniform vec4 load : source_color = vec4(1.0, 1.0, 1.0, 0.0);
// Its own push and wobble: along xyz it is squashed by w (loose ones; world space).
instance uniform vec4 squash = vec4(0.0, 1.0, 0.0, 0.0);
// 0 there, 1 gone (a cloud that has been burst or used).
instance uniform float gone = 0.0;
instance uniform float glow = 0.0;

uniform vec3 lit_color : source_color = vec3(0.80, 0.815, 0.90);
uniform vec3 warm : source_color = vec3(0.875, 0.82, 0.835);
uniform vec3 shade_color : source_color = vec3(0.60, 0.61, 0.86);
uniform vec3 deep_color : source_color = vec3(0.50, 0.485, 0.75);
// xyz where, w how deep (m).
uniform vec4 dents[10];
// How wide each.
uniform float wide[10];
// A way down through it (the hatch by the Rainbow Room): xyz, radius.
uniform vec4 hole = vec4(0.0, 0.0, 0.0, -1.0);
varying vec3 at;
varying float crease;
varying float high;

float hash1(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash1(i), hash1(i + vec3(1, 0, 0)), f.x), mix(hash1(i + vec3(0, 1, 0)), hash1(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash1(i + vec3(0, 0, 1)), hash1(i + vec3(1, 0, 1)), f.x), mix(hash1(i + vec3(0, 1, 1)), hash1(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// Round heaps, side by side: xy which way the skin leans here, z how near a crease (1 in it).
vec3 heaps(vec2 p) {
	vec2 c = floor(p);
	float sum = 0.0;
	float top = 0.0;
	vec2 lean = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 q = c + vec2(float(i), float(j));
			vec2 d = p - q - 0.5 - 0.36 * vec2(hash1(vec3(q, 1.0)) * 2.0 - 1.0, hash1(vec3(q, 7.0)) * 2.0 - 1.0);
			float w = exp(-7.0 * dot(d, d));
			sum += w;
			top = max(top, w);
			lean += d * w;
		}
	}
	return vec3(lean / max(sum, 0.001), smoothstep(0.5, 0.0, top / max(sum, 0.001) - 0.42) * smoothstep(0.55, 0.15, top));
}

void vertex() {
	crease = COLOR.r;
	high = COLOR.g;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 mid = MODEL_MATRIX[3].xyz;
	vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (squash.w != 0.0) {
		vec3 d = w - mid;
		float a = dot(d, squash.xyz);
		w = mid + (d - squash.xyz * a) * (1.0 + squash.w * 0.45) + squash.xyz * a * (1.0 - squash.w);
	}
	// It breathes.
	w += n * 0.035 * sin(TIME * 1.1 + w.x * 0.7 + w.z * 0.9);
	float up = smoothstep(0.15, 0.7, n.y);
	vec2 slope = vec2(0.0);
	for (int i = 0; i < 10; i++) {
		if (dents[i].w != 0.0) {
			vec2 to = w.xz - dents[i].xz;
			float r = length(to) / wide[i];
			float near = 1.0 - smoothstep(0.8, 2.2, abs(w.y - dents[i].y));
			if (r < 2.2 && near > 0.0) {
				// A dish with a raised lip.
				float dish = exp(-r * r * 2.6);
				float lip = 0.30 * exp(-(r - 1.25) * (r - 1.25) * 9.0);
				float k = dents[i].w * up * near;
				w.y += (lip - dish) * k;
				float dd = (5.2 * r * dish - 5.4 * (r - 1.25) * exp(-(r - 1.25) * (r - 1.25) * 9.0)) * k / wide[i];
				slope += to / max(length(to), 0.001) * dd;
			}
		}
	}
	n = normalize(n - vec3(slope.x, 0.0, slope.y));
	w = mix(w, mid, gone);
	at = w;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(n, 0.0)).xyz * vec3(dot(MODEL_MATRIX[0], MODEL_MATRIX[0]), dot(MODEL_MATRIX[1], MODEL_MATRIX[1]), dot(MODEL_MATRIX[2], MODEL_MATRIX[2])));
}

void fragment() {
	// It widens on its way down, so from over it there is only the way down.
	if (distance(at.xz, hole.xz) < hole.w + max(0.0, hole.y - at.y) * 0.4 * step(0.0, hole.w) && at.y < hole.y + 0.6) {
		discard;
	}
	if (!IN_SHADOW_PASS) {
		dither_clip_near(FRAGCOORD.xy, -VERTEX.z);
		if (see_through.w > 0.5) {
			// Between her and the lens, and higher than her hooves: seen through.
			vec3 cam = CAMERA_POSITION_WORLD;
			vec3 seg = see_through.xyz - cam;
			float len2 = max(dot(seg, seg), 0.01);
			float t = dot(at - cam, seg) / len2;
			float stop = 1.0 - 0.6 / sqrt(len2);
			if (t > 0.0 && t < stop) {
				float r = length(at - cam - seg * t);
				float tube = mix(0.45, 1.15, clamp(t, 0.0, 1.0));
				float keep = smoothstep(tube * 0.75, tube, r);
				keep = max(keep, smoothstep(stop - 0.12, stop, t));
				dither_clip_by(FRAGCOORD.xy, keep);
			}
		}
	}
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// Painted: broad soft patches, no two square metres quite alike, and no grain.
	float top = smoothstep(0.55, 0.9, n.y);
	vec3 big = heaps(at.xz * 0.30 + 0.3 * noise3(at * 0.5));
	vec3 fine = heaps(at.xz * 0.78 + 3.7 + 0.25 * noise3(at * 1.1));
	float far = smoothstep(60.0, 16.0, -VERTEX.z);
	n = normalize(n + vec3(big.x, 0.0, big.y) * 0.42 * top + vec3(fine.x, 0.0, fine.y) * 0.24 * top * far);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float patchy = noise3(at * 0.23) * 0.65 + noise3(at * 0.71 + 9.0) * 0.35;
	vec3 lit = mix(lit_color, warm, smoothstep(0.42, 0.66, patchy) * 0.7);
	float k = smoothstep(0.92, 0.45, crease);
	lit = mix(lit, shade_color * 1.12, k * 0.75);
	lit = mix(lit, shade_color * 1.22, top * (big.z * big.z * 0.42 + fine.z * fine.z * 0.22 * far));
	// Its underside, whatever the sun does.
	lit = mix(lit, shade_color, smoothstep(0.05, -0.75, n.y) * 0.8);
	vec3 c = lit * mix(vec3(1.0), load.rgb, load.a);
	ALBEDO = c;
	// Light through the thin of it.
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * (vec3(0.03, 0.035, 0.06) + rim * vec3(0.10, 0.10, 0.12) + glow * vec3(1.3, 1.2, 1.7));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// Two broad steps and a soft run between: round, not faceted, still drawn.
	float lit = smoothstep(-0.22, 0.16, ndl) * 0.50 + smoothstep(0.20, 0.80, ndl) * 0.50;
	float falloff = ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		falloff = 1.0;
		lit = min(lit, mix(0.30, 1.0, smoothstep(0.2, 0.8, ATTENUATION)));
	}
	vec3 shade = mix(shade_color * shade_color * 1.05, vec3(1.0), lit);
	DIFFUSE_LIGHT += LIGHT_COLOR * shade * falloff;
}
