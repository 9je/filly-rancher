// THE SEA AND THE RIVER'S END (world/tide_beach.gd). The valley's own water, the same pale cells on
// the same blue, that turns green and gold in this light. It knows how deep it is from the bed's
// height map: clear over the sand, white where it ends, and thin lines of foam that come in toward
// whatever shore there is just now. No screen is read back and nothing is reflected twice: cheap.
shader_type spatial;
// It writes its depth: the wall of water stands before the sea behind it.
render_mode blend_mix, cull_back, depth_draw_always, specular_disabled;
#include "res://shaders/beach.gdshaderinc"

// 1 for the sea; 0 for a stream or a pool, whose mesh already lies where its water does.
uniform float open_sea = 1.0;
// Who stands in it: x, z, how wide their ring is, and whether there is anypony.
uniform vec4 who[4];
// Sand the sea is being kept off: x, z, half width, half length; and how much of it gets through.
uniform vec4 keep = vec4(0.0, 0.0, 0.0, 0.0);
uniform float leak = 0.0;
uniform vec3 deep : source_color = vec3(0.08, 0.40, 0.58);
uniform vec3 mid : source_color = vec3(0.12, 0.58, 0.68);
uniform vec3 shallow : source_color = vec3(0.30, 0.76, 0.74);
uniform vec3 river : source_color = vec3(0.302, 0.663, 0.863);
uniform vec3 river_line : source_color = vec3(0.45, 0.78, 0.92);
// The waves of the boat trip (world/beach_boat.gd): how high, and its own clock. 0: none, as it always was.
uniform vec2 swell = vec2(0.0, 0.0);
varying vec3 wp;
varying float roll;

// The same sum is in world/beach_boat.gd (swell): what is seen is what the boat stands on.
float swell_at(vec2 p) {
	return 0.72 * sin(p.y * 0.23 + swell.y * 1.35 + 0.9 * sin(p.x * 0.045)) + 0.28 * sin(p.y * 0.13 - p.x * 0.17 + swell.y * 0.9);
}

// How far past the foot of the wall of water. Its two ends are ahead of its middle: she sees it on
// both sides of her.
float past_wall(vec2 p) {
	return p.y - wall.x + 24.0 * smoothstep(8.0, 34.0, abs(p.x - who[0].x)) + sin(p.x * 0.11) * 2.0 + sin(p.x * 0.31 + TIME) * 0.6 * step(wall.w, 0.01);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = shore_xz(wp);
	if (open_sea > 0.5) {
		float y = shore_o.y + sea;
		float dz = past_wall(p);
		y = mix(y, shore_o.y + wall.z, smoothstep(-1.5, 3.5, dz) * step(0.01, wall.y));
		float hump = wall.y * smoothstep(-3.6 - wall.w, 0.0, dz) * (1.0 - smoothstep(0.0, 13.0, dz));
		// Rollers a long way out; nothing of them left where it is shallow.
		float far = smoothstep(0.7, 3.0, y - shore_o.y - bed_at(p)) + smoothstep(280.0, 330.0, p.y);
		roll = swell.x * swell_at(p) * smoothstep(0.5, 2.6, sea - bed_at(p));
		y += hump + roll + step(swell.x, 0.001) * clamp(far, 0.0, 1.0) * 0.16 * (sin(p.y * 0.42 + TIME * 1.1 + sin(p.x * 0.07) * 1.4) + 0.5 * sin(p.y * 0.19 - p.x * 0.11 + TIME * 0.7));
		wp.y = y;
		VERTEX.y += y - (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	}
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec2 p = shore_xz(wp);
	float inside = step(bed_rect.x, p.x) * step(p.x, bed_rect.x + bed_rect.z) * step(p.y, bed_rect.y + bed_rect.w);
	float d = p.y < -0.5 ? 0.5 : mix(6.0, wp.y - shore_o.y - bed_at(p), inside);
	if (keep.z > 0.0) {
		vec2 kq = (p - keep.xy) / keep.zw;
		d -= (1.0 - leak) * 3.0 * (1.0 - smoothstep(0.94, 1.0, length(kq)));
	}
	if (d <= 0.004) {
		discard;
	}
	vec4 n1 = texture(cells, p * 0.105 + vec2(TIME * 0.006, -TIME * 0.011));
	vec4 n2 = texture(cells, p * 0.031 + vec2(-TIME * 0.004, -TIME * 0.007));
	float dist = length(CAMERA_POSITION_WORLD - wp);
	float rv = 1.0 - smoothstep(2.0, 30.0, p.y);
	rv *= 1.0 - open_sea;
	// Three flat colors with a wandering edge between them, the way a cel is painted.
	float dd = d + (n2.g - 0.5) * 0.7;
	float w1 = 0.05 + fwidth(dd) * 0.7;
	vec3 c = mix(shallow, mid, smoothstep(0.55 - w1, 0.55 + w1, dd));
	c = mix(c, deep, smoothstep(1.9 - w1 * 3.0, 1.9 + w1 * 3.0, dd));
	if (swell.x > 0.001) {
		// Flat light shows no wave: a dark trough, a green back, white along the top of the high ones.
		float r = roll / 1.25 + (n2.g - 0.5) * 0.25;
		c = mix(c, deep * 0.78, smoothstep(0.05, -0.12, r) * 0.55);
		c = mix(c, shallow, smoothstep(0.30, 0.40, r) * 0.45);
	}
	c = mix(c, river, rv);
	// The cells: the valley's pattern.
	float ln = smoothstep(0.38, 0.62, n1.r) * (1.0 - smoothstep(30.0, 90.0, dist));
	c = mix(c, mix(c * 1.18 + 0.05, river_line, rv), ln * mix(0.55, 1.0, rv));
	// The low sky, more of it the flatter you look; then the sun's road, in chips.
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float graze = pow(1.0 - clamp(v.y, 0.0, 1.0), 4.0);
	c = mix(c, air, graze * 0.34 * (1.0 - rv));
	vec2 wob = vec2(n1.g + n2.g - 1.0, texture(cells, p * 0.23 + TIME * vec2(0.013, 0.02)).g - 0.5);
	vec3 nn = normalize(vec3(wob.y * 0.30, 1.0, wob.x * 0.22));
	vec3 rf = reflect(-v, nn);
	float gl = dot(normalize(vec3(rf.x, rf.y * 0.55, rf.z)), normalize(vec3(sun_way.x, sun_way.y * 0.55, sun_way.z)));
	// In dashes, longer than they are deep, more of them toward the middle of it.
	gl += (texture(cells, p * vec2(0.09, 0.33) + TIME * vec2(0.008, 0.021)).g - 0.5) * 0.11
		+ (texture(cells, p * vec2(0.27, 0.95) - TIME * vec2(0.011, 0.03)).g - 0.5) * 0.09 * (1.0 - smoothstep(60.0, 180.0, dist));
	float gw = 0.004 + fwidth(gl) * 0.7;
	float chips = smoothstep(0.985 - gw, 0.985 + gw, gl) * (1.0 - rv);
	c = mix(c, sun_gold * 1.12, chips * 0.85);
	// White: the rim, two lines behind it that come in and die on the sand, and the wall's lip.
	float rag = (n1.g - 0.5) * 0.16 + (n2.g - 0.5) * 0.22;
	// (As wide on a flat shore as on a steep one: about a hoof.)
	vec2 sl = vec2(bed_at(p + vec2(0.8, 0.0)) - bed_at(p - vec2(0.8, 0.0)), bed_at(p + vec2(0.0, 0.8)) - bed_at(p - vec2(0.0, 0.8))) / 1.6;
	float ashore = d / max(length(sl), 0.02);
	float rim = 1.0 - smoothstep(0.30, 0.42 + fwidth(ashore), ashore + rag * 1.6);
	rim = max(rim, 1.0 - smoothstep(0.012, 0.02, d));
	// (Under the hill the bed is the hill's: no shore there.)
	rim *= step(-0.5, p.y);
	float ph = d * 2.1 + TIME * 0.23 + rag * 3.2;
	float f = fract(ph);
	float lw = 0.055 + fwidth(ph) * 0.8;
	float line = smoothstep(0.5 - lw, 0.5, f) * (1.0 - smoothstep(0.5, 0.5 + lw, f));
	line *= (1.0 - smoothstep(0.55, 1.15, d)) * smoothstep(0.30, 0.52, n2.g + n1.g * 0.35) * open_sea;
	float foam = max(rim, line);
	if (swell.x > 0.001) {
		float r = roll / 1.25 + (n1.g - 0.5) * 0.30 + (n2.g - 0.5) * 0.2;
		foam = max(foam, smoothstep(0.66, 0.70, r) * 0.85);
	}
	for (int i = 0; i < 4; i++) {
		if (who[i].w > 0.5) {
			vec2 q = p - who[i].xy;
			float qr = length(q) + (n1.g - 0.5) * 0.35 + 0.05 * sin(TIME * 3.0 + float(i));
			float one = smoothstep(0.075, 0.03, abs(qr - who[i].z));
			float grow = fract(TIME * 0.55 + float(i) * 0.3);
			float two = smoothstep(0.06, 0.02, abs(qr - who[i].z - grow * 0.8)) * (1.0 - grow);
			foam = max(foam, max(one, two) * step(0.03, d));
		}
	}
	if (open_sea > 0.5 && wall.y > 0.01) {
		// The wall: a dark green face with the water running up it, a ragged white lip, and what it
		// has churned up before it and left behind it.
		float dz = past_wall(p);
		float fw = wall.w;
		float face = smoothstep(-3.7 - fw, -3.0 - fw, dz) * (1.0 - smoothstep(-0.5, 0.2, dz));
		float up = texture(cells, vec2(p.x * 0.16, wp.y * 0.10 - TIME * 0.22)).r;
		float up2 = texture(cells, vec2(p.x * 0.045 + 0.3, wp.y * 0.05 - TIME * 0.12)).g;
		vec3 fc = mix(deep * 0.80, mid, smoothstep(-3.4 - fw, 0.0, dz + (up2 - 0.5) * 2.4));
		fc = mix(fc, shallow * 1.1, smoothstep(0.42, 0.60, up) * 0.75);
		c = mix(c, fc, face);
		foam *= 1.0 - face;
		float rough = (up - 0.5) * 0.35 + (up2 - 0.5) * 1.5 + (n1.g - 0.5) * 0.6 + 0.35 * sin(p.x * 1.3 + TIME * 2.6);
		float lip = smoothstep(-0.95, -0.75, dz + rough) * (1.0 - smoothstep(1.3, 1.6, dz + rough));
		float foot = smoothstep(-4.3, -4.1, dz + fw + rough * 0.6) * (1.0 - smoothstep(-3.2, -3.0, dz + fw + rough * 0.6));
		float wake = smoothstep(0.50, 0.56, n1.g * 0.6 + n2.g * 0.5 - dz * 0.012) * smoothstep(1.0, 2.0, dz) * (1.0 - smoothstep(9.0, 20.0, dz));
		foam = max(foam, max(max(lip, foot), wake * 0.8));
	}
	c = mix(c, vec3(1.0, 0.975, 0.93), clamp(foam, 0.0, 1.0) * 0.94);
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(lum) * vec3(0.92, 0.95, 1.0), clamp(dread, 0.0, 1.0) * 0.6);
	ALBEDO = drained(c, wp);
	ROUGHNESS = 1.0;
	ALPHA = clamp(max(mix(0.58, 0.96, smoothstep(0.02, 0.7, d)), max(foam, chips)) + rv * 0.5 + graze * 0.2, 0.0, 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

// Flat light: water has no dark side.
void light() {
	float at = LIGHT_IS_DIRECTIONAL ? mix(0.80, 1.0, smoothstep(0.3, 0.7, ATTENUATION)) * 0.62 : 0.0;
	DIFFUSE_LIGHT += LIGHT_COLOR * at;
}
