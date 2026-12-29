shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float strength=.1;
uniform vec3 warmth:source_color=vec3(1.,.79,.49);
varying float height;
varying vec3 world;
void vertex(){
 height=clamp(.5-VERTEX.y,0.,1.);
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 float body=abs(dot(NORMAL,VIEW));
 float falloff=(1.-smoothstep(.02,1.,height))*smoothstep(-.02,.08,height);
 float floor_fade=smoothstep(.02,.42,world.y);
 float soft=pow(smoothstep(.0,.84,body),1.85);
 ALBEDO=warmth;
 // Optical thickness approximated from the visible chord of the cone.
 float haze=.93+.07*sin(dot(world,vec3(2.1,3.8,1.6))+TIME*.63);
 float optical=1.-exp(-1.54*strength*body*haze);
 ALPHA=optical*soft*floor_fade*falloff*smoothstep(.2,1.3,length(VERTEX));
}
