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
 // Pools of light on the back wall follow the two pendants.
 vec2 cone=vec2(abs(UV.x-.5)-.224,UV.y-.42);
 float pool=1./(1.+dot(cone*vec2(54.,7.),cone));
 vec3 tungsten=mix(vec3(.86,.91,1.),vec3(1.,.86,.68),night);
 ALBEDO=interior*shade*(vec3(.69)+night*.51+tungsten*pool*(.32+.94*night));
}
