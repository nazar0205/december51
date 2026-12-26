shader_type spatial;
uniform float night=1.;
uniform sampler2D rooms : filter_linear_mipmap,repeat_disable;
varying flat vec2 cell;

void vertex(){
 vec3 p=MODEL_MATRIX[3].xyz;
 float idx=floor(fract(dot(p,vec3(.373,.231,.517)))*8.);
 cell=vec2(mod(idx,4.),floor(idx*.25));
}
void fragment(){
 vec2 uv=UV*.93+.035;
 vec3 tint=COLOR.rgb;
 if (!OUTPUT_IS_SRGB) tint=pow(tint,vec3(2.2));
 float grazing=1.-clamp(dot(NORMAL,VIEW),0.,1.);
 float value=texture(rooms,(uv+cell)*vec2(.25,.5)).r;
 float rim=1.-smoothstep(.0,.17,min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)));
 ALBEDO=mix(tint*.16,vec3(.26,.32,.38),rim*.45);
 EMISSION=night*tint*value*(1.12-.46*grazing)+vec3(.057,.092,.15)*grazing*grazing;
 ROUGHNESS=.18+.31*rim;
}
