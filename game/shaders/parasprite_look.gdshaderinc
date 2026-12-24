// WHAT A PARASPRITE LOOKS LIKE (world/parasprites.gd), from the show's own pictures of it ("Swarm of the Century"): a
// smooth ball, two great green eyes with no pupils and a cluster of glints, cheeks that come up over them, a small
// smile. Painted on by where on the ball a point is, so it is round however near. `o`: the point on it before
// anything moved it. `kind`: 0 the ball, 1 legs.

float ps_oval(vec2 p, vec2 r) {
	return (length(p / r) - 1.0) * min(r.x, r.y);
}

float ps_hex(vec2 p, float r) {
	p = abs(p);
	return max(p.x * 0.866 + p.y * 0.5, p.y) - r;
}

vec3 ps_paint(vec3 o, float kind, vec3 coat, float blink) {
	if (kind > 0.5) {
		return vec3(0.045, 0.045, 0.05);
	}
	vec3 d = normalize(o);
	// Darker on top, lighter below, as if the light came up from what it is about to eat.
	vec3 c = mix(min(coat * 1.12, vec3(1.0)), coat * 0.62, smoothstep(-0.35, 0.75, d.y));
	float w = max(fwidth(d.x) + fwidth(d.y), 0.004) * 0.8;
	if (d.z > 0.0) {
		vec3 face = c;
		vec2 e = vec2(abs(d.x) - 0.455, d.y - 0.27);
		if (blink < 0.5) {
			float out_ = ps_oval(e, vec2(0.435, 0.50));
			vec3 eye = mix(vec3(0.21, 0.88, 0.42), vec3(0.06, 0.78, 0.14), smoothstep(0.0, 0.42, length(e + vec2(0.0, 0.12))));
			// (The light is on the same side of both.)
			vec2 g = vec2(d.x > 0.0 ? e.x : -e.x, e.y);
			float lit = min(min(ps_hex(g - vec2(0.17, 0.10), 0.135), ps_hex(g - vec2(-0.05, 0.21), 0.068)),
				min(ps_hex(g - vec2(-0.16, 0.09), 0.058), ps_hex(g - vec2(0.0, -0.02), 0.062)));
			eye = mix(vec3(0.80, 1.0, 0.88), eye, smoothstep(-w, w, lit));
			c = mix(eye, c, smoothstep(-w, w, out_));
			c = mix(face, c, smoothstep(-w, w, ps_oval(vec2(abs(d.x) - 0.47, d.y + 0.52), vec2(0.60, 0.42))));
		} else {
			// Shut: a line bowed down, and three lashes.
			vec2 q = e + vec2(0.0, 0.08);
			float line = abs(ps_oval(q - vec2(0.0, 0.16), vec2(0.30, 0.26))) - 0.022;
			line = max(line, q.y - 0.04);
			c = mix(coat * coat * 0.35, c, smoothstep(-w, w, line));
		}
		vec2 m = vec2(d.x, d.y + 0.46);
		float smile = max(abs(ps_oval(m - vec2(0.0, 0.10), vec2(0.135, 0.125))) - 0.020, m.y - 0.09);
		c = mix(coat * coat * 0.12, c, smoothstep(-w, w, smile));
	}
	return c;
}

/** Its wings: gauze with a vein down the middle and a few off it. uv: out along it (0 to 1), across it (-1 to 1). */
vec4 ps_gauze(vec2 uv) {
	float w = max(fwidth(uv.y), 0.01);
	float vein = abs(uv.y) - 0.055 * (1.0 - uv.x * 0.7);
	vein = min(vein, max(abs(uv.y - (uv.x - 0.34) * 2.6) - 0.05, max(0.34 - uv.x, uv.x - 0.62)));
	vein = min(vein, max(abs(uv.y + (uv.x - 0.46) * 2.4) - 0.05, max(0.46 - uv.x, uv.x - 0.74)));
	vein = min(vein, max(abs(uv.y + (uv.x - 0.62) * 2.4) - 0.05, max(0.62 - uv.x, uv.x - 0.86)));
	float on = 1.0 - smoothstep(-w, w, vein);
	return vec4(mix(vec3(0.93, 1.0, 1.0), vec3(0.42, 0.74, 0.80), on), mix(0.60, 0.85, on));
}
