shader_type spatial;
render_mode specular_schlick_ggx,cull_disabled;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 uv=world.xz;
 float swell=sin(uv.y*5.+sin(uv.x*2.7+TIME)+TIME*1.1);
 float ripple=sin(uv.x*8.1-uv.y*4.3+TIME*1.3)+sin(uv.y*15.+TIME*1.4);
 float foam=smoothstep(1.48,1.77,swell+ripple*.46);
 float rim=smoothstep(3.35,3.98,abs(uv.x))*(1.-step(32.,uv.y))*(1.-smoothstep(42.,60.,abs(uv.x)));
 float distant=smoothstep(.15,.83,length(fwidth(uv)));
 foam*=1.-distant;
 ripple*=1.-distant;
 swell=mix(swell,.22*sin(uv.y*.6+uv.x*.47+TIME),distant);
 ALBEDO=mix(vec3(.067,.37,.45),vec3(.22,.62,.65),.4+swell*.24+ripple*.052)+vec3(.36,.44,.38)*foam+vec3(.09,.16,.12)*rim;
 ROUGHNESS=.32;
}
