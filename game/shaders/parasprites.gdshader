shader_type spatial;
// A THOUSAND PARASPRITES IN ONE DRAW (world/parasprites.gd). Everything they do is done here: hanging about what they
// eat, falling in behind the band, bobbing along the way it went, all on the beat. The game moves two numbers.
render_mode diffuse_toon, specular_disabled, cull_back;

/** The way the band has gone: x, y, z of a point every `step_m` metres, one row. */
uniform sampler2D trail : filter_nearest, repeat_enable, hint_default_black;
uniform float trail_n = 512.0;
uniform float step_m = 0.5;
/** Metres the band has marched, and what beat it is on. */
uniform float lead = 0.0;
uniform float beat = 0.0;
/** 0 in step, 1 all over the place. */
uniform float fray = 0.0;
/** 0 to 1: they have had enough and up they go. */
uniform float gone = 0.0;
/** On the march: where the one is whom the lens looks at (w 1), and nobody flies between the two. */
uniform vec4 you = vec4(0.0);
uniform sampler2D pal : source_color, filter_nearest;
uniform vec3 coats[6] : source_color;

varying flat vec3 coat;
varying float kind;

vec3 along(float m) {
	float i = max(m, 0.0) / step_m;
	float a = floor(i);
	vec3 p = texelFetch(trail, ivec2(int(mod(a, trail_n)), 0), 0).xyz;
	vec3 q = texelFetch(trail, ivec2(int(mod(a + 1.0, trail_n)), 0), 0).xyz;
	return mix(p, q, i - a);
}

void vertex() {
	// INSTANCE_CUSTOM: metres behind the band, side (-1 to 1), a number of its own (0 to 1), the metre at which it
	// joined (under 0: not yet, still eating).
	float lag = INSTANCE_CUSTOM.x;
	float own = INSTANCE_CUSTOM.z;
	float joined = INSTANCE_CUSTOM.w;
	float r1 = fract(own * 17.31);
	float r2 = fract(own * 53.77);
	kind = floor(COLOR.r * 3.0 + 0.5);
	coat = coats[int(own * 5.99)];
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	// Wings.
	float w = COLOR.g;
	v.y += w * abs(v.x) * sin(TIME * 42.0 + own * 40.0) * 0.8;
	// At table: round and round what it is eating, in little darts.
	vec3 home = MODEL_MATRIX[3].xyz;
	float t = TIME * (0.7 + r1) + own * 50.0;
	vec3 at = vec3(sin(t), sin(t * 1.7) * 0.5, cos(t * 1.1)) * (0.35 + 0.5 * r2);
	float yaw = t * 1.3;
	float hop = 0.0;
	if (joined >= 0.0) {
		// In line: up on the beat, every second one on the other hoof.
		float m = lead - lag;
		vec3 p = along(m);
		vec3 d = along(m + 1.0) - p;
		d.y = 0.0;
		vec2 f = length(d) > 0.05 ? normalize(d.xz) : vec2(0.0, 1.0);
		float s = INSTANCE_CUSTOM.y * (1.0 + fray * 2.5);
		hop = abs(sin((beat + (own > 0.5 ? 0.0 : 1.0) * fray) * PI));
		vec3 q = p + vec3(f.y, 0.0, -f.x) * s + vec3(0.0, 0.35 + r1 * 1.1 + hop * 0.42, 0.0);
		q += vec3(sin(t * 2.0), sin(t * 3.1), cos(t * 2.3)) * fray * 1.3;
		float k = smoothstep(0.0, 6.0 + lag * 0.35, lead - joined);
		at = mix(at, q - home, k) + vec3(0.0, sin(k * PI) * 1.6, 0.0);
		yaw = mix(yaw, atan(f.x, f.y) + sin(beat * PI) * 0.25, step(0.5, k));
	}
	at += vec3((r1 - 0.5) * 26.0, 14.0 + 12.0 * r2, (r2 - 0.5) * 26.0) * gone * gone;
	float squash = 1.0 - 0.2 * (1.0 - hop) * step(0.0, joined);
	v *= vec3(2.0 - squash, squash, 2.0 - squash) * (0.85 + 0.4 * r2) * (1.0 - smoothstep(0.85, 1.0, gone));
	// Nobody sits on the lens.
	vec3 mid = home + at;
	vec3 eye = CAMERA_POSITION_WORLD;
	v *= smoothstep(0.7, 2.1, distance(mid, eye));
	if (you.w > 0.5) {
		vec3 ray = you.xyz - eye;
		float far = clamp(dot(mid - eye, ray) / max(dot(ray, ray), 0.01), 0.0, 0.92);
		v *= smoothstep(0.55, 1.15, distance(mid, eye + ray * far));
	}
	float c = cos(yaw);
	float z = sin(yaw);
	mat3 turn = mat3(vec3(c, 0.0, -z), vec3(0.0, 1.0, 0.0), vec3(z, 0.0, c));
	// (No instance is turned or sized: its place is all there is in its matrix.)
	VERTEX = turn * v + at;
	NORMAL = turn * n;
}

void fragment() {
	vec3 c = texture(pal, UV).rgb;
	if (kind > 2.5) {
		c = coat * vec3(0.72, 0.68, 0.78);
	} else if (kind > 1.5) {
		c = mix(coat, vec3(1.0), 0.45);
	} else if (kind > 0.5) {
		c = coat;
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = c * 0.12;
}
