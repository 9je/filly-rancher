// The caves' crystal. A face's swatch says how light it is (props_caves.py); awake, it takes one of its
// room's two colors and holds a little light of its own, stepped, not smooth. Gray, it is dull glass.
shader_type spatial;
render_mode cull_back, depth_draw_opaque, specular_disabled;
#include "res://shaders/cave.gdshaderinc"
#include "res://shaders/bounce.gdshaderinc"
#include "res://shaders/dither.gdshaderinc"
#include "res://shaders/cave_light.gdshaderinc"
uniform sampler2D albedo_texture : source_color, filter_nearest;
// Its own color whatever room it is in (alpha 1), and its own waking (-1: by the list).
uniform vec4 own_hue : source_color = vec4(0.0);
uniform float own_wake = -1.0;
uniform float glow = 1.0;
// It asks for the light: a breath of its own color, over whatever has woken (cave_light.gd).
uniform float asks = 0.0;
varying vec3 at;
varying float pick;
varying float up;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	pick = hash3(MODEL_MATRIX[3].xyz * 3.0);
	up = VERTEX.y;
}
void fragment() {
	// Nothing big between her and the lens.
	dither_clip_by(FRAGCOORD.xy, dither_fade * smoothstep(0.8, 1.9, -VERTEX.z));
	vec3 t = texture(albedo_texture, UV).rgb;
	float tone = dot(t, vec3(0.3, 0.59, 0.11));
	float step_ = tone > 0.78 ? 1.0 : (tone > 0.52 ? 0.72 : 0.5);
	float along = at.x - cave_o.x;
	vec3 hue = pick < 0.6 ? room_mix(hue_a, along) : room_mix(hue_b, along);
	// Round the heart: every color there is, each where it lies.
	vec2 h = at.xz - cave_o.xz - vec2(164.0, 0.0);
	float a = atan(h.y, h.x) / 6.2832 + length(h) * 0.012 + at.y * 0.008 + pick * 0.10;
	vec3 all = clamp(abs(fract(a + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
	float hall = smoothstep(134.0, 142.0, along) * (1.0 - smoothstep(184.0, 188.0, along));
	hue = mix(hue, mix(vec3(1.0), all * all * (3.0 - 2.0 * all), 0.74), hall);
	hue = mix(hue, own_hue.rgb, own_hue.a);
	vec2 k = own_wake >= 0.0 ? vec2(own_wake, 0.0) : woken(at);
	k.x = max(k.x, asks * (0.55 + 0.45 * step_));
	float e = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// A shine that slides over the faces as you go by.
	float shine = smoothstep(0.93, 0.95, abs(dot(normalize(reflect(-VIEW, NORMAL)), normalize(vec3(0.35, 0.75, 0.55)))));
	vec3 bright = tone > 0.78 ? mix(hue, vec3(1.0), mix(0.62, 0.34, hall)) : hue * (0.45 + step_ * 0.75);
	vec3 dull = vec3(0.50, 0.53, 0.60) * (0.35 + 0.55 * step_);
	ALBEDO = mix(dull, bright, k.x);
	EMISSION = (hue * (0.16 + 0.34 * step(0.5, e) * step_) * glow + vec3(0.35) * shine) * k.x + vec3(0.10) * shine + mix(hue, vec3(1.0), 0.4) * k.y * 0.9;
	ROUGHNESS = 1.0;
}
