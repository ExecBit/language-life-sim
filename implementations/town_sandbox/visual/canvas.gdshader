shader_type spatial;
render_mode diffuse_burley, specular_disabled;
// The glTF palette is authored in linear space. Compatibility shades in sRGB.
void fragment() {
	vec3 dye = OUTPUT_IS_SRGB ? pow(max(COLOR.rgb, vec3(0.0)), vec3(1.0 / 2.2)) : COLOR.rgb;
	ALBEDO = dye;
	ROUGHNESS = 0.96;
}
