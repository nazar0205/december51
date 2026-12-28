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
 EMISSION=night*mix(tint,vec3(1.,.51,.19),.19)*value*(1.34-.46*grazing)+vec3(.057,.092,.15)*grazing*grazing;
 float rail=1.-smoothstep(.017,.036,min(abs(UV.x-.5),abs(UV.y-.43)));
 float frame=max(rail,1.-smoothstep(.018,.042,min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y))));
 if(tint.r<.001){ALBEDO=vec3(.043,.079,.13)+value*.042;EMISSION=vec3(.041,.062,.1)*(.38+grazing);}
 EMISSION*=1.-frame; ALBEDO=mix(ALBEDO,vec3(.054,.034,.028),frame);
 float condensed=smoothstep(.42,.91,rim+.17*value);
 ALBEDO+=vec3(.06,.074,.09)*condensed*(1.-frame);
 ROUGHNESS=.235+.38*rim;
 SPECULAR=.35-.16*frame;
}
