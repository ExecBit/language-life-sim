shader_type spatial;
render_mode specular_disabled;
#include "tresses.gdshaderinc"

// UV tiles share one draw per skinned surface. 0 clothes and ink, 1 face,
// 2 eye, 3 short locks, 4 trailing locks, 5 woven trims, 6 inner lip.
void vertex() {
	VERTEX += hair_offset(UV, TIME);
}

float circle(vec2 q,float radius) {
	return 1.0 - smoothstep(radius - .036, radius + .036, length(q));
}

vec3 iris(vec2 uv,vec3 hue) {
	// All detail stays within the animated eyelid rails, including in profile.
	vec2 p = (uv - vec2(.5,.526)) * vec2(3.44,3.28);
	float r = length(p);
	vec3 paper = mix(vec3(1.,.965,.99),vec3(.69,.66,.82),smoothstep(.2,.8,p.y));
	vec3 dye = mix(vec3(.12,.068,.208),hue,(1.-smoothstep(-.38,.72,p.y)));
	dye = mix(dye,vec3(.105,.078,.176),smoothstep(.73,.92,r));
	dye += (.21 + .31*hue) * circle(p+vec2(.0,.56),.272);
	dye = mix(dye,vec3(.098,.059,.19),circle((p-vec2(.0,.07))*vec2(1.25,1.),.446));
	dye += vec3(.24,.17,.1)*circle(p-vec2(.0,-.483),.129);
	dye += vec3(.82,.92,1.)*circle(p-vec2(.28,.29),.219);
	dye += vec3(.96,.91,.85)*circle(p+vec2(.43,.29),.107);
	return mix(paper,clamp(dye,vec3(0.),vec3(1.)),circle(p,.945));
}

void fragment() {
	vec3 dye = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.0 / 2.2));
	float tile=floor(UV.x);
	vec2 uv=vec2(fract(UV.x),UV.y);
	if (tile == 1.0) {
		dye *= mix(vec3(1.,.79,.815),vec3(1.),smoothstep(.175,.298,uv.y));
		vec2 blush=(vec2(abs(uv.x-.5),uv.y)-vec2(.215,.426))*vec2(7.,15.);
		dye=mix(dye,vec3(.995,.33,.365),.157*(1.-smoothstep(.03,1.,length(blush))));
	} else if (tile == 2.0) {
		dye=iris(uv,dye);
	} else if (tile == 3.0 || tile == 4.0) {
		float x=uv.x*2.-1.;
		float streak=sin(x*6.5+uv.y*2.7);
		float y=uv.y+.035*x*x+.014*streak;
		float line=1.-smoothstep(.021,.065,abs(y-.644));
		float gloss=line*(.15+.073*streak);
		dye*=.95+.044*streak+.09*smoothstep(.3,.76,y);
		dye+=gloss*vec3(1.,.82,1.)+.027*pow(max(0.,streak),8.);
	} else if (tile == 5.0) {
		float col=abs(fract(uv.x*12.)-.5);
		float border=abs(uv.y-.49);
		float stitch=1.-smoothstep(.12,.19,col+border*2.05);
		dye=mix(dye,vec3(1.,.85,.54),.85*stitch);
	} else if (tile == 6.0) {
		float tongue = 1.0 - smoothstep(.33,.51,length((uv - vec2(.5,-.06))*vec2(1.43,1.)));
		dye=mix(dye*.84,vec3(.96,.465,.511),tongue);
	}
	ALBEDO=OUTPUT_IS_SRGB?dye:pow(dye,vec3(2.2));
	// Soft fill preserves eyes in the shade of interior walls.
	EMISSION=ALBEDO*((tile==2.)?.19:((tile==1.)?.103:.036));
}

void light() {
	float ndl=dot(NORMAL,LIGHT);
	float band=.084+.49*smoothstep(.04,.087,ndl)+.29*smoothstep(.67,.719,ndl);
	if (UV.x>=1. && UV.x<3.) band=.24+.39*smoothstep(-.13,-.04,ndl);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * band / PI;
}
