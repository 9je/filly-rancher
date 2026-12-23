// THE CRYSTAL CAVES' COLOR (docs/AREA_CAVES.md): everything is gray until light has touched it. The light
// that has is a list of places and how far it has run from each (world/cave_light.gd writes it).
const int WAKES = 48;
uniform vec4 wakes[WAKES];
uniform int wake_count = 0;
// Where the caves are, and along which way they run (+x in the world).
uniform vec3 cave_o;
// Each room's two crystal colors, and the breath of it its rock takes. Along the way: up to where.
uniform vec3 hue_a[5] : source_color;
uniform vec3 hue_b[5] : source_color;
uniform vec3 rock_hue[5] : source_color;
uniform float room_end[5];
uniform float all_awake = 0.0;

// x: how awake (0 to 1), y: 1 just where the light is running now.
vec2 woken(vec3 w) {
	float k = all_awake;
	float edge = 0.0;
	for (int i = 0; i < wake_count; i++) {
		float r = wakes[i].w;
		float d = distance(w, wakes[i].xyz) + 0.55 * sin(w.x * 1.3 + w.y * 1.9) * sin(w.z * 1.1);
		k = max(k, smoothstep(r, r - 1.6, d));
		edge = max(edge, smoothstep(r - 2.4, r - 0.6, d) * smoothstep(r + 0.1, r - 0.5, d));
	}
	return vec2(k, edge);
}

float hash3(vec3 p) {
	return fract(sin(dot(floor(p + 0.5), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

vec3 room_mix(vec3 list[5], float along) {
	vec3 c = list[0];
	for (int i = 1; i < 5; i++) {
		c = mix(c, list[i], smoothstep(room_end[i - 1] - 3.0, room_end[i - 1] + 3.0, along));
	}
	return c;
}
