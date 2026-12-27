// The root stays attached to the moving head. Only tips use the extra bend.
vec3 hair_offset(vec2 uv, float time) {
	if (uv.x < 4.0 || uv.x >= 5.0) return vec3(0.0);
	float loose = (1.0 - uv.y) * (1.0 - uv.y);
	return loose * vec3(0.013 * sin(2.4 * time + uv.y * 3.2), 0.0, 0.008 * sin(time * 2.8 + uv.y));
}
