// THE COLOR IN THE RAINBOW FACTORY (world/rainbow_factory.gd): in the gutter's six lanes, down the
// chutes, up the six pipes over the Mayor's window, in the tanks. One flat hue with lighter bands
// that slide along it, the show's way to draw something pouring. It shines by itself.
//   kind 0 the gutter: a lane each .4 m of x; dark red at red_until, its own hue by hue_from.
//   kind 1 a chute: one color, sliding down x.   kind 2 a pipe: pulses that climb and go over.
//   kind 3 a tank: slow swirls and bubbles, darker at the foot.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

uniform int kind = 0;
uniform vec4 color : source_color = vec4(1.0, 0.2, 0.2, 1.0);
uniform vec4 blood : source_color = vec4(0.42, 0.02, 0.06, 1.0);
uniform vec4 lanes[6] : source_color;
uniform float lane_x = 0.0;
uniform float red_until = 0.0;
uniform float hue_from = 1.0;
uniform float glow = 1.0;
// 1 just after the press above it comes down.
uniform float gush = 0.0;
varying vec3 at;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 c = color.rgb;
	float band = 0.0;
	float shine = glow;
	if (kind == 0) {
		float lx = ((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).x - lane_x) / 0.4;
		int k = clamp(int(floor(lx)), 0, 5);
		float z = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).z;
		float mid = abs(fract(lx) - 0.5);
		float turned = smoothstep(red_until, hue_from, z + (noise(vec2(float(k) * 3.7, z * 0.5)) - 0.5) * 5.0 + float(k) * 0.6);
		c = mix(blood.rgb, lanes[k].rgb, turned);
		float n = noise(vec2(lx * 2.4 + float(k) * 9.0, z * 0.9 - TIME * 2.2));
		band = smoothstep(0.60, 0.64, n) * smoothstep(0.42, 0.3, mid);
		shine = mix(0.75, glow, turned);
	} else if (kind == 1) {
		float n = noise(vec2(at.z * 5.0, at.x * 1.3 - TIME * 3.4));
		band = smoothstep(0.58, 0.62, n);
		shine = glow * (1.0 + 0.5 * gush);
	} else if (kind == 2) {
		// How far along: up the +x side, over the top, down the other.
		float r = length(vec2(at.x, at.y - 8.6));
		float way = at.y < 8.6 ? (at.x > 0.0 ? at.y - 8.6 : 3.1416 * r + 8.6 - at.y) : atan(at.y - 8.6, at.x) * r;
		float p = fract((way - TIME * 4.0) / 5.0 + color.g * 0.6);
		band = smoothstep(0.0, 0.03, p) * (1.0 - smoothstep(0.30, 0.42, p));
		float edge = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		c *= mix(0.62, 1.0, smoothstep(0.35, 0.4, edge));
	} else {
		float a = atan(at.x, at.z);
		float n = noise(vec2(a * 3.0 + sin(at.y * 1.4 + TIME * 0.5) * 0.7, at.y * 1.1 - TIME * 0.35));
		band = smoothstep(0.60, 0.63, n) * 0.6;
		// Bubbles, rising in columns.
		vec2 g = vec2(a * 5.0, at.y * 2.2 - TIME * 0.9);
		vec2 id = floor(g);
		float d = length(fract(g) - 0.5 - (vec2(hash(id), hash(id + 5.0)) - 0.5) * 0.5);
		float rad = 0.08 + 0.16 * hash(id + 9.0);
		band = max(band, step(0.62, hash(id + 2.0)) * (smoothstep(rad + 0.03, rad, d) - 0.7 * smoothstep(rad - 0.03, rad - 0.06, d)));
		c *= mix(0.55, 1.1, smoothstep(0.6, 4.4, at.y));
		if (at.y > 4.42) {
			band = 0.75;
		}
	}
	// The light bands keep their hue: blood never goes pink.
	ALBEDO = mix(c, c * 1.55 + vec3(0.05, 0.03, 0.03), band) * shine;
}
