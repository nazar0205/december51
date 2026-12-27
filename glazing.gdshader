shader_type spatial;
render_mode depth_draw_never;
uniform sampler2D city : source_color, repeat_enable,filter_linear_mipmap;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;

// Thin glass in front of the physical displays. The sky provides specular light.
void fragment(){
 vec2 d=min(UV,vec2(1.)-UV);
 float n=texture(grain,UV*vec2(.73,.59)).b;
 float rim=1.-smoothstep(.0,.13,min(d.x,d.y)+.08*(n-.55));
 float streak=texture(grain,UV*vec2(3.2,.23)).b;
 float frost=clamp(rim*(n+.18)+.21*smoothstep(.6,.81,streak),0.,1.);
 float grazing=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
 ALBEDO=mix(vec3(.095,.16,.24),vec3(.54,.65,.76),frost);
 ROUGHNESS=.085+.46*frost;
 SPECULAR=.78;
 vec3 r=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
 vec2 pano=vec2(atan(r.z,r.x+.00001)*.159155+.5,.531-.46*r.y);
 EMISSION=textureLod(city,pano,1.53).rgb*(.84+.77*grazing);
 ALPHA=.144+.24*frost+.23*grazing;
}
