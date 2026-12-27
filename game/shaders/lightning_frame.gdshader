// The frame in which lightning strikes, as the show draws it: black, and white (char_games/cloudchaser.gd). A full-screen ColorRect.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	float k = smoothstep(0.52, 0.58, l);
	COLOR = vec4(mix(vec3(1.0), vec3(0.02, 0.02, 0.05), k), 1.0);
}
