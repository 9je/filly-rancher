// GREEN MUD ON A FACE (world/mud_mask.gd), laid over a head's own mesh: all of the front of it but the eyes and the mouth, its edge uneven.
// `head` turns the mesh's own space into the face's: x to her left, y up, z out of her face, 0 between her eyes.
shader_type spatial;
render_mode cull_back;
global uniform vec3 shade_air;
uniform mat4 head = mat4(1.0);
uniform float on : hint_range(0.0, 1.0) = 0.0;
uniform float apart = 0.21;
uniform vec3 mud : source_color = vec3(0.56, 0.83, 0.69);
varying vec3 f;

void vertex() {
	f = (head * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * 0.012;
}

void fragment() {
	float a = atan(f.y + 0.08, f.x);
	float wave = 0.018 * sin(a * 9.0) + 0.012 * sin(a * 17.0 + 1.3);
	float r = length(vec2(f.x * 0.92, (f.y + 0.08) * 0.95));
	float edge = 0.37 * on + wave;
	float eye = min(length(vec3(f.x - apart, f.y, (f.z) * 0.35)), length(vec3(f.x + apart, f.y, (f.z) * 0.35)));
	float mouth = length(vec2(f.x * 0.55, f.y + 0.255));
	if (on < 0.02 || r > edge || f.z < -0.13 || eye < 0.165 + wave * 0.5 || mouth < 0.05) {
		discard;
	}
	float rim = smoothstep(edge - 0.035, edge, r);
	float dab = 0.5 + 0.5 * sin(f.x * 46.0 + sin(f.y * 31.0) * 1.6);
	ALBEDO = mud * mix(0.94 + 0.08 * dab, 0.80, rim);
	ROUGHNESS = 0.7;
}

// (Shaded as the ponies are, shaders/toon.gdshader: with plain light the mint was near black by dusk, on a face that was not.)
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.035, 0.035, ndl);
	float falloff = ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		lit = min(lit, smoothstep(0.2, 0.8, ATTENUATION));
		SPECULAR_LIGHT += shade_air * (1.0 - lit);
		falloff = 1.0;
	}
	DIFFUSE_LIGHT += LIGHT_COLOR * mix(vec3(0.72, 0.74, 0.92) * 0.45, vec3(1.0), lit) * falloff;
}
