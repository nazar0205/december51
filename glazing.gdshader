shader_type spatial;
render_mode depth_draw_never;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;

// Thin glass in front of the physical displays. The sky provides specular light.
void fragment(){
 vec2 d=min(UV,vec2(1.)-UV);
 float n=texture(grain,UV*vec2(.73,.59)).b;
 float rim=1.-smoothstep(.0,.13,min(d.x,d.y)+.08*(n-.55));
 float frost=clamp(rim*(n+.18),0.,1.);
 float grazing=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
 ALBEDO=mix(vec3(.095,.16,.24),vec3(.54,.65,.76),frost);
 ROUGHNESS=.085+.46*frost;
 SPECULAR=.78;
 ALPHA=.093+.24*frost+.22*grazing;
}
