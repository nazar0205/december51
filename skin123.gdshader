shader_type spatial;
render_mode cull_disabled;
uniform sampler2D skin_color : source_color,filter_linear_mipmap;
uniform sampler2D skin_normal : hint_normal,filter_linear_mipmap;

void fragment(){
 vec3 pigment=texture(skin_color,UV).rgb;
 // Approximate lateral diffusion in skin UVs, retaining pore-scale specular.
 // Red travels farther than blue. Suppress diffusion on painted dark details.
 float skin=smoothstep(.02,.16,pigment.r-pigment.b);
 vec3 wide=textureLod(skin_color,UV,2.4).rgb;
 vec3 tint=mix(pigment,wide,vec3(.39,.21,.08)*skin);
 ALBEDO=tint*vec3(.95,.83,.76);
 NORMAL_MAP=texture(skin_normal,UV).rgb;
 NORMAL_MAP_DEPTH=.64;
 ROUGHNESS=.52+.19*(1.-skin);
 SPECULAR=.31;
 BACKLIGHT=tint*vec3(.48,.16,.09)*skin;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
 SSS_STRENGTH=.46*skin;
 SSS_TRANSMITTANCE_COLOR=vec4(tint,.8);
 SSS_TRANSMITTANCE_DEPTH=.024;
#endif
}
