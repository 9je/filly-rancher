// THE URSA (world/ursa_bear.gd): the night sky in the shape of a bear. Drawn SOLID: she looks see-through because
// what you see in her is a sky far behind her (the stars go by where you look, not by where she stands), with a
// soft rim where it bends round. Nothing to sort, no screen to read.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

uniform vec3 low : source_color = vec3(0.50, 0.33, 0.86);
uniform vec3 mid : source_color = vec3(0.25, 0.23, 0.70);
uniform vec3 high : source_color = vec3(0.13, 0.15, 0.50);
uniform vec3 rim_color : source_color = vec3(0.68, 0.74, 1.0);
uniform vec3 star_color : source_color = vec3(1.0, 0.97, 0.84);
uniform float rim = 0.75;
// How bright the stars in her are; how many to the turn of the sky (more the farther off she is seen).
uniform float shine = 1.7;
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

// Round stars and the glint of a cross, one to a square of the sky at most.
float sky(vec2 at, float seed, float few, float big, float w) {
	vec2 c = floor(at);
	float h = hash(c + seed);
	if (h < few) {
		return 0.0;
	}
	vec2 p = fract(at) - 0.5 - (vec2(hash(c + seed + 7.1), hash(c + seed + 3.7)) - 0.5) * 0.55;
	float r = big * (0.55 + 0.45 * hash(c + seed + 1.3));
	float d = length(p);
	float s = 1.0 - smoothstep(max(r - w, 0.0), r + w, d);
	float ray = (1.0 - smoothstep(0.0, r * 3.2, abs(p.x))) * (1.0 - smoothstep(0.0, r * 0.5 + w, abs(p.y)));
	ray += (1.0 - smoothstep(0.0, r * 3.2, abs(p.y))) * (1.0 - smoothstep(0.0, r * 0.5 + w, abs(p.x)));
	float wink = 0.72 + 0.28 * sin(TIME * (1.0 + 2.2 * h) + h * 60.0);
	return (s + ray * 0.6) * wink;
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
	vec3 body = mix(mix(low, mid, smoothstep(0.02, 0.45, up)), high, smoothstep(0.42, 0.95, up));
	// A milky way through her, very soft.
	float way = sin(at.x * 0.35 + at.y * 0.62 + sin(at.y * 0.27) * 1.4);
	body += vec3(0.10, 0.07, 0.17) * smoothstep(0.35, 1.0, way);
	body *= 0.66 + 0.34 * COLOR.r;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	float stars = sky(at, 0.0, 0.62, 0.10, w) + 0.75 * sky(at * 2.3 + 11.0, 19.0, 0.55, 0.10, w * 2.3);
	body = mix(body, rim_color, edge * rim);
	body *= 1.0 - 0.34 * dim;
	ALBEDO = body + star_color * stars * shine * (1.0 - 0.55 * dim) * (1.0 - edge * 0.7);
	if (here < 0.999) {
		float n = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (n > here && stars < 0.35) {
			discard;
		}
	}
}
