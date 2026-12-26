shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment(){
 vec2 p=abs(UV*2.-1.);
 float d=length(p*p);
 ALBEDO=vec3(.012,.017,.031);
 ALPHA=.62*(1.-smoothstep(.06,1.,d));
}
