// THE GLOW ROUND A HORN, AS THE SHOW DRAWS IT (systems/horn_glow.gd; the wiki's pictures, 2026-12-25): a flat see-through
// cloud half as wide again as the horn, its edge in soft scallops that climb to a lick past the tip; pale inside, the
// horn seen through it, and deep in the caster's own color along the rim. Little white four-pointed stars in it.
// One draw: the stars are quads in the same mesh (COLOR.r = 1).
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(0.9, 0.25, 0.6, 1.0);
// 0 none, 1 as it burns, over 1 a flare: brighter at the rim, not a big pale cone over the horn (2026-12-25).
uniform float power = 1.0;
uniform float shown = 1.0;
uniform float seed = 0.0;
// The horn's own line, in the mesh's space.
uniform vec3 foot = vec3(0.0);
uniform vec3 way = vec3(0.0, 1.0, 0.0);
uniform float long = 0.42;
// (The tonemapper takes a third off everything: a color that is to come out as painted is given it back.)
const float GAIN = 1.6;

varying flat float star;
varying float up;

// Cloud edges: round outward, pinched between.
float lumps(float a, float s, float t) {
	float one = abs(sin(a + s * 5.0 - t * 1.7 + seed));
	float two = abs(sin(a * 2.0 - s * 4.0 - t * 1.2 + 1.3 + seed * 2.0));
	return (one * 0.62 + two * 0.38 - 0.5) * (0.45 + 0.75 * s);
}

void vertex() {
	star = COLOR.r;
	up = UV.y;
	float flare = max(power - 1.0, 0.0);
	float front = smoothstep(-0.2, 0.2, normalize((MODELVIEW_MATRIX * vec4(way, 0.0)).xyz).z);
	if (star > 0.5) {
		float life = fract(TIME * 0.55 + UV2.x * 7.31 + seed);
		vec3 at = VERTEX + way * long * 0.35 * life;
		at = mix(foot + way * dot(at - foot, way), at, (0.8 + 0.5 * flare));
		float size = UV2.y * sin(life * PI) * step(0.05, power) * shown * (1.0 + flare * 0.6);
		vec4 v = MODELVIEW_MATRIX * vec4(at, 1.0);
		float wide = length((MODELVIEW_MATRIX * vec4(way, 0.0)).xyz);
		v.xyz *= 1.0 - mix(0.08, 0.56, front) / max(length(v.xyz), 0.66);
		v.xy += (UV * 2.0 - 1.0) * size * wide;
		POSITION = PROJECTION_MATRIX * v;
	} else {
		float a = UV.x * TAU;
		float s = UV.y;
		float h = dot(VERTEX - foot, way);
		vec3 on_line = foot + way * h;
		vec3 out_ = VERTEX - on_line;
		float r = length(out_);
		vec3 side = r > 0.0001 ? out_ / r : NORMAL;
		float amp = long * 0.13 * (1.0 + flare * 0.5);
		float d = lumps(a, s, TIME) * amp;
		// (The slope of the scallops, so the rim is drawn along them.)
		float da = (lumps(a + 0.08, s, TIME) * amp - d) / 0.08;
		float ds = (lumps(a, s + 0.03, TIME) * amp - d) / 0.03;
		float cap = smoothstep(0.0, 0.25, r / max(long * 0.2, 0.001));
		float grow = clamp(power, 0.0, 1.0);
		grow = grow * (1.0 + 0.14 * flare);
		vec3 p = on_line + side * (r * mix(0.3, 1.0, grow) + d * cap * min(grow, 1.0));
		// Past the tip it leans about like a flame, and in a flare it reaches.
		float tip = smoothstep(0.62, 1.0, s);
		vec3 aside = normalize(cross(way, vec3(1.0, 0.0, 0.31)));
		p += aside * tip * long * 0.11 * sin(TIME * 2.3 + seed * 3.0) * grow;
		p += way * tip * long * (0.2 * flare + 0.06 * sin(TIME * 3.1 + seed) - 0.3 * (1.0 - min(grow, 1.0)));
		VERTEX = p;
		vec3 round = cross(way, side);
		NORMAL = normalize(NORMAL - (round * da / max(r, long * 0.12) + way * ds / (long * 1.45)) * cap * 0.45);
		vec4 v = MODELVIEW_MATRIX * vec4(p, 1.0);
		// Over the forelock it stands in, as it is painted over it there.
		// (From in front only, where the horn leans toward the lens: from behind her own head would be in it.)
		v.xyz *= 1.0 - mix(0.05, 0.5, front) / max(length(v.xyz), 0.6);
		POSITION = PROJECTION_MATRIX * v;
	}
}

void fragment() {
	float flare = clamp(power - 1.0, 0.0, 1.0);
	if (star > 0.5) {
		vec2 q = abs(UV * 2.0 - 1.0);
		float ray = pow(q.x, 0.52) + pow(q.y, 0.52);
		ALBEDO = mix(vec3(1.0), tint.rgb, smoothstep(0.55, 1.0, ray) * 0.4) * GAIN;
		ALPHA = (1.0 - smoothstep(0.82, 1.0, ray)) * shown;
	} else {
		float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
		float rim = 1.0 - smoothstep(0.52, 0.62, facing);
		float edge = smoothstep(0.02, 0.16, facing);
		vec3 pale = mix(tint.rgb, vec3(1.0), 0.24 + 0.06 * flare);
		ALBEDO = mix(pale, tint.rgb * (1.0 + 0.12 * flare), rim) * GAIN;
		ALPHA = mix(0.4 - 0.08 * flare, 0.84 + 0.1 * flare, rim) * edge * smoothstep(0.0, 0.35, power) * shown;
	}
}
