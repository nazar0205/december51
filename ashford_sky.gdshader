shader_type sky;
uniform sampler2D panorama : source_color, filter_linear_mipmap,repeat_enable;
uniform sampler2D radiance_map : filter_linear_mipmap,repeat_enable;
uniform vec3 phase;
uniform vec3 solar;
uniform float drift;
uniform bool baked=false;

void sky(){
 // Avoid the false, full-width derivative across the longitude seam.
 vec3 city=textureLod(panorama,SKY_COORDS,0.).rgb;
 float h=max(EYEDIR.y,0.);
 float haze=exp(-h*4.);
 vec3 sky_day=mix(vec3(.115,.27,.54),vec3(.78,.85,.91),haze);
 vec3 midnight=mix(vec3(.007,.012,.048),vec3(.075,.118,.185),haze);
 vec3 air=mix(midnight,sky_day,phase.x);
 float brightness=dot(city,vec3(.27,.58,.15));
 float roof=smoothstep(.058,.29,brightness)*(1.-smoothstep(.10,.24,h));
 roof=max(roof,smoothstep(.115,.24,h));
 vec3 base=mix(city*(.27+phase.x*.89),air*(.83+.45*brightness),roof);
 base=mix(base,city,phase.y*.93);
 float facing=max(0.,dot(EYEDIR,solar));
 float halo=pow(facing,96.)*.38+smoothstep(.9998,.99996,facing)*1.9;
 vec3 sunlight=mix(vec3(.99,.88,.67),vec3(1.,.51,.19),phase.y);
 vec3 overcast=mix(vec3(.047,.075,.123),vec3(.5,.59,.69),phase.x);
 float cloud=.0;
 float edge=.0;
 if(baked){
  // Solar-relative lat-long lookup. Move the cloud layer independently.
  float lon=atan(EYEDIR.x,-EYEDIR.z+.00001)*.15915494;
  float az=atan(solar.x,-solar.z+.00001)*.15915494;
  float lat=asin(clamp(EYEDIR.y,-1.,1.))*.31830989;
  vec2 uv=vec2(lon-az+.5,clamp(.5-lat,.002,.998));
  vec3 hdr=textureLod(radiance_map,uv,0.).rgb;
  vec2 uv_cloud=vec2(lon+.5+drift,uv.y);
  cloud=textureLod(radiance_map,uv_cloud,0.).a;
  edge=cloud-textureLod(radiance_map,uv_cloud+vec2(.003,-.012),1.).a;
  // Do not show the baked low sun when the live sun has climbed higher.
  float aligned=1.-smoothstep(.012,.15,abs(solar.y-.16));
  hdr=mix(min(hdr,vec3(.96)),hdr,aligned);
  base=mix(base,hdr*mix(vec3(1.),vec3(1.23,.83,.75),phase.y),
           roof*clamp(phase.x*.41+phase.y*.28,0.,.55));
 }
 base+=halo*sunlight*phase.x*roof;
 vec3 bank=mix(overcast,vec3(.51,.29,.237),phase.y*.53);
 float cover=clamp(phase.z*(.33+1.12*cloud),0.,.96);
 bank*=.74+.32*haze-.32*cloud+.56*edge;
 bank+=sunlight*pow(facing,9.)*max(0.,edge+.12)*phase.y;
 COLOR=mix(base,bank,cover*roof);
}
