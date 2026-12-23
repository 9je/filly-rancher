// toon.gdshader's light(), word for word in what it does: one hard step, a cool shade. Its sun is
// low, so a gentle slope is still in it: the step sits a little under level.
uniform float band_center = -0.02;
uniform float band_softness = 0.05;
uniform vec3 shadow_tint : source_color = vec3(0.74, 0.68, 0.92);
uniform float shadow_fill = 0.42;
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float bw = max(band_softness, fwidth(ndl) * 0.75);
	float lit = smoothstep(band_center - bw, band_center + bw, ndl);
	float falloff = 1.0;
	if (LIGHT_IS_DIRECTIONAL) {
		float aw = max(0.3, fwidth(ATTENUATION) * 0.6);
		lit = min(lit, smoothstep(0.5 - aw, 0.5 + aw, ATTENUATION));
	} else {
		falloff = ATTENUATION;
	}
	DIFFUSE_LIGHT += LIGHT_COLOR * mix(shadow_tint * shadow_fill, vec3(1.0), lit) * falloff;
}
