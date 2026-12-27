shader_type spatial;
render_mode specular_disabled;
// Keep the ink, mid-tone and sunlight bands distinct under the coastal sun.
void fragment() {
	vec3 dye = OUTPUT_IS_SRGB ? pow(max(COLOR.rgb, vec3(0.0)), vec3(1.0 / 2.2)) : COLOR.rgb;
	ALBEDO = dye;
	ROUGHNESS = 0.96;
}
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = 0.07 + 0.47 * smoothstep(0.04, 0.09, ndl) + 0.29 * smoothstep(0.64, 0.69, ndl);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * band / PI;
}
