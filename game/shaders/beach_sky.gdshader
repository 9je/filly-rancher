// THE BEACH'S SKY (world/tide_beach.gd): it is always the same hour here. The valley's own cartoon clouds,
// lit from below, over three soft steps of dusk, and a sun as big as a house with one foot in the sea.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D clouds : source_color, filter_linear, repeat_enable;
uniform vec3 top : source_color;
uniform vec3 horizon : source_color;
uniform vec3 rose : source_color = vec3(0.98, 0.62, 0.60);
uniform vec3 sun_dir = vec3(1.0, 0.1, 0.0);
uniform float drift = 0.0;
// One night (world/beach_after.gd): stars, and a crescent over the sea.
uniform float night = 0.0;
uniform vec3 moon_dir = vec3(0.95, 0.27, -0.14);
varying vec3 dir;

// What to put in to see exactly this color: the scene's own film curve (ranch.tscn), backwards.
vec3 aim(vec3 c) {
	const float A = 0.88;
	const float B = 0.6;
	const float W = 4.5;
	float top_w = (W * (A * W + 0.06) + 0.002) / (W * (A * W + B) + 0.06) - 0.0333333;
	vec3 y = min(c, vec3(0.97)) * top_w + 0.0333333;
	vec3 a = A * (y - 1.0);
	vec3 b = B * y - 0.06;
	vec3 k = 0.06 * y - 0.002;
	return (-b - sqrt(max(b * b - 4.0 * a * k, vec3(0.0)))) / (2.0 * a) / 0.8;
}

void vertex() {
	dir = VERTEX;
	// BEHIND EVERYTHING, however far (0 is the far plane): solid things are drawn before the sky now, and the range that
	// stands past this sphere had the sky painted over it.
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	POSITION.z = 0.0;
}

void fragment() {
	vec3 d = normalize(dir);
	float e = degrees(asin(clamp(d.y, -1.0, 1.0)));
	vec3 c = mix(horizon, rose, smoothstep(1.0, 17.0, e));
	c = mix(c, top, smoothstep(14.0, 52.0, e));
	float sd = degrees(acos(clamp(dot(d, sun_dir), -1.0, 1.0)));
	c = mix(c, vec3(1.0, 0.86, 0.52), exp(-max(sd - 8.0, 0.0) / 9.0) * 0.75);
	float u = degrees(atan(d.x, -d.z)) / 360.0 + 0.5;
	float v = (40.0 - e) / 40.0;
	// Broad rays, hardly there.
	vec3 side = normalize(cross(sun_dir, vec3(0.0, 1.0, 0.0)));
	float ang = atan(dot(d, cross(side, sun_dir)), dot(d, side));
	float ray = smoothstep(0.0, 0.5, sin(ang * 13.0)) * smoothstep(46.0, 10.0, sd) * smoothstep(8.0, 11.0, sd);
	c = mix(c, vec3(1.0, 0.80, 0.50), 0.16 * ray);
	c = mix(c, vec3(1.0, 0.86, 0.42), smoothstep(8.1, 7.9, sd));
	c = mix(c, vec3(1.0, 0.95, 0.66), smoothstep(6.4, 6.2, sd));
	if (v > 0.0 && v < 1.0) {
		vec4 cl = textureLod(clouds, vec2(u + drift, v), 0.0);
		vec3 lit = mix(vec3(1.0, 0.74, 0.58), vec3(1.0, 0.92, 0.74), smoothstep(50.0, 8.0, sd));
		c = mix(c, cl.rgb * lit, cl.a * 0.9);
	}
	if (night > 0.001) {
		vec3 n = mix(vec3(0.25, 0.32, 0.58), vec3(0.13, 0.17, 0.40), smoothstep(0.0, 18.0, e));
		n = mix(n, vec3(0.055, 0.07, 0.21), smoothstep(14.0, 60.0, e));
		// Stars: one in some of the squares of a net, each its own size, none in the haze.
		vec2 net = vec2(u * 260.0, e * 0.72);
		vec2 id = floor(net);
		float h1 = fract(sin(dot(id, vec2(127.1, 311.7))) * 43758.5);
		float h2 = fract(sin(dot(id, vec2(269.5, 183.3))) * 43758.5);
		vec2 off = (fract(net) - vec2(0.2 + 0.6 * h2, 0.2 + 0.6 * fract(h1 * 7.0))) * vec2(cos(radians(e)), 1.0);
		float star = (1.0 - smoothstep(0.04, 0.10 + 0.05 * h2, length(off))) * step(0.72, h1) * smoothstep(7.0, 22.0, e);
		n = mix(n, vec3(0.90, 0.93, 1.0), star * (0.45 + 0.55 * h2));
		vec3 md = normalize(moon_dir);
		float a = degrees(acos(clamp(dot(d, md), -1.0, 1.0)));
		n = mix(n, vec3(0.52, 0.60, 0.88), exp(-max(a - 4.0, 0.0) / 7.0) * 0.55);
		vec3 bite = normalize(md + normalize(cross(vec3(0.0, 1.0, 0.0), md)) * 0.042 + vec3(0.0, 0.022, 0.0));
		float b = degrees(acos(clamp(dot(d, bite), -1.0, 1.0)));
		n = mix(n, vec3(0.97, 0.96, 0.88), smoothstep(4.1, 3.9, a) * smoothstep(3.5, 3.7, b));
		if (v > 0.0 && v < 1.0) {
			vec4 cn = textureLod(clouds, vec2(u + drift, v), 0.0);
			n = mix(n, cn.rgb * mix(vec3(0.20, 0.25, 0.48), vec3(0.42, 0.50, 0.78), smoothstep(40.0, 6.0, a)), cn.a * 0.8);
		}
		c = mix(c, n, night);
	}
	ALBEDO = aim(c);
}
