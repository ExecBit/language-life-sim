shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 tint : source_color;
uniform bool field = false;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float hash(vec2 p){
 vec3 q=fract(p.xyx*vec3(.113,.097,.109));
 q+=dot(q,q.zxy+31.7);
 return fract(q.x*(q.y+q.z));
}
float noise(vec2 p){
 vec2 a=floor(p),b=fract(p);
 b=b*b*(3.-2.*b);
 return mix(mix(hash(a),hash(a+vec2(1,0)),b.x),mix(hash(a+vec2(0,1)),hash(a+1.),b.x),b.y);
}
void fragment(){
 vec2 uv=world.xz;
 float grain=noise(uv*16.);
 float blocks=noise(uv*.12);
 vec3 c=tint*(.81+.12*grain+.091*blocks);
 if(field){
   float meadow=noise(uv*.034);
   c=mix(vec3(.30,.49,.28),vec3(.78,.74,.34),smoothstep(.15,.83,meadow));
   c*=.81+blocks*.18+.13*grain+.05*sin(uv.y*1.6+uv.x*.46);
 }
 ALBEDO=c;
 ROUGHNESS=1.;
}
