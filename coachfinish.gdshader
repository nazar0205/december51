shader_type spatial;
render_mode cull_disabled;
#include "res://lacquer.gdshaderinc"
uniform float powder=.25;
uniform bool snow=false;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 vec3 spec=reflect_city(NORMAL,VIEW,mat3(INV_VIEW_MATRIX),.64);
 float dirt=texture(salt,local.xz*.87).b;
 if(snow && dirt>.31+.68*powder)discard;
 ALBEDO=snow?vec3(.67,.745,.87)*(.37+.62*dirt):vec3(.34,.36,.38);
 ROUGHNESS=snow?.76:.19;
 METALLIC=snow?0.:.84;
 EMISSION=snow?vec3(0.):spec*.43;
}
