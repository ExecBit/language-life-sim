shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform int kind = 0;
uniform float evening = 0.;
uniform vec3 tint : source_color = vec3(1.);
varying vec3 world;
varying vec3 normal_world;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 normal_world=MODEL_NORMAL_MATRIX*NORMAL;
}
float hash(vec2 p){
 vec3 p3=fract(p.xyx*vec3(.1031,.1030,.0973));
 p3+=dot(p3,p3.yzx+33.33);
 return fract((p3.x+p3.y)*p3.z);
}
float noise(vec2 p){
 vec2 a=floor(p),b=fract(p); b=b*b*(3.-2.*b);
 return mix(mix(hash(a),hash(a+vec2(1,0)),b.x),mix(hash(a+vec2(0,1)),hash(a+1.),b.x),b.y);
}
void fragment(){
 vec2 uv=world.xz;
 vec3 c=tint;
 if(kind==0){
   uv=abs(normal_world.y)>.6?world.xz:vec2(world.x+world.z,world.y);
   c=pow(COLOR.rgb,vec3(.53))*.84;
   c*=.86+.07*noise(uv*1.6)+.061*noise(uv*26.)+.055*noise(uv*6.);
   c*=mix(.65,1.,smoothstep(.0,.68,world.y));
   if(c.b>c.r*1.14 && c.b>.46){
     c+=.073*sin((uv.x+uv.y*.6)*4.);
     EMISSION=.12*c+vec3(.69,.46,.17)*evening;
   }
 }else{
   vec2 grid=uv*(kind==1?vec2(2.6,4.2):kind==2?vec2(.55,4.83):vec2(2.4));
   if(kind==1){grid+=.09*vec2(noise(uv*11.),noise(uv*8.));}
   if(kind<3){grid.x+=mod(floor(grid.y),2.)*.5;}
   vec2 f=abs(fract(grid)-.5);
   float edge=kind==2?max(f.y,f.x*1.064-.036):kind==1?length(max(vec2(0.),f-.28))+.28:max(f.x,f.y);
   float aa=clamp(fwidth(edge)*.67,.008,.15);
   float line=smoothstep(.454-aa,.486+aa,edge);
   float grain=noise(uv*(kind==2?vec2(2.6,44.):vec2(34.)));
   float h=hash(floor(grid));
   c*=.67+.16*h+.13*grain+.08*noise(uv*.61);
   if(kind==3 && mod(floor(grid.x)+floor(grid.y),2.)>.5){c*=vec3(.62,.81,.87);}
   c*=1.-line*.26;
   c+=.07*smoothstep(.35,.47,edge)*(1.-line);
 }
 ALBEDO=c;
 ROUGHNESS=.92;
}
