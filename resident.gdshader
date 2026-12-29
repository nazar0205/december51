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
uniform bool close_view=false;
uniform vec3 eyes;
uniform vec2 drape;
uniform float grey=0.;
uniform vec3 iris:source_color=vec3(.23,.36,.33);
varying float ocular;
varying float face;
varying float fold;
void vertex(){
 int key=int(round(COLOR.r*(close_view?20.0:10.0)));
 ocular=key==11?1.:0.;
 if(key==12){
  float tail=1.-smoothstep(1.13,1.48,VERTEX.y);
  VERTEX.x+=tail*drape.x;
  VERTEX.z+=tail*drape.y;
 }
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
 if(key==4 || key==12)c=scarf;
 if(key==12)c*=.91+.14*sin(23.*UV.x);
 if(key==5)c=vec3(.72,.61,.45);
 if(key==6)c=vec3(.047,.023,.016);
 if(key==7)c=mix(hair,vec3(.32,.30,.28),grey)*(.82+.24*max(0.,NORMAL.y)+.07*sin(164.*VERTEX.x+22.*VERTEX.y));
 if(key==8)c=vec3(.35,.21,.08);
 if(key==9)c=wool*1.35;
 tint=c*COLOR.g;
}
void fragment(){
 if(ocular>.5){
  vec2 q=UV*2.-1.;
  float lid=abs(q.y+.13*q.x*q.x)-(.74-.89*eyes.z);
  vec2 v=(q-eyes.xy)*vec2(1.95,1.);
  float d=length(v)*.84;
  vec3 colour=mix(iris,vec3(.009,.007,.006),1.-smoothstep(.26,.32,d));
  colour+=vec3(.77)*(1.-smoothstep(.04,.15,length(v-vec2(-.18,.21))));
  colour=mix(colour,vec3(.56,.51,.45),smoothstep(.52,.61,d));
  ALBEDO=mix(colour,skin*.86,smoothstep(-.05,.05,lid));
  ALBEDO*=(.36+.64*smoothstep(.0,.15,abs(lid)))*(.74+.26*smoothstep(-.4,.15,q.y));
 }else if(face>.5){
  vec3 tone=texture(complexion,UV).rgb;
  if(close_view){
   tone=mix(tone,textureLod(complexion,UV,2.3).rgb,vec3(.34,.18,.07));
  }
  BACKLIGHT=tone*vec3(.37,.13,.06);
  float warmth=clamp((tone.r-tone.b)*1.6,0.,1.);
  tone*=mix(vec3(.94,.96,1.),vec3(1.08,.98,.90),warmth);
  vec3 complexion_tone=mix(tone*skin*3.,tone,.54)*.93;
  ALBEDO=mix(mix(complexion_tone,skin,soften*.6),vec3(.37,.04,.05),COLOR.b*.65);
 }else{
   vec4 fibres=texture(weave,UV*.79);
   ALBEDO=tint*(.49+.66*fibres.a+.123*fold);
   if(close_view) NORMAL=normalize(NORMAL+vec3(fibres.rg-.5,0.)*.095);
 }
 float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
 ROUGHNESS=mix(mix(.92,.56,face),.31,ocular);
 SPECULAR=.17+.16*face;
 ALBEDO*=1.+.14*edge*(1.-face);
 RIM=.15;
 EMISSION=tint*(.027+.063*edge);
}

