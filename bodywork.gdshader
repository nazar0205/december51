shader_type spatial;
uniform float front=0.0;
uniform float rear=0.0;
uniform vec3 paint:source_color;
varying float scuff;
void vertex(){
 float dent=front*smoothstep(1.43,2.4,-VERTEX.z)+rear*smoothstep(1.43,2.4,VERTEX.z);
 scuff=dent;
 VERTEX.z-=sign(VERTEX.z)*dent*.34;
 VERTEX.y+=dent*.072*sin(15.*VERTEX.x+10.*VERTEX.y);
}
void fragment(){
 ALBEDO=mix(paint,vec3(.105,.079,.065),scuff*.9);
 ROUGHNESS=.28+.53*scuff;
 METALLIC=.54;
}
