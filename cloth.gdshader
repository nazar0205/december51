shader_type spatial;
uniform sampler2D weave: filter_linear_mipmap,repeat_enable;
uniform vec3 pigment: source_color;
uniform float leather=0.0;
varying float ridge;
varying float dust;
void vertex(){
 vec3 p=VERTEX;
 float hem=1.-smoothstep(.88,1.27,p.y);
 float crease=sin(39.*p.x+sin(11.*p.y+4.*p.z)*.84);
 ridge=(.64*crease+.36*sin(p.y*49.+p.x*18.))*(.36+.64*hem);
 VERTEX+=NORMAL*(.0038*ridge*(1.-leather));
 dust=smoothstep(.43,.88,NORMAL.y)*smoothstep(1.22,1.38,p.y);
}
void fragment(){
 vec4 thread=texture(weave,UV*.79);
 float edge=1.-clamp(dot(NORMAL,VIEW),0.,1.);
 vec2 xy=(thread.rg-.5)*(1.-.7*leather);
 NORMAL_MAP=vec3(.5+xy,1.);
 NORMAL_MAP_DEPTH=.79;
 ALBEDO=pigment*(.49+.71*thread.a);
 ALBEDO*=.926+.22*ridge+.115*edge*edge*(1.-leather);
 ALBEDO+=vec3(.064,.087,.113)*dust*smoothstep(.73,.96,thread.a);
 ROUGHNESS=mix(thread.b,.27+.16*thread.a,leather);
 AO=clamp(thread.a+.095*ridge,.21,1.);
 RIM=.34*(1.-leather);
 RIM_TINT=.55;
 EMISSION=pigment*(.046+.115*edge*edge);
}
