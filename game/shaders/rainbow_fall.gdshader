// RAINBOW FALLS (world/cloudsdale.gd): six colors running over an edge like water, thick at the lip and
// breaking up into streaks before it is gone. UV.x across, UV.y metres down it; `tall` how long.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, shadows_disabled, unshaded;

uniform float tall = 30.0;
uniform float speed = 3.4;
// 0 dry, 1 running: how far down it has come.
uniform float flow = 1.0;
uniform vec3 light : source_color = vec3(1.0);
const vec3 COLORS[6] = vec3[](vec3(0.93, 0.22, 0.27), vec3(1.0, 0.50, 0.14), vec3(1.0, 0.85, 0.22),
	vec3(0.28, 0.76, 0.32), vec3(0.18, 0.54, 0.95), vec3(0.55, 0.30, 0.84));

float hash(float n) { return fract(sin(n * 91.345) * 47453.23); }

void fragment() {
	float w = UV.x + 0.012 * sin(UV.y * 0.7 - TIME * speed * 0.7);
	float k = clamp(w, 0.0, 0.9999) * 6.0;
	int i = int(k);
	vec3 c = mix(COLORS[i], COLORS[min(i + 1, 5)], smoothstep(0.80, 1.0, fract(k)) * 0.5);
	float lane = floor(UV.x * 46.0);
	float run = UV.y * 0.16 - TIME * speed * 0.16 * (0.8 + 0.4 * hash(lane)) + hash(lane) * 7.0;
	float streak = smoothstep(0.62, 0.9, fract(run)) * smoothstep(1.0, 0.9, fract(run));
	c = mix(c, vec3(1.0), streak * 0.32);
	c = mix(c, c * 0.86, smoothstep(0.35, 0.1, fract(run + 0.3)) * 0.5);
	float down = UV.y / tall;
	float edge = smoothstep(0.0, 0.03, UV.x) * smoothstep(1.0, 0.97, UV.x);
	float worn = mix(0.0, 1.15, smoothstep(0.35, 1.0, down));
	float a = step(worn, 0.02 + hash(lane + 3.0) * 0.55 + 0.6 * fract(run)) * step(0.5, edge);
	a *= 1.0 - smoothstep(0.86, 1.0, down);
	a *= step(down, flow * 1.02 - 0.02 * hash(lane + 9.0));
	if (a < 0.03) { discard; }
	ALBEDO = c * c * light * 1.05;
	ALPHA = a;
}
