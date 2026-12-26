shader_type spatial;
uniform sampler2D weave: filter_linear_mipmap,repeat_enable;
uniform vec3 pigment: source_color;
uniform float leather=0.0;
void fragment(){
 vec4 thread=texture(weave,UV*.79);
 float edge=1.-clamp(dot(NORMAL,VIEW),0.,1.);
 vec2 xy=(thread.rg-.5)*(1.-.7*leather);
 NORMAL_MAP=vec3(.5+xy,1.);
 NORMAL_MAP_DEPTH=.79;
 ALBEDO=pigment*(.49+.71*thread.a);
 ROUGHNESS=mix(thread.b,.27+.16*thread.a,leather);
 AO=thread.a;
 RIM=.24*(1.-leather);
 RIM_TINT=.55;
 EMISSION=pigment*(.046+.115*edge*edge);
}
