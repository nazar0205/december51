shader_type spatial;
render_mode unshaded;
uniform sampler2D shelves : source_color, filter_linear_mipmap,repeat_disable;
uniform float night=1.;
varying flat vec2 cell;
void vertex(){
 vec3 p=MODEL_MATRIX[3].xyz;
 float idx=mod(floor((p.z+44.)/9.)+step(0.,p.x)*3.,8.);
 cell=vec2(mod(idx,4.),floor(.25*idx));
}
void fragment(){
 vec2 uv=UV*.976+.012;
 vec3 interior=texture(shelves,(cell+uv)*vec2(.25,.5)).rgb;
 vec2 edge=min(UV,1.-UV);
 float shade=.49+.51*smoothstep(.0,.11,min(edge.x,edge.y));
 ALBEDO=interior*shade*mix(.73,1.56,night);
}
