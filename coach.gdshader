shader_type spatial;
#include "res://lacquer.gdshaderinc"
uniform int flats=0;
uniform int blown=0;
uniform float powder=.25;
uniform float wear=0.;
uniform vec4 damage_panels=vec4(0.);
uniform int detached=0;
varying float lost_bumper;
varying float panel_damage;
varying vec3 local;
varying float snowcap;
uniform vec3 paint:source_color;
uniform float lamps=1.;
uniform float signal_side=0.;
uniform float braking=0.0;
varying vec3 tint;
varying float metal;
varying float gloss;
varying float lamp;
void vertex(){
 int key=int(round(COLOR.r*10.0));
 if(flats!=0){
  int wheel=int(round(COLOR.g*5.))-1;
  if(wheel>=0){
   if((flats & (1<<wheel))!=0){
    VERTEX.y=max(.008,VERTEX.y-.082);
    VERTEX.x+=sign(VERTEX.x)*.04*(1.-smoothstep(.015,.102,VERTEX.y));
   }
  }else{
   int corner=(VERTEX.z>0.?2:0)+(VERTEX.x>0.?1:0);
   if((flats & (1<<corner))!=0)VERTEX.y-=.04*smoothstep(.0,.73,abs(VERTEX.x))*smoothstep(.0,1.46,abs(VERTEX.z));
  }
 }
 float front=damage_panels.x*smoothstep(1.54,2.38,-VERTEX.z);
 float rear=damage_panels.y*smoothstep(1.54,2.38,VERTEX.z);
 float side=(VERTEX.x<0.?damage_panels.z:damage_panels.w)*smoothstep(.55,.89,abs(VERTEX.x))*(1.-smoothstep(.6,1.8,abs(VERTEX.z)));
 panel_damage=max(max(front,rear),side);
 lost_bumper=float(key==1 && VERTEX.y<.65 && abs(VERTEX.z)>2.12 && ((VERTEX.z<0. && (detached & 1)!=0)||(VERTEX.z>0. && (detached & 2)!=0)));
 VERTEX.z+=.37*(front-rear);
 VERTEX.x-=sign(VERTEX.x)*side*.16;
 VERTEX.y+=.19*max(front,rear)*smoothstep(.42,.88,VERTEX.y);
 local=VERTEX;
 snowcap=float(key==6);
 tint=paint;
 metal=.45;
 gloss=.31;
 lamp=0.;
 if(key==1){ tint=vec3(.46,.46,.42); metal=.74; gloss=.22; }
 if(key==2){ tint=vec3(.01,.01,.018); metal=0.; gloss=.85; }
 if(key==3){ tint=vec3(.244,.085,.039); metal=.035; gloss=.6; }
 if(key==4){
  tint=vec3(.82,.76,.58); metal=0.; gloss=.5;
  if(VERTEX.z< -2.){ lamp=2.*lamps; tint=vec3(1.,.72,.38); }
 }
 if(key==5){ tint=vec3(.42,.015,.006); lamp=.36*lamps+braking*6.; metal=.1; }
 if((key==5 || (key==4 && VERTEX.z< -2.)) && signal_side*VERTEX.x>.4){ tint=vec3(1.,.28,.018); lamp=5.; }
 if(key==4 && VERTEX.z< -2. && (blown & (VERTEX.x>0.?2:1))!=0){lamp=0.;tint=vec3(.025,.027,.032);}
 if(key==7){
  tint=VERTEX.y>1.267 && VERTEX.y<1.41?vec3(.34,.174,.098):vec3(.038,.031,.024);
  metal=0.; gloss=.82;
 }
 if(key==6){ tint=vec3(.55,.65,.76); metal=0.; gloss=.85; }
}
void fragment(){
 if(lost_bumper>.99)discard;
 ALBEDO=tint*(1.-panel_damage*.57);
 METALLIC=metal;
 ROUGHNESS=gloss;
 float fresnel=1.-clamp(dot(NORMAL,VIEW),0.,1.);
 float chrome=smoothstep(.57,.74,metal);
 vec3 city=vec3(0.);
 if(metal>.28) city=reflect_city(NORMAL,VIEW,mat3(INV_VIEW_MATRIX),2.05-chrome*1.14);
 float dust=texture(salt,local.xz*.8+local.y*.79).b;
 if(snowcap>.5 && dust>.31+.68*powder)discard;
 ALBEDO*=1.+snowcap*(dust-.82)*.87;
 ALBEDO=mix(ALBEDO,vec3(.105,.091,.072),.43*(1.-smoothstep(.27,.57,local.y))*dust);
 ROUGHNESS+=.17*dust*(1.-smoothstep(.19,.85,local.y));
 float road_spray=(1.-smoothstep(.32,.89,local.y))*smoothstep(.46,.69,dust);
 ALBEDO=mix(ALBEDO,vec3(.31,.28,.24),.32*road_spray);
 float enamel=step(.31,metal)*(1.-chrome)*(1.-road_spray)*(1.-panel_damage);
 CLEARCOAT=.44*enamel;
 CLEARCOAT_ROUGHNESS=.23;
 SPECULAR=.26+.27*chrome;
 EMISSION=tint*lamp+city*(.107+.33*chrome+.356*fresnel*fresnel);
}
