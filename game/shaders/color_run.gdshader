shader_type spatial;
// COLOR ON ITS WAY OVER THE GRASS (world/pump.gd): ribbons from the flowers, the lawn and the house to the pump's three
// pipes, or away from them. UV.x is 0 at the pipe and 1 at the far end, UV.y goes across, COLOR is what it is taken from.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// How much there is of it, and how far along: `front` is where its head is, `tail` where its end is (both 1 to 0 on the way in).
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float front = 1.0;
uniform float tail = 1.2;
// 1 to the pipe, -1 away from it.
uniform float way = 1.0;

void fragment() {
	float x = UV.x;
	float across = abs(UV.y - 0.5) * 2.0;
	float seed = COLOR.a * 17.0;
	// Beads of it, long ones, quicker near the pipe.
	float s = fract((x * 5.0 + 0.6 * x * x) + TIME * 1.5 * way + seed);
	float bead = smoothstep(0.0, 0.25, s) * smoothstep(1.0, 0.45, s);
	float wide = mix(0.45, 1.0, bead) * (0.75 + 0.25 * sin(x * 21.0 + seed * 3.0 + TIME * 3.0 * way));
	float body = smoothstep(wide, wide * 0.55, across);
	float there = smoothstep(front - 0.05, front + 0.02, x) * smoothstep(tail + 0.04, tail - 0.08, x);
	ALBEDO = mix(COLOR.rgb, vec3(1.0), 0.28 * bead * smoothstep(0.5, 0.0, across));
	ALPHA = body * there * amount * (0.55 + 0.45 * bead);
}
