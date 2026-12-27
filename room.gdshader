shader_type spatial;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform sampler2D veneer : repeat_enable,filter_linear_mipmap;
uniform sampler2D plan : repeat_disable,filter_linear_mipmap;
uniform vec3 pigment : source_color;
uniform float metal=0.;
uniform float light=0.;
uniform bool shop=false;
uniform bool timber=false;
varying vec3 pos;
varying vec3 normal;
void vertex(){
 pos=VERTEX;
 normal=abs(NORMAL);
}
void fragment(){
 vec2 uv=normal.y>.65?pos.xz:vec2(pos.x+pos.z,pos.y);
 vec3 fleck=texture(grain,uv*.62).rgb;
 vec3 pores=texture(veneer,uv*vec2(.385,.81)+fleck.r*.009).rgb;
 float fibre=pores.g;
 float patina=.61+.37*fleck.b+.28*fibre;
 vec3 color=mix(pigment,vec3(dot(pigment,vec3(.27,.58,.15))),.235);
 float wall=max(abs(pos.x)-4.87,abs(pos.z)-3.87);
 float floor_mask=1.-smoothstep(.0,.54,pos.y);
 if(timber){
    patina*=.37+1.06*pores.r+.16*pores.b;
    color*=vec3(.74,.705,.678);
 }
 if(pos.y<.044 && normal.y>.9){
  vec3 field=texture(plan,pos.xz/vec2(10.,8.)+.5).rgb;
  float occlusion=shop?field.g:field.r;
  patina*=occlusion;
  if(!shop && pos.y>.009 && abs(pos.x)<1.76 && abs(pos.z-.34)<1.94){
   color=mix(vec3(.108,.025,.02),vec3(.39,.237,.101),field.b);
   patina*=.43+fibre;
  }
 }
 if(wall>0.){
   float border=max(0.,cos(uv.x*38.));
   float brocade=smoothstep(.45,.94,cos(uv.x*37.)*cos(uv.y*28.));
   patina*=1.-.11*border-.218*brocade;
   patina*=.53+.47*smoothstep(.04,.44,min(3.21-pos.y,abs(pos.y-1.05)));
   patina*=.71+.29*smoothstep(.08,.81,min(5.-abs(pos.x),4.-abs(pos.z)));
 }
 ALBEDO=color*patina;
 AO=clamp(.53+.37*pores.b+.28*fleck.b-.17*floor_mask,.24,1.);
 ROUGHNESS=.89-.24*fibre-metal*.28-(timber?.21:0.);
 METALLIC=metal;
 EMISSION=pigment*light;
}
