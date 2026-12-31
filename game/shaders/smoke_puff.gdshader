// THE DRAGON'S SMOKE (world/dragon_smoke.gd), as the show draws it ("Dragonshy"): a heap of round dark puffs, flat, a paler line
// round the edge of each and a paler curl in it. Drawn solid: nothing to sort. One draw call for all of a cloud; no two curls alike.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

uniform vec3 body : source_color = vec3(0.235, 0.235, 0.250);
uniform vec3 curl : source_color = vec3(0.40, 0.42, 0.45);
uniform vec3 far_away : source_color = vec3(0.47, 0.56, 0.60);
// Metres from the lens to where it is only haze.
uniform float haze_from = 120.0;
uniform float haze_to = 420.0;
uniform float turns = 2.1;

varying flat float seed;

void vertex() {
	seed = fract(float(INSTANCE_ID) * 0.61803);
}

void fragment() {
	// Where on the puff, as you see it: the middle is 0, 0 and its edge 1.
	vec2 p = NORMAL.xy;
	float r = length(p);
	vec2 q = p * vec2(1.0, 1.1) - 0.34 * vec2(cos(seed * TAU), sin(seed * TAU) + 0.2);
	float a = atan(q.y, q.x) * (seed > 0.5 ? 1.0 : -1.0) + seed * TAU;
	float d = length(q);
	// A line that winds in: thin where it ends.
	float wind = fract(d * turns * 1.5 - a / TAU);
	float w = clamp(fwidth(d) * turns * 1.6, 0.01, 0.2);
	float line = (1.0 - smoothstep(0.075, 0.075 + w, abs(wind - 0.5))) * step(0.06, d) * (1.0 - step(0.46, d));
	float edge = smoothstep(0.90, 0.95, r) * step(0.0, p.y + 0.55);
	vec3 c = mix(body * (0.90 + 0.16 * smoothstep(-0.8, 0.9, p.y)), curl, max(line * 0.55 * step(0.45, fract(seed * 7.3)), edge * 0.6));
	ALBEDO = mix(c, far_away, smoothstep(haze_from, haze_to, -VERTEX.z) * 0.75);
}
