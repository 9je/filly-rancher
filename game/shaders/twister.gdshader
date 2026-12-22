shader_type spatial;
// LIGHTNING DUST'S TWISTER (char_games/lightningdust.gd): a cartoon funnel, three flat tones wound
// round it in ribbons, ragged gaps at the top, a slow wobble that grows with height.
render_mode blend_mix, unshaded, cull_disabled, depth_draw_opaque, shadows_disabled;

uniform vec4 light : source_color = vec4(0.93, 0.97, 1.0, 1.0);
uniform vec4 mid : source_color = vec4(0.62, 0.76, 0.88, 1.0);
uniform vec4 dark : source_color = vec4(0.36, 0.47, 0.66, 1.0);
uniform vec4 spark : source_color = vec4(1.0, 0.86, 0.3, 1.0);
/** 0 to 1: how far it is wound up. Faster, denser, with gold in it at the end. */
uniform float power = 0.0;
uniform float spin = 0.0;
uniform float turns = 2.0;
uniform float see = 1.0;

void vertex() {
	float h = UV.y;
	float a = TIME * 1.7 - h * 4.0;
	VERTEX.x += sin(a) * h * h * 0.22;
	VERTEX.z += cos(a * 0.8) * h * h * 0.22;
}

void fragment() {
	float h = UV.y;
	// Ribbons climb as they go round.
	float w = UV.x * turns - h * 2.6 + spin;
	float saw = fract(w * 2.0 + sin(h * 9.0 + w * 3.0) * 0.06);
	vec3 c = saw < 0.42 ? mid.rgb : (saw < 0.62 ? dark.rgb : light.rgb);
	float gold = step(0.62, saw) * step(saw, 0.70) * step(0.35, power);
	c = mix(c, spark.rgb, gold);
	// Thin at first: whole ribbons are missing until it is wound up.
	float gap = fract(w * 2.0 + 0.31);
	float cover = mix(0.5, 1.02, power) - h * 0.18;
	float edge = smoothstep(cover, cover - 0.04, gap);
	ALBEDO = c;
	ALPHA = edge * mix(0.62, 0.9, power) * see * smoothstep(1.0, 0.9, h);
}
