shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float night=1.;
varying float pulse;
void vertex(){
 pulse=.79+.21*sin(TIME*2.7+MODEL_MATRIX[3].x*1.3+MODEL_MATRIX[3].z);
 // Round luminous beads never need more than two triangles, even on the tree.
 vec3 center=(VIEW_MATRIX*MODEL_MATRIX)[3].xyz;
 vec2 extent=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
 POSITION=PROJECTION_MATRIX*vec4(center+vec3(VERTEX.xy*extent*1.38,0.),1.);
}
void fragment(){
 float r=length(UV-.5);
 if(r>.43)discard;
 vec3 light=COLOR.rgb;
 if(!OUTPUT_IS_SRGB) light=pow(light,vec3(2.2));
 ALBEDO=pulse*mix(.16,1.,night)*light*(1.7-smoothstep(.22,.43,r));
}
