shader_type spatial;
#include "res://lacquer.gdshaderinc"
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
 local=VERTEX;
 snowcap=float(key==6);
 tint=paint;
 metal=.45;
 gloss=.31;
 lamp=0.;
 if(key==1){ tint=vec3(.46,.46,.42); metal=.74; gloss=.22; }
 if(key==2){ tint=vec3(.01,.01,.018); metal=0.; gloss=.85; }
 if(key==3){ tint=vec3(.037,.068,.084); metal=.32; gloss=.19; }
 if(key==4){
  tint=vec3(.82,.76,.58); metal=0.; gloss=.5;
  if(VERTEX.z< -2.){ lamp=2.*lamps; tint=vec3(1.,.72,.38); }
 }
 if(key==5){ tint=vec3(.42,.015,.006); lamp=.36*lamps+braking*6.; metal=.1; }
 if((key==5 || (key==4 && VERTEX.z< -2.)) && signal_side*VERTEX.x>.4){ tint=vec3(1.,.28,.018); lamp=5.; }
 if(key==6){ tint=vec3(.55,.65,.76); metal=0.; gloss=.85; }
}
void fragment(){
 ALBEDO=tint;
 METALLIC=metal;
 ROUGHNESS=gloss;
 float fresnel=1.-clamp(dot(NORMAL,VIEW),0.,1.);
 float chrome=smoothstep(.57,.74,metal);
 vec3 city=vec3(0.);
 if(metal>.28) city=reflect_city(NORMAL,VIEW,mat3(INV_VIEW_MATRIX),1.36-chrome*.6);
 float dust=texture(salt,local.xz*.8+local.y*.79).b;
 ALBEDO*=1.+snowcap*(dust-.82)*.87;
 ALBEDO=mix(ALBEDO,vec3(.105,.091,.072),.43*(1.-smoothstep(.27,.57,local.y))*dust);
 EMISSION=tint*lamp+city*(.078+.51*chrome+.317*fresnel*fresnel);
}
