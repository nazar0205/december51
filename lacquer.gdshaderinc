// Planar angle about the car plus elevation, roughness blurred by mipmaps.
uniform sampler2D avenue : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D salt : repeat_enable,filter_linear_mipmap;
vec3 reflect_city(vec3 n,vec3 v,mat3 view_to_world,float blur){
 vec3 r=view_to_world*reflect(-v,n);
 vec2 uv=vec2(atan(r.z,r.x+.00001)*.159155+.5,.531-.46*r.y);
 return textureLod(avenue,uv,blur).rgb;
}
