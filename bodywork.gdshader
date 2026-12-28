shader_type spatial;
render_mode cull_disabled;
#include "res://lacquer.gdshaderinc"
varying vec3 local;

uniform float grime=.08;
uniform float powder=.25;
uniform float front=0.0;
uniform float flank_l=0.;
uniform float flank_r=0.;
uniform float rear=0.0;
uniform vec3 paint:source_color;
varying float scuff;
void vertex(){
 local=VERTEX; local.y+=step(.5,MODEL_MATRIX[3].y)*.81;
 float dent=front*smoothstep(1.43,2.4,-VERTEX.z)+rear*smoothstep(1.43,2.4,VERTEX.z);
 float flank=(VERTEX.x<0.?flank_l:flank_r)*smoothstep(.64,.89,abs(VERTEX.x))*(1.-smoothstep(.4,1.8,abs(VERTEX.z)));
 float crease=sin(VERTEX.y*32.+VERTEX.z*6.)*sin(VERTEX.z*17.);
 VERTEX.x-=sign(VERTEX.x)*flank*(.156+.026*crease);
 NORMAL=normalize(NORMAL+vec3(dent*.24*crease,flank*.26*crease,dent*.08));
 scuff=max(dent,flank);
 VERTEX.z-=sign(VERTEX.z)*dent*.34;
 VERTEX.y+=dent*.072*sin(15.*VERTEX.x+10.*VERTEX.y);
}
void fragment(){
 ALBEDO=mix(paint,vec3(.105,.079,.065),scuff*.9);
 ROUGHNESS=.236+.53*scuff;
 METALLIC=.47;
 float fresnel=1.-clamp(dot(NORMAL,VIEW),0.,1.);
 vec3 city=reflect_city(NORMAL,VIEW,mat3(INV_VIEW_MATRIX),1.91);
 vec2 panel=vec2(local.x+local.z,local.y);
 float dust=texture(salt,panel*vec2(.36,.97)).b;
 float filth=(1.-smoothstep(.26,.64,local.y+.23*(dust-.55)))*smoothstep(.28,.76,dust);
 ALBEDO=mix(ALBEDO,vec3(.13,.105,.086),filth*(.28+grime*.72));
 ALBEDO*=.62+.38*smoothstep(.24,1.07,local.y);
 float salt_line=smoothstep(.54,.74,dust)*(1.-smoothstep(.34,.84,local.y));
 ALBEDO=mix(ALBEDO,vec3(.39,.364,.31),salt_line*.34);
 float scrape=scuff*smoothstep(.57,.74,texture(salt,panel*vec2(.47,6.4)).r);
 ALBEDO=mix(ALBEDO,vec3(.39,.36,.33),scrape);
 float cover=smoothstep(.64,.94,(INV_VIEW_MATRIX*vec4(NORMAL,0.)).y)*smoothstep(.73,1.,dust*.54+powder*.72);
 ALBEDO=mix(ALBEDO,vec3(.63,.7,.8),cover);
 ROUGHNESS+=.49*cover;
 METALLIC*=1.-cover;
 ROUGHNESS+=filth*.26+salt_line*.14;
 CLEARCOAT=.44*(1.-scuff)*(1.-filth);
 CLEARCOAT_ROUGHNESS=.26;
 EMISSION=city*(.115+.355*fresnel*fresnel)*(1.-filth)*(1.-scuff*.77);
}
