shader_type spatial;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform vec3 pigment : source_color;
uniform float metal=0.;
uniform float light=0.;
varying vec3 pos;
varying vec3 normal;
void vertex(){
 pos=VERTEX;
 normal=abs(NORMAL);
}
void fragment(){
 vec2 uv=normal.y>.65?pos.xz:vec2(pos.x+pos.z,pos.y);
 vec3 fleck=texture(grain,uv*.41).rgb;
 float fibre=texture(grain,uv*vec2(.31,3.)+fleck.r*.018).g;
 float seam=smoothstep(.86,.99,cos(uv.x*38.0));
 float patina=.64+.29*fleck.r+.35*fibre;
 if(pos.y<.04 && normal.y>.9){
  float wood=sin(uv.y*250.+13.*fleck.g+2.7*sin(uv.x*4.+uv.y*7.));
  patina*=.87+.09*wood+.07*fibre;
  patina*=.67+.33*smoothstep(.02,.59,min(5.-abs(pos.x),4.-abs(pos.z)));
 }
 if(abs(pos.x)>4.91 || abs(pos.z)>3.92){
   float brocade=smoothstep(.73,.97,cos(uv.x*37.)*cos(uv.y*28.));
   patina*=1.-.13*seam-.128*brocade;
   patina*=.64+.36*smoothstep(.04,.44,min(3.21-pos.y,abs(pos.y-1.05)));
 }
 ALBEDO=pigment*patina*mix(.56,1.,smoothstep(.0,.32,pos.y));
 ROUGHNESS=.85-.23*fibre-metal*.28;
 METALLIC=metal;
 EMISSION=pigment*light;
}
