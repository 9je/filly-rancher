shader_type spatial;
// THE LAKE ON ITS WAY UP TO CLOUDSDALE (world/hurricane_spout.gd): bands of water wound round a funnel, foam where two
// meet. And in the water, more the harder they fly, bands of other colors. One mesh, one draw, nothing blended.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec4 light : source_color = vec4(0.62, 0.86, 0.97, 1.0);
uniform vec4 mid : source_color = vec4(0.30, 0.64, 0.90, 1.0);
uniform vec4 dark : source_color = vec4(0.16, 0.42, 0.74, 1.0);
uniform vec4 foam : source_color = vec4(1.0, 1.0, 1.0, 1.0);
/** Seconds, the game's own: hurricane_spout.gd axis() sways by the same number. */
uniform float t = 0.0;
/** 0 a thread of it, 1 all of it. */
uniform float body = 1.0;
/** 0 to 1: up it goes from the water. */
uniform float grown = 1.0;
/** How many of the bands are not blue. */
uniform float tint : hint_range(0.0, 1.0) = 0.0;

// (As paint: these are already linear.)
const vec3 ODD[4] = vec3[](vec3(0.95, 0.24, 0.50), vec3(1.0, 0.72, 0.08), vec3(0.40, 0.14, 0.76), vec3(0.92, 0.16, 0.12));

vec2 axis(float h) {
	return vec2(sin(t * 0.7 - h * 2.2), cos(t * 0.55 - h * 1.8)) * h * h * 2.4;
}

void vertex() {
	float h = UV.y;
	float slim = mix(0.35, 1.0, body);
	float lump = 1.0 + 0.07 * sin(h * 34.0 - t * 5.0) + 0.05 * sin(UV.x * TAU * 3.0 + t * 6.0 + h * 9.0);
	VERTEX.xz *= slim * lump;
	VERTEX.y *= grown;
	VERTEX.xz += axis(h) * grown;
}

void fragment() {
	float h = UV.y;
	// They lean as they climb, and the whole of it turns. (Five to a round, so they meet at the seam.)
	float s = h * 17.0 + UV.x * 5.0 - t * 2.2;
	s += 0.16 * sin(UV.x * TAU * 4.0 + h * 21.0 + t * 3.0);
	float id = floor(s);
	float across = fract(s);
	// (Which of the five: the same on both sides of the seam.)
	float arm = mod(id, 5.0);
	float ragged = 0.05 * sin(UV.x * TAU * 9.0 - t * 7.0);
	if (h > 0.985 - 0.05 * sin(UV.x * TAU * 5.0 + t * 4.0)) {
		discard;
	}
	vec3 c = across < 0.34 + ragged ? dark.rgb : (across < 0.72 + ragged ? mid.rgb : light.rgb);
	// It climbs: one band after the other, from the water up. The fifth stays water.
	float top = tint * 1.9 - arm * 0.24 + 0.012 * sin(UV.x * TAU * 6.0 + t * 5.0);
	float odd = arm > 3.5 ? 0.0 : step(h, top);
	vec3 o = ODD[int(arm + 0.5)];
	c = mix(c, across < 0.34 + ragged ? o * 0.62 : (across < 0.72 + ragged ? o : mix(o, vec3(1.0), 0.35)), odd);
	c = across > 0.93 + ragged ? foam.rgb : c;
	// The far wall of it, seen from inside or over the rim.
	c *= FRONT_FACING ? 1.0 : 0.62;
	// (White comes out of the picture's own curve as gray without the 1.35.)
	ALBEDO = mix(c * (across > 0.93 + ragged ? 1.35 : 1.0), foam.rgb * 1.3, 0.45 * smoothstep(0.07, 0.0, h));
}
