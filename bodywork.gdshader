shader_type spatial;
uniform float front=0.0;
uniform float flank_l=0.;
uniform float flank_r=0.;
uniform float rear=0.0;
uniform vec3 paint:source_color;
varying float scuff;
void vertex(){
 float dent=front*smoothstep(1.43,2.4,-VERTEX.z)+rear*smoothstep(1.43,2.4,VERTEX.z);
 float flank=(VERTEX.x<0.?flank_l:flank_r)*smoothstep(.64,.89,abs(VERTEX.x))*(1.-smoothstep(.4,1.8,abs(VERTEX.z)));
 VERTEX.x-=sign(VERTEX.x)*flank*.156;
 scuff=max(dent,flank);
 VERTEX.z-=sign(VERTEX.z)*dent*.34;
 VERTEX.y+=dent*.072*sin(15.*VERTEX.x+10.*VERTEX.y);
}
void fragment(){
 ALBEDO=mix(paint,vec3(.105,.079,.065),scuff*.9);
 ROUGHNESS=.28+.53*scuff;
 METALLIC=.54;
}
