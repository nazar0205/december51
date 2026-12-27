shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment(){
 vec2 p=abs(UV*2.-1.);
 float d=length(p*p);
 ALBEDO=vec3(.012,.017,.031);
 float core=1.-smoothstep(.19,.86,d);
 float feather=1.-smoothstep(.17,1.1,d);
 ALPHA=.55*core+.28*feather;
}
