// THE AIR GOING BY (world/rainboom_play.gd): streaks and shreds of cloud in one mesh that never moves; the shader takes each
// of them back past the lens, `run` metres so far, and round to the front again. The way is the model's -z.
// VERTEX is where each one's middle is, UV its corner (0 to 1), UV2 half its width and half its length.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float run = 0.0;
uniform float deep = 220.0;
uniform float behind = 14.0;
// Streaks grow with speed.
uniform float stretch = 1.0;
uniform float shown : hint_range(0.0, 1.0) = 1.0;
uniform vec3 light : source_color = vec3(1.0);
varying float v_puff;
varying float v_fade;
varying float v_id;

float h(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec3 at = VERTEX;
	at.z = behind - deep + mod(at.z + run, deep);
	vec2 k = UV * 2.0 - 1.0;
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	v_puff = step(0.4, UV2.x / max(UV2.y, 0.001));
	v_id = h(VERTEX.xy);
	vec3 to = at - cam;
	float d = length(to);
	if (v_puff > 0.5) {
		vec3 right = normalize(cross(to, vec3(0.0, 1.0, 0.0)));
		vec3 up = normalize(cross(right, to));
		at += right * k.x * UV2.x + up * k.y * UV2.y;
	} else {
		vec3 side = normalize(cross(vec3(0.0, 0.0, 1.0), to));
		at += side * k.x * UV2.x + vec3(0.0, 0.0, k.y * UV2.y * stretch);
	}
	// Out of nothing far ahead, and gone before it is in your eye.
	v_fade = smoothstep(deep - behind, deep * 0.55, -at.z) * smoothstep(mix(2.0, 7.0, v_puff), mix(6.0, 22.0, v_puff), d);
	VERTEX = at;
}

void fragment() {
	vec2 k = UV * 2.0 - 1.0;
	float a;
	vec3 c = vec3(1.0);
	if (v_puff > 0.5) {
		float r = length(k);
		float m = n(UV * 4.0 + v_id * 31.0) * 0.6 + n(UV * 9.0 + v_id * 17.0) * 0.4;
		a = smoothstep(1.0, 0.25, r + (m - 0.5) * 0.9) * 0.62;
		// Lavender under, as every cloud of theirs is.
		c = mix(vec3(0.80, 0.80, 0.95), vec3(1.0), smoothstep(0.75, 0.2, UV.y + (m - 0.5) * 0.4));
	} else {
		a = (1.0 - k.x * k.x) * (1.0 - k.y * k.y) * 0.55;
	}
	ALBEDO = c * light;
	ALPHA = a * v_fade * shown;
}
