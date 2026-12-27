shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
void fragment() {
	vec3 paint = pow(max(COLOR.rgb, vec3(0.0)), vec3(.51));
	ALBEDO = paint * .88;
	ROUGHNESS = .47;
	SPECULAR = .27;
}
