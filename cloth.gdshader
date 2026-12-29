shader_type spatial;
uniform sampler2D weave: filter_linear_mipmap,repeat_enable;
uniform vec3 pigment: source_color;
uniform vec2 stains;
varying float hemline;
uniform float leather=0.0;
varying float ridge;
varying float dust;
void vertex(){
 vec3 p=VERTEX;
 hemline=1.-smoothstep(.11,.67,p.y);
 float hem=1.-smoothstep(.88,1.27,p.y);
 float crease=sin(39.*p.x+sin(11.*p.y+4.*p.z)*.84);
 float lapel=1.-smoothstep(.0,.017,abs(abs(p.x)-.087-.23*(p.y-1.23)));
 float seam=lapel*smoothstep(1.12,1.21,p.y)*(1.-smoothstep(1.42,1.52,p.y))*smoothstep(.11,.16,p.z);
 ridge=(.64*crease+.36*sin(p.y*49.+p.x*18.))*(.36+.64*hem);
 ridge+=.78*seam;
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
 float snow=stains.x*dust*smoothstep(.35,.85,thread.a);
 float mud=stains.y*hemline*smoothstep(.26,.68,thread.r);
 ALBEDO=mix(ALBEDO,vec3(.138,.089,.059),mud*.76);
 ALBEDO=mix(ALBEDO,vec3(.65,.71,.79),snow*.69);
 ROUGHNESS=mix(thread.b,.27+.16*thread.a,leather);
 AO=clamp(thread.a+.095*ridge,.21,1.);
 RIM=.34*(1.-leather);
 RIM_TINT=.55;
 EMISSION=pigment*(.046+.115*edge*edge);
}
