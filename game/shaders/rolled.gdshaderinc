// What a road roller has been over (world/our_town.gd puts this into the toon shader and its line). Everything behind
// the drum is a picture of itself on the ground; what is under it is pressed to its curve; what is just before it
// still stands.
uniform vec4 roll_line;			// where the road begins (x, z), which way it goes
uniform float roll_s = -1000.0;		// how far along it the drum is
uniform float roll_r = 1.7;
uniform vec3 roll_mid;			// the middle of the thing, on the ground
uniform vec2 roll_slope;
uniform float roll_high = 6.0;

vec3 rolled(vec3 w, out float flat_) {
	float d = dot(w.xz - roll_line.xy, roll_line.zw) - roll_s;
	float g = roll_mid.y + dot(w.xz - roll_mid.xz, roll_slope);
	float h = max(w.y - g, 0.0);
	float k = 0.007;
	if (d > roll_r) {
		k = mix(roll_r / max(roll_high, roll_r), 1.0, smoothstep(roll_r, roll_r + 2.2, d));
	} else if (d > 0.0) {
		k = max(k, (roll_r - sqrt(roll_r * roll_r - d * d)) / max(roll_high, roll_r));
	}
	flat_ = 1.0 - k;
	vec2 out_ = (w.xz - roll_mid.xz) * 0.08 * flat_;
	return vec3(w.x + out_.x, d > roll_r + 2.2 ? w.y : g + 0.03 * flat_ + h * k, w.z + out_.y);
}
