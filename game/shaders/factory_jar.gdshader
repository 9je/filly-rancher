// What is in a jar (world/rainbow_factory.gd): somepony's own color (the instance's), bright in the
// middle and deeper at the edge, a slow swirl in it. mirror: the same jars seen in the floor.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform float glow = 1.0;
uniform float mirror = 0.0;
varying vec3 at;
varying float seed;
void vertex() {
	at = VERTEX;
	seed = float(INSTANCE_ID) * 1.7;
}
void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	float e = abs(dot(n, VIEW));
	vec3 c = COLOR.rgb;
	float a = atan(at.x, at.z);
	float swirl = sin(a * 2.0 + at.y * 26.0 + seed + TIME * 0.6);
	c = mix(c, min(c * 1.35 + 0.08, vec3(1.3)), smoothstep(0.72, 0.80, swirl));
	c *= mix(0.5, 1.0, smoothstep(0.34, 0.40, e));
	c += COLOR.rgb * smoothstep(0.84, 0.90, e) * 0.45;
	float beat = 0.93 + 0.07 * sin(TIME * 1.3 + seed);
	ALBEDO = c * glow * beat * mix(1.0, 0.8, mirror);
}
