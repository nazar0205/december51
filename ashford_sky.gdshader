shader_type sky;
uniform sampler2D sky_noise : repeat_enable,filter_linear_mipmap;
uniform sampler2D panorama : source_color, filter_linear_mipmap,repeat_enable;
uniform vec3 phase;
uniform vec3 solar;
void sky(){
 vec3 city=texture(panorama,SKY_COORDS).rgb;
 float h=max(EYEDIR.y,0.);
 float haze=exp(-h*4.);
 vec3 sky_day=mix(vec3(.115,.27,.54),vec3(.78,.85,.91),haze);
 vec3 midnight=mix(vec3(.007,.012,.048),vec3(.075,.118,.185),haze);
 vec3 air=mix(midnight,sky_day,phase.x);
 float brightness=dot(city,vec3(.27,.58,.15));
 float roof=smoothstep(.058,.29,brightness)* (1.-smoothstep(.10,.24,h));
 roof=max(roof,smoothstep(.115,.24,h));
 vec3 base=mix(city*(.27+phase.x*.89),air*(.83+.45*brightness),roof);
 base=mix(base,city,phase.y*.93);
 float facing=max(0.,dot(EYEDIR,solar));
 float halo=pow(facing,96.)*.38+smoothstep(.9998,.99996,facing)*1.9;
 base+=halo*mix(vec3(.99,.88,.67),vec3(1.,.51,.19),phase.y)*phase.x*roof;
 vec3 overcast=mix(vec3(.047,.075,.123),vec3(.5,.59,.69),phase.x);
 vec2 planar=EYEDIR.xz/(.12+h);
 float cloud=texture(sky_noise,planar*vec2(.073,.135)).a*.64+texture(sky_noise,planar*vec2(.14,.37)).a*.36;
 float veil=smoothstep(.35,.68,cloud)*roof;
 vec3 bank=mix(overcast,vec3(.69,.43,.31),phase.y*.49);
 COLOR=mix(base,bank*(.64+.4*haze),clamp(phase.z*roof*.68+veil*.32,0.,1.));
}
