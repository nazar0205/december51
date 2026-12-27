shader_type spatial;
render_mode unshaded;
uniform sampler2D city : source_color, filter_linear_mipmap,repeat_enable;
uniform sampler2D ice : filter_linear_mipmap,repeat_enable;
uniform float daylight=.42;
uniform float offset=0.;
void fragment(){
 vec2 uv=UV;
 vec2 noise=texture(ice,uv*.84).rg;
 float edge=max(abs(uv.x-.5),abs(uv.y-.5))*2.;
 float frost=smoothstep(.71,1.08,edge+.23*(noise.g-.5));
 vec3 sky=texture(city,vec2(offset+uv.x*.143,.281+uv.y*.263)+frost*(noise-.5)*.021).rgb;
 sky*=.47+daylight*.95;
 sky+=vec3(.11,.21,.34)*daylight*(1.-smoothstep(.76,.92,uv.y));
 sky+=vec3(.035,.058,.094)*noise.g;
 ALBEDO=mix(sky,vec3(.54,.65,.79),frost*.59);
}
