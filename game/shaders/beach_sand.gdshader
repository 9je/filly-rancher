// THE BEACH'S GROUND (world/tide_beach.gd): warm sand, dark and shining where the sea has just been,
// combed in ridges out on the flats; sandstone where it is steep and the valley's grass on top.
shader_type spatial;
render_mode cull_back, depth_draw_opaque, specular_disabled;
#include "res://shaders/beach.gdshaderinc"
#include "res://shaders/beach_light.gdshaderinc"
uniform vec3 dry : source_color = vec3(0.905, 0.715, 0.475);
uniform vec3 dry_d : source_color = vec3(0.835, 0.625, 0.400);
uniform vec3 wet : source_color = vec3(0.500, 0.330, 0.262);
uniform vec3 rock : source_color = vec3(0.760, 0.560, 0.430);
uniform vec3 rock_d : source_color = vec3(0.640, 0.440, 0.370);
uniform vec3 grass : source_color = vec3(0.460, 0.620, 0.220);
varying vec3 wp;
varying vec3 gn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	gn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec2 p = shore_xz(wp);
	float y = wp.y - shore_o.y;
	float dist = length(CAMERA_POSITION_WORLD - wp);
	vec2 n1 = texture(cells, p * 0.043).rg;
	vec2 n2 = texture(cells, p * 0.21 + 0.3).rg;
	float px = max(fwidth(p.x) + fwidth(p.y), 0.001);
	// Dry sand: two tones in soft drifts.
	float drift = n1.g * 0.7 + n2.g * 0.3;
	vec3 c = mix(dry, dry_d, smoothstep(0.50, 0.56 + px, drift) * 0.55);
	// Combed by the sea, and only as fine as there are pixels for.
	float comb = sin(p.y * 5.2 + sin(p.x * 0.55) * 1.6 + (n1.g - 0.5) * 9.0);
	float cw = fwidth(comb) + 0.08;
	float ridge = smoothstep(0.35 - cw, 0.35 + cw, comb) * smoothstep(0.2, -0.9, y) * (1.0 - smoothstep(16.0, 44.0, dist)) * smoothstep(0.40, 0.6, n1.g);
	c *= 1.0 - 0.10 * ridge;
	// Crumbs of shell near the lens.
	vec2 id = floor(p * 2.6);
	float hs = gray_hash(id);
	vec2 q = fract(p * 2.6) - vec2(0.25 + 0.5 * gray_hash(id + 3.0), 0.25 + 0.5 * gray_hash(id + 7.0));
	float crumb = (1.0 - smoothstep(0.045, 0.045 + px * 2.6, length(q))) * step(0.80, hs) * (1.0 - smoothstep(9.0, 20.0, dist));
	c = mix(c, hs > 0.93 ? vec3(1.0, 0.93, 0.86) : vec3(0.78, 0.55, 0.45), crumb * 0.8);
	// Where the sea has been: up to wet_to, the edge a scalloped line.
	float w = 1.0 - smoothstep(-0.02, 0.02 + px * 0.05, y - wet_to - (n2.g - 0.5) * 0.10 - 0.05 * sin(p.x * 0.55));
	w *= smoothstep(-0.5, 1.0, p.y);
	float up = clamp(gn.y, 0.0, 1.0);
	float flat_k = smoothstep(0.80, 0.86, up);
	c = mix(c, wet * (1.0 - 0.12 * ridge), w);
	// It shines, and in the low places a skin of water has stayed, with the sky in it.
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float graze = pow(1.0 - clamp(v.y, 0.0, 1.0), 3.0);
	vec3 mir = reflect(-v, normalize(vec3((n2.g - 0.5) * 0.05, 1.0, (n1.g - 0.5) * 0.05)));
	vec3 sky = mix(air, vec3(0.92, 0.36, 0.34), smoothstep(0.03, 0.34, mir.y));
	sky = mix(sky, vec3(0.42, 0.24, 0.50), smoothstep(0.30, 0.85, mir.y));
	sky = mix(sky, sun_gold * 1.15, smoothstep(0.970, 0.980, dot(mir, sun_way)));
	sky = mix(sky, mix(vec3(0.34, 0.42, 0.74), vec3(0.16, 0.20, 0.46), smoothstep(0.03, 0.5, mir.y)), night);
	float lie = texture(cells, p * vec2(0.021, 0.034) + 0.17).g * 0.75 + n1.g * 0.25;
	float stay = smoothstep(-0.7, -1.5, y) * w * flat_k;
	float pw = 0.006 + fwidth(lie);
	float skin = smoothstep(0.560 - pw, 0.560 + pw, lie) * stay;
	float brim = smoothstep(0.535 - pw, 0.545 + pw, lie) * stay - skin;
	c *= 1.0 - 0.16 * clamp(brim, 0.0, 1.0);
	c = mix(c, sky, w * flat_k * (1.0 - skin) * clamp(graze * 0.45, 0.0, 0.4));
	c = mix(c, sky, skin * clamp(0.45 + graze * 0.55, 0.0, 0.92));
	// Rock on the steep, grass on top of it.
	float bands = sin(y * 2.6 + n1.g * 4.0);
	vec3 r = mix(rock, rock_d, smoothstep(-0.05 - fwidth(bands), 0.05 + fwidth(bands), bands));
	r = mix(r, wet * 0.8, w * 0.7);
	float high = smoothstep(1.9, 2.3, y + (n2.g - 0.5) * 1.2);

	c = mix(r, c, flat_k);
	vec3 gr = grass * mix(vec3(0.80, 0.90, 0.80), vec3(1.08, 1.05, 0.9), smoothstep(0.45, 0.55, n1.g));
	c = mix(c, gr, high * smoothstep(0.62, 0.74, up + (n2.g - 0.5) * 0.12));
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(lum) * vec3(0.92, 0.95, 1.0), clamp(dread, 0.0, 1.0) * 0.6);
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
