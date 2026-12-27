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
 float patina=.79+.23*fleck.r+.24*fibre;
 if(abs(pos.x)>4.91 || abs(pos.z)>3.92){
   patina*=1.-.076*seam;
 }
 ALBEDO=pigment*patina*mix(.56,1.,smoothstep(.0,.32,pos.y));
 ROUGHNESS=.85-.23*fibre-metal*.28;
 METALLIC=metal;
 EMISSION=pigment*light;
}
