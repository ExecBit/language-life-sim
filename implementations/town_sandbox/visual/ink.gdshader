shader_type spatial;
render_mode unshaded, cull_front;
void vertex() {
	VERTEX += NORMAL * 0.0017;
}
void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? vec3(0.125, 0.095, 0.175) : vec3(.011, .006, .021);
}
