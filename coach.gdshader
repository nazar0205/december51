shader_type spatial;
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
 EMISSION=tint*lamp;
}
