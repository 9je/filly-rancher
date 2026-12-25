// THE SIDE OF THE CRUSADERS' TENT (world/crusader_camp.gd), and a lit window at night (world/night_small.gd): cloth with light on
// it, and up to four shadows out of assets/textures/tale_shadows.png (8 by 7 of them; tools/tale_shadows.py).
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;
uniform sampler2D shadows : filter_linear_mipmap, repeat_disable;
uniform vec2 size = vec2(3.1, 2.1);
// Which, where its middle is (0 to 1 across), its foot (0 to 1 up), how tall (1: the whole sheet). Under 0 none.
uniform vec4 pic_a = vec4(-1.0);
uniform vec4 pic_b = vec4(-1.0);
uniform vec4 pic_c = vec4(-1.0);
uniform vec4 pic_d = vec4(-1.0);
// How much of each is there; under 0 it faces the other way.
uniform vec4 show = vec4(0.0);
uniform vec3 cloth : source_color = vec3(0.165, 0.416, 0.361);
uniform vec3 light : source_color = vec3(1.0, 0.72, 0.36);
// How strong the light is, and how much it jumps.
uniform float lit = 0.0;
uniform float jumps = 1.0;
// The first of them goes thin and gray.
uniform float fades = 0.0;

float ink(vec4 p, float on, vec2 uv, float soft) {
	if (p.x < 0.0 || abs(on) < 0.01) {
		return 0.0;
	}
	float k = abs(on);
	// It comes up from the foot, larger than it will be.
	float h = p.w * mix(1.25, 1.0, k);
	vec2 q = vec2((uv.x - p.y) * size.x / size.y / h * sign(on) + 0.5, 1.0 - (uv.y - p.z) / h);
	if (q.x < 0.02 || q.x > 0.98 || q.y < 0.02 || q.y > 0.98) {
		return 0.0;
	}
	vec2 c = vec2(mod(p.x, 8.0), floor(p.x / 8.0));
	return smoothstep(0.5 - soft, 0.5 + soft, textureLod(shadows, (c + q) / vec2(8.0, 7.0), 1.0).r) * smoothstep(0.0, 0.8, k);
}

void fragment() {
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	float t = TIME * jumps;
	float beat = 0.9 + 0.06 * sin(t * 9.0) + 0.04 * sin(t * 23.0 + 1.3);
	// The shadows lean as the flame does, more at the top.
	vec2 w = uv + vec2(0.012 * sin(t * 5.3) * uv.y + 0.004 * sin(t * 17.0 + uv.y * 9.0), 0.0);
	float soft = 0.16;
	float dark = max(max(ink(pic_a, show.x, w, soft) * (1.0 - 0.72 * fades), ink(pic_b, show.y, w, soft)), max(ink(pic_c, show.z, w, soft), ink(pic_d, show.w, w, soft)));
	vec2 m = (uv - vec2(0.5, 0.36)) * vec2(1.0, 0.9);
	float pool = smoothstep(0.72, 0.05, length(m));
	float weave = 0.97 + 0.03 * sin(UV.x * 420.0) * sin(UV.y * 300.0);
	float seam = 1.0 - 0.18 * smoothstep(0.006, 0.0, abs(fract(uv.x * 3.0) - 0.5) / 3.0);
	vec3 base = cloth * 0.16;
	vec3 shine = mix(cloth * 1.15, light, 0.66) * (0.24 + 0.92 * pool) * beat;
	vec3 c = mix(base, shine, lit) * weave * seam;
	ALBEDO = mix(c, base * 0.7, dark * 0.95 * smoothstep(0.0, 0.25, lit));
}
