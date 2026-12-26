shader_type spatial;
render_mode unshaded;
void fragment(){
 vec3 hue=COLOR.rgb;
 if(!OUTPUT_IS_SRGB)hue=pow(hue,vec3(2.2));
 ALBEDO=hue*(COLOR.a>.5?2.75:.6);
}
