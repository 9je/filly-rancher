// THE URSAS (world/ursa_bear.gd), as the show draws them ("Boast Busters"): a night sky you can nearly see through, in the
// shape of a bear, and a glowing line all round it and in every fold. Drawn SOLID: what you see in her is a sky far
// behind her (the stars go by where you look, not by where she stands). Nothing to sort, no screen to read.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

uniform vec3 low : source_color = vec3(0.10, 0.18, 0.42);
uniform vec3 mid : source_color = vec3(0.15, 0.30, 0.74);
uniform vec3 high : source_color = vec3(0.20, 0.40, 0.90);
uniform vec3 rim_color : source_color = vec3(0.32, 0.68, 1.0);
uniform vec3 star_color : source_color = vec3(0.72, 0.88, 1.0);
uniform float rim = 1.0;
// How bright the stars in her are; how many to the turn of the sky (more the farther off she is seen).
uniform float shine = 1.0;
uniform float grain = 62.0;
// Falling asleep, she dims.
uniform float dim : hint_range(0.0, 1.0) = 0.0;
// 0 not there, 1 all of her: her stars come first.
uniform float here : hint_range(0.0, 1.0) = 1.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Small soft round stars, one to a square of the sky at most.
float sky(vec2 at, float seed, float few, float big, float w) {
	vec2 c = floor(at);
	float h = hash(c + seed);
	if (h < few) {
		return 0.0;
	}
	vec2 p = fract(at) - 0.5 - (vec2(hash(c + seed + 7.1), hash(c + seed + 3.7)) - 0.5) * 0.7;
	float r = big * (0.45 + 0.55 * hash(c + seed + 1.3));
	float wink = 0.65 + 0.35 * sin(TIME * (0.8 + 1.6 * h) + h * 60.0);
	return (1.0 - smoothstep(max(r * 0.4 - w, 0.0), r + w, length(p))) * wink;
}

void fragment() {
	vec3 d = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
	vec2 at = vec2(atan(d.z, d.x) / TAU, d.y * 0.5 / sqrt(max(1.0 - d.y * d.y, 0.09)) * 0.32) * grain;
	// How wide a dot of the screen is up there. (Asked for here and not in sky(), which leaves early: after that it is
	// garbage at the edge of every square, and drew dashes. And of the turn twice, half a turn apart: where the one
	// jumps from end to start the other does not.)
	float turn = atan(d.z, d.x) / TAU;
	float w = max(min(fwidth(turn), fwidth(fract(turn + 1.0))) * grain, fwidth(at.y));
	float up = COLOR.g;
	vec3 body = mix(mix(low, mid, smoothstep(0.0, 0.42, up)), high, smoothstep(0.42, 0.95, up));
	float away = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// The line, and the glow it throws inward; and in her folds, where one part of her meets another.
	float fold = smoothstep(0.62, 0.40, COLOR.r) * 0.55;
	float line = max(smoothstep(0.66, 0.80, away), fold);
	float glow = pow(away, 2.6) * 0.75;
	float stars = 0.6 * sky(at * 1.6, 0.0, 0.52, 0.10, w * 1.6) + 0.45 * sky(at * 3.1 + 11.0, 19.0, 0.50, 0.11, w * 3.1);
	body = mix(body, rim_color, clamp(max(line, glow) * rim, 0.0, 1.0));
	body *= 1.0 - 0.34 * dim;
	ALBEDO = (body + star_color * stars * shine * (1.0 - 0.55 * dim) * (1.0 - line)) * 1.12;
	if (here < 0.999) {
		float n = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (n > here && stars < 0.35) {
			discard;
		}
	}
}
