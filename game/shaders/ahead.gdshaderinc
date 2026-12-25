// NO TWO SURFACES TAKE TURNS (playtest 2026-12-24: "repeated bugs over and over again, especially with assets
// flickering"). The kits lay thousands of painted faces in one plane (a door on its wall, a stripe on its flag,
// a tent in the lawn), and which one won changed with every step. Each material now has a place in line
// (systems/toon_styler.gd ahead_of), each colour of the one-material kits its own (the swatch it is painted
// from), and the depth is moved by that share of the distance: nothing moves on the screen, and 0.000003 of
// it already settles it at 3 m and at 200 (scenes/test/depth_probe.gd --push). The whole line is
// one part in a thousand: 2 mm at 2 m.
// (Not Z_CLIP_SCALE: that moves by a fixed depth, which is metres when far away.)
uniform float ahead = 0.0;
// Swatches across and down in the kit's palette, 0 for none.
uniform vec2 ahead_swatches = vec2(0.0);
// NEIGHBOURS ON THE PALETTE ARE FAR APART IN THE LINE (2026-12-25). A shade and its darker one lie side by side there and
// are what a kit most often lays in one plane; one swatch on was 0.0000078, less than the rounding of a long face that
// runs up to the lens, and the curb of Canterlot's bridge took turns with its road (scenes/test/turn_props.gd). The next
// swatch is this many places on; odd, so no two of the palette's 128 or 256 share a place.
uniform float ahead_spread = 37.0;

float place_in_line(vec2 uv) {
	if (ahead_swatches.x < 0.5) {
		return ahead;
	}
	vec2 c = floor(uv * ahead_swatches);
	float many = ahead_swatches.x * ahead_swatches.y;
	return 0.001 * mod((c.y * ahead_swatches.x + c.x) * ahead_spread, many) / many;
}

// Nearer by `share` of the distance (less than 0: farther), the same spot on the screen.
vec4 nearer(mat4 projection, vec4 clip, float share) {
	clip.z += projection[3][2] * share;
	return clip;
}
