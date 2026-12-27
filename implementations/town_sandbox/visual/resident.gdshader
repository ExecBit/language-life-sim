shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled, cull_disabled;

// All local profiles ship baked, unlit previews. Keep their face, hair and cloth
// detail, then light them with the same sun, room lights and shadows as the quay.
uniform sampler2D fabric : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 base : source_color = vec4(1.0);
uniform vec3 dye : source_color = vec3(1.);
uniform float cutoff = 0.0;
uniform float recolor = 0.0;
uniform bool skin = false;
uniform bool hair = false;

uniform int outfit = 0;
uniform vec3 apron : source_color;
varying vec3 cut;

void vertex() {
	cut = CUSTOM0.xyz;
}

float band(float x, float half_width) {
	float edge = clamp(fwidth(x) * .63, .0006, .0036);
	return 1.0 - smoothstep(half_width-edge, half_width+edge, abs(x));
}

vec3 workwear(vec3 cloth, float tone) {
	float x = abs(cut.x);
	float y = cut.y;
	float z = cut.z;
	vec3 brass = vec3(.96,.72,.36);
	// The shopkeeper wears a plain undershirt instead of the bright print.
	if (outfit == 4 && y > .617 && y < .896 && x < .09 && skin) {
		cloth = vec3(.91,.82,.65) * (.93 + .07 * tone);
	}
	// This profile bakes the blue sleeve cuffs and stockings into its
	// body atlas. Use the same linen and leather on both material slots.
	bool orchard = outfit == 9;
	if (orchard) {
		vec3 boot = vec3(.205,.118,.074);
		vec3 linen = vec3(.647,.695,.468);
		if (y < .568 && x < .165) {
			cloth = (y < .248 ? boot : vec3(.235,.282,.232)) * (.68+.47*tone);
			if (abs(y-.244)<.009) cloth = vec3(.46,.29,.135);
		} else if ((!skin || (x<.094 && y<.877) || cloth.b>cloth.r*1.04) && y<.921) {
			cloth = mix(vec3(.217,.304,.181),linen,smoothstep(.03,.78,tone));
			if (x>.085 && y<.734) cloth *= .76;
		}
	}
	if (((outfit >= 1 && outfit <= 5) || orchard) && x < .21) {
		bool baker = outfit == 1;
		bool joiner = outfit == 3;
		bool cafe = outfit == 5;
		float waist = joiner ? .669 : .697;
		float hem = baker ? .481 : (joiner ? .555 : .557);
		float edge = .073 + max(waist-y,.0) * (baker || outfit==2 || orchard ? .285 : .114);
		float top = joiner ? .808 : .839;
		bool band_front = abs(y-waist)<.014 && x < .125;
		bool panel = y>hem && y<waist && x<edge;
		bool bib = y>=waist && y<top && x<.064+(top-y)*.08;
		bool straps = y>=top && y<.913 && abs(x-(.054-(y-top)*.162))<.007;
		if (band_front || (z<-.012 && (panel || (!cafe && (bib || straps))))) {
			vec3 canvas = apron * (.815 + .205*tone);
			float stitch = band(x-edge+.007,.0015) + band(y-hem-.01,.0025);
			if (y>waist && y<top) {
				stitch = band(y-top+.005,.0015);
				if (length(vec2(x-.054,y-top+.009))<.0044) canvas=brass;
			}
			if (x<.054 && y<waist-.027 && y>waist-.093+.16*x) {
				canvas *= .85;
				stitch = band(y-waist+.034,.002) + band(x,.0015);
			}
			if (band_front) { canvas *= .69; stitch = band(abs(y-waist)-.009,.0015); }
			cloth=mix(canvas,baker || cafe ? vec3(.62,.27,.15) : brass,clamp(stitch*.8,0.,1.));
		}
	}
	if (outfit == 6 && y>.72 && y<.85) {
		float seam=band(y-.795,.009)+band(y-.775,.0025);
		cloth=mix(cloth,brass,seam*.86);
	}
	if (outfit == 7 && x<.05 && y>.679 && y<.84 && z<-.02) {
		float stud=length(vec2(x-.025,mod(y,.041)-.0205));
		if (stud<.0039) cloth=brass;
	}
	return cloth;
}

void fragment() {
	vec4 tex = texture(fabric, UV) * base;
	if (tex.a < cutoff) { discard; }
	vec3 c = tex.rgb;
	float luma = dot(c, vec3(.299, .587, .114));
	if (recolor > .0) {
		// Dark ink in the seams, a muted local dye in the midtones, linen highlights.
		vec3 weave = mix(vec3(.085, .135, .16), dye, smoothstep(.0, .78, luma));
		weave *= .64 + .45 * luma;
		c = mix(c, weave, recolor);
	}
	if (outfit>0) { c = workwear(c, luma); }
	if (hair) { c = mix(vec3(luma), c, .72); }
	// Preserve ink detail in shadows and a little warm bounce under the brow.
	c = mix(vec3(.12,.115,.115), c, skin ? .98 : .93);
	ALBEDO = c * (skin ? vec3(.966,.917,.882) : vec3(.97,.955,.92));
	EMISSION = c * (skin ? .115 : .085) * vec3(1.,.94,.88);
	ROUGHNESS = .92;
}
