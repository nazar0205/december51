shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,fog_disabled;
uniform float night=1.;
void vertex(){
 vec3 anchor=(VIEW_MATRIX*MODEL_MATRIX[3]).xyz;
 float radius=length(MODEL_MATRIX[0].xyz);
 anchor.z+=.28;
 MODELVIEW_MATRIX=mat4(vec4(radius,0,0,0),vec4(0,radius,0,0),vec4(0,0,1,0),vec4(anchor,1.));
}
void fragment(){
 vec2 uv=UV*2.-1.;
 float r2=dot(uv,uv);
 float lobe=max(0.,1.-r2);
 ALBEDO=vec3(1.,.559,.204);
 // Narrow core and broad low-intensity bloom without a full-frame blur.
 float halo=lobe*lobe*(.62/(1.+r2*38.)+.082/(1.+r2*5.));
 ALPHA=night*halo*(1.-smoothstep(24.,45.,length(VERTEX)));
}
