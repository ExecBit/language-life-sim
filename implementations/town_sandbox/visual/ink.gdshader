shader_type spatial;
render_mode unshaded, cull_front;
#include "tresses.gdshaderinc"
void vertex() {
	VERTEX += hair_offset(UV,TIME) + NORMAL * (UV.x>3.0 ? .00105 : .00142);
}
void fragment() {
	vec3 tone=vec3(.079,.045,.112)+.105*pow(max(COLOR.rgb,vec3(.0)),vec3(.45));
	ALBEDO=OUTPUT_IS_SRGB?tone:pow(tone,vec3(2.2));
}
