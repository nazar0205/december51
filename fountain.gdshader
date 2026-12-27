shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float phase;
varying float h;
void vertex(){
 h=VERTEX.y+.5;
 float wave=h*20.-phase*13.;
 VERTEX.xz*=1.+.12*sin(31.*UV.x+wave)+.11*sin(12.*UV.x-wave*.51);
 VERTEX.xz+=h*h*vec2(.09+.048*sin(wave*.49),.054*cos(wave*.67));
}
void fragment(){
 float ripple=sin(UV.x*62.832+sin(h*13.-phase*9.));
 float foam=.5+.5*sin(h*28.-phase*15.+ripple*2.);
 float rim=1.-abs(dot(NORMAL,VIEW));
 ALBEDO=mix(vec3(.29,.57,.72),vec3(.94,.99,1.),clamp(.24+.27*ripple+.38*foam+.41*rim,0.,1.));
 ALPHA=(.55+.24*foam+.19*rim)*(1.-smoothstep(.31+.1*ripple,1.,h));
}
