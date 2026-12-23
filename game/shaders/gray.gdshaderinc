// THE VALLEY GOES GRAY (world/gray_valley.gd, docs/REVEAL.md): each pony sent on the Steward's route
// takes a patch of its color with her. 0 is all there, 1 is all gone. In the valley only: the places
// far off it (the factory, the deep wood) keep theirs.
global uniform float color_gone;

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

vec3 drained(vec3 rgb, vec3 at) {
	if (color_gone <= 0.001 || at.y < -60.0 || at.x > 500.0 || at.x < -700.0 || abs(at.z) > 700.0) {
		return rgb;
	}
	float n = gray_noise(at.xz / 19.0) * 0.72 + gray_noise(at.xz / 5.0 + 7.0) * 0.28;
	float front = mix(0.10, 0.96, color_gone);
	float k = smoothstep(front + 0.012, front - 0.012, n);
	// The edge of it, where the color is still being pulled out: a thin bright line.
	float edge = smoothstep(0.035, 0.0, abs(n - front - 0.02)) * (1.0 - k);
	rgb = mix(rgb, rgb * 1.25 + 0.05, edge * 0.6);
	return grayed(rgb, k * 0.94);
}
