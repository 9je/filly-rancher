// THE VALLEY GOES GRAY (world/gray_valley.gd, docs/REVEAL.md): each pony sent on the Steward's route
// takes a patch of its color with her. 0 is all there, 1 is all gone. In the valley only: the places
// far off it (the factory, the deep wood) keep theirs.
global uniform float color_gone;
// ONE GRAY PLACE, NOT PATCHES (owner 2026-12-24: "abruptly ... doesn't look seamless", "happening on patch of
// grey and reads weird"): it lies round Sunny Acres and reaches farther with each pony. x, z of its middle.
global uniform vec2 color_from;
const float GRAY_FAR = 250.0;
const float GRAY_SOFT = 26.0;

float gray_hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float gray_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(gray_hash(i), gray_hash(i + vec2(1.0, 0.0)), f.x),
		mix(gray_hash(i + vec2(0.0, 1.0)), gray_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 grayed(vec3 rgb, float k) {
	float lum = dot(rgb, vec3(0.299, 0.587, 0.114));
	return mix(rgb, vec3(lum * 0.72 + 0.10) * vec3(0.97, 0.99, 1.03), k);
}

// THE RING OF COLOR (world/rainboom_day.gd): x, z of its middle, how far it has got, how much of it there is. Inside it
// nothing is gray and everything is a little more so than it was; at its edge are the six colors themselves.
global uniform vec4 color_back;
const float RING_WIDE = 13.0;

vec3 bow_at(float t) {
	// Red outermost.
	vec3 c = mix(vec3(0.62, 0.36, 0.90), vec3(0.24, 0.60, 0.98), smoothstep(0.10, 0.20, t));
	c = mix(c, vec3(0.32, 0.80, 0.34), smoothstep(0.28, 0.36, t));
	c = mix(c, vec3(1.0, 0.88, 0.25), smoothstep(0.46, 0.54, t));
	c = mix(c, vec3(1.0, 0.54, 0.16), smoothstep(0.64, 0.72, t));
	return mix(c, vec3(0.94, 0.22, 0.24), smoothstep(0.80, 0.88, t));
}

vec3 drained(vec3 rgb, vec3 at) {
	if (color_gone <= 0.001 && color_back.w <= 0.001 || at.y < -60.0 || at.x > 500.0 || at.x < -700.0 || abs(at.z) > 700.0) {
		return rgb;
	}
	float in_ring = 0.0;
	float edge = 0.0;
	if (color_back.w > 0.001) {
		edge = (color_back.z - distance(at.xz, color_back.xy)) / RING_WIDE;
		in_ring = smoothstep(0.0, 0.5, edge) * color_back.w;
	}
	if (color_gone > 0.001) {
		float n = gray_noise(at.xz / 19.0) * 0.72 + gray_noise(at.xz / 5.0 + 7.0) * 0.28;
		float away = distance(at.xz, color_from) + (n - 0.5) * 22.0;
		rgb = grayed(rgb, smoothstep(color_gone * GRAY_FAR, color_gone * GRAY_FAR - GRAY_SOFT, away) * 0.94 * (1.0 - in_ring));
	}
	if (in_ring > 0.0) {
		rgb = max(mix(vec3(dot(rgb, vec3(0.299, 0.587, 0.114))), rgb, 1.0 + 0.38 * in_ring), vec3(0.0));
		if (edge < 1.0) {
			rgb = mix(rgb, bow_at(edge), 0.78 * color_back.w * smoothstep(0.0, 0.06, edge) * smoothstep(1.0, 0.86, edge));
		}
	}
	return rgb;
}

// A DAY OF SNOW IN THE VALLEY, made in Cloudsdale (world/snow_day.gd): it lies on whatever faces up, in
// patches first and then all over, thin at its edges, with the lavender the clouds have in their shade.
global uniform float snow_on;

vec3 snowed(vec3 rgb, vec3 at, float up) {
	if (at.y < -60.0 || abs(at.x) > 500.0 || abs(at.z) > 500.0) {
		return rgb;
	}
	float n = gray_noise(at.xz / 3.4) * 0.6 + gray_noise(at.xz / 0.9 + 3.0) * 0.28 + gray_noise(at.xz / 11.0 + 9.0) * 0.42;
	float lie = smoothstep(0.42, 0.62, up) * smoothstep(1.02 - snow_on * 1.12, 1.10 - snow_on * 1.12, n);
	float drift = gray_noise(at.xz / 6.0 + 40.0);
	vec3 white = mix(vec3(0.53, 0.57, 0.76), vec3(0.67, 0.69, 0.80), smoothstep(0.2, 0.8, drift));
	float spark = step(0.985, gray_hash(floor(at.xz * 14.0))) * 0.16;
	return mix(rgb, white + spark, lie * 0.96);
}
