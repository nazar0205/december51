shader_type spatial;
uniform sampler2D weave: filter_linear_mipmap,repeat_enable;
uniform vec3 wool:source_color;
uniform vec3 hair:source_color;
uniform float soften;
uniform vec2 expression;
uniform vec3 scarf:source_color;
uniform vec3 skin:source_color;
uniform sampler2D complexion:source_color,filter_linear_mipmap;
varying vec3 tint;
varying float face;
varying float fold;
void vertex(){
 int key=int(round(COLOR.r*10.0));
 face=key==1?1.:0.;
 fold=0.;
 if(key==2 || key==3 || key==9){
  fold=sin(43.*VERTEX.x+1.12*sin(17.*VERTEX.y)+14.*VERTEX.z);
  VERTEX+=NORMAL*fold*.0016;
 }
 vec3 c=vec3(.024,.019,.018);
 if(key==1){
  c=skin;
  float jaw=(1.-smoothstep(.0,.046,abs(VERTEX.x)))*smoothstep(.09,.12,VERTEX.z);
  float mouth=jaw*(1.-smoothstep(.003,.035,abs(VERTEX.y-1.602)));
  VERTEX.y-=mouth*(.007*expression.x+.004*expression.y);
  VERTEX.y+=jaw*.003*expression.y*(1.-smoothstep(.003,.019,abs(VERTEX.y-1.69)));
 }
 if(key==2)c=wool;
 if(key==3)c=mix(wool,vec3(.022,.021,.028),.59);
 if(key==4)c=scarf;
 if(key==5)c=vec3(.72,.61,.45);
 if(key==6)c=vec3(.047,.023,.016);
 if(key==7)c=hair*(.82+.24*max(0.,NORMAL.y)+.07*sin(164.*VERTEX.x+22.*VERTEX.y));
 if(key==8)c=vec3(.35,.21,.08);
 if(key==9)c=wool*1.35;
 tint=c*COLOR.g;
}
void fragment(){
 if(face>.5){
  vec3 tone=texture(complexion,UV).rgb;
  vec3 complexion_tone=mix(tone*skin*3.,tone,.54)*.93;
  ALBEDO=mix(mix(complexion_tone,skin,soften*.6),vec3(.37,.04,.05),COLOR.b*.65);
 }else{
   vec4 fibres=texture(weave,UV*.79);
   ALBEDO=tint*(.54+.58*fibres.a+.092*fold);
 }
 float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
 ROUGHNESS=mix(.92,.56,face);
 SPECULAR=.17+.16*face;
 ALBEDO*=1.+.14*edge*(1.-face);
 RIM=.15;
 EMISSION=tint*(.027+.063*edge);
}
