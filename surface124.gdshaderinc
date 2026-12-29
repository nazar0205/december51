uniform bool rich=true;
uniform bool micro_detail=false;
uniform sampler2D pores : repeat_enable,filter_linear_mipmap;
uniform bool planar=false;
uniform sampler2D mirror_view : source_color,repeat_disable,filter_linear;
uniform mat4 reflected_vp;
uniform float night=1.;
#ifdef SURFACE_KIND
const int kind= SURFACE_KIND;
#else
uniform int kind;
#endif
uniform sampler2D power : repeat_disable,filter_linear;
uniform sampler2D elevation : source_color,repeat_enable,filter_linear_mipmap;
uniform vec4 auto0;
uniform vec4 auto1;
uniform vec4 auto2;
uniform vec3 hue0:source_color;
uniform vec3 hue1:source_color;
uniform vec3 hue2:source_color;
uniform vec4 sedan;
uniform vec2 intact=vec2(1.);
uniform sampler2D district_light : repeat_disable,filter_linear;
uniform sampler2D spill : repeat_disable,filter_linear;

uniform sampler2D relief : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D flecks : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform vec3 tint : source_color;
varying vec3 pos;
varying vec3 norm;
varying vec2 road_uv;
varying flat float half_width;
varying flat float course_offset;
void vertex(){
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 norm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 // The masonry tint is constant within each instance. Convert once
 // per vertex, before rasterization. Road dimensions are road-only.
 course_offset=0.;
 half_width=0.;
 road_uv=vec2(0.);
 if(kind==1){
  course_offset=fract(dot(MODEL_MATRIX[3].xz,vec2(.371,.793)))*1.8;
  if(!OUTPUT_IS_SRGB) COLOR.rgb=pow(COLOR.rgb,vec3(2.2));
 }else if(kind==2){
  vec2 extent=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
  half_width=.5*min(extent.x,extent.y);
  road_uv=extent.x>extent.y ? VERTEX.zx*extent.yx : VERTEX.xz*extent;
 }
}
float axis(float a){
 a=abs(a);
 return min(a,min(abs(a-52.),abs(a-106.)));
}
// Trace the road's reflected view against two horizontal slices per nearby
// vehicle. Local axes follow the actual car, including through turns.
vec3 mirror_car(vec4 car,vec3 paint,vec2 ray,float ripple){
 if(dot(car.zw,car.zw)<.5)return vec3(0.);
 vec2 side=vec2(-car.w,car.z);
 vec2 p=pos.xz-car.xy;
 vec2 lower=p+ray*.68;
 vec2 upper=p+ray*1.35;
 vec2 a=abs(vec2(dot(lower,side),dot(lower,car.zw)))+ripple;
 vec2 b=abs(vec2(dot(upper,side),dot(upper,car.zw)-.21))+ripple;
 float chassis=1.-smoothstep(.76,1.11,max(a.x,a.y*.39));
 float roof=1.-smoothstep(.6,.95,max(b.x,b.y*.62));
 return (paint+.042)*chassis+vec3(.078,.106,.157)*roof;
}
void fragment(){
 vec2 uv=pos.xz;
 bool wall=abs(norm.y)<.5;
 bool east=abs(norm.x)>.5;
 if(wall)uv=vec2(east?pos.z:pos.x,pos.y);
 // Metal has no local spill. Timber and stone only use the district field.
 vec3 local_field=vec3(0.);
 vec3 light_field=vec3(0.);
 if(kind!=6){
  float live=texture(power,pos.xz/300.+.5).r;
  local_field=texture(district_light,pos.xz/300.+.5).rgb;
  local_field.r*=live;
  if(kind<=3){
   light_field=texture(spill,pos.xz/128.+.5).rgb;
   light_field.r*=live;
   light_field=min(vec3(1.),light_field+local_field);
  }
 }
 if(kind==1){
  // Offset mortar courses per block without changing their vertical pitch.
  uv.x+=course_offset;
 }
 float range_m=length(VERTEX);
 float n=texture(grain,uv*.08).b;
 float weather=kind==6 ? .5 : texture(grain,uv*.029).b;
 float sky_angle=clamp(1.-dot(NORMAL,VIEW),0.,1.);
 float grazing=sky_angle*sky_angle*sky_angle;
 vec3 amber=night*vec3(1.,.51,.19);

 float grit=kind==7 ? .5 : ((kind==2 || kind==3)?texture(flecks,uv*.51).r:texture(grain,uv*.54).b);
 vec4 detail=texture(relief,uv*(kind==1?vec2(.445,.72):vec2(.381)));
 if(kind==2) detail.a=.48+.27*detail.a;
 vec4 micro=vec4(.5,.5,1.,.5);
 float proximity=1.-smoothstep(4.,16.,range_m);
 if(micro_detail && range_m<16.){
  micro=texture(pores,uv*1.63);
  detail.rg+=(micro.rg-.5)*proximity*(kind==1?.36:.74);
 }
 vec3 bump=vec3(detail.rg-.5,0.);
 if(wall)bump=east?bump.zyx:bump;
 else bump=bump.xzy;
 grit=mix(grit,.5,.18+.31*smoothstep(8.,32.,range_m));
 float close_detail=1.-smoothstep(9.,42.,range_m);
 NORMAL=normalize(NORMAL+(mat3(VIEW_MATRIX)*bump)*(kind==1?.48:.18)*(.42+.58*close_detail));
 vec3 base_color=tint;
 if(kind==1){
  base_color=COLOR.rgb;

 }
 ALBEDO=base_color*(.38+.75*detail.b+.32*n);
 ROUGHNESS=detail.a;
 AO=clamp(.24+detail.b,0.,1.);
 if(kind==1){
  float damp=1.-smoothstep(.0,1.4,pos.y+n*.46);
  ALBEDO*=.63+.55*detail.b-.34*damp;
  float streak=texture(grain,uv*vec2(.32,.048)).b;
  float soot=smoothstep(.43,.75,streak*.67+weather*.33);
  float spall=smoothstep(.57,.74,weather*.51+grit*.38+detail.b*.11);
  ALBEDO=mix(ALBEDO,vec3(.39,.33,.28),spall*.42);
  float efflorescence=smoothstep(.47,.67,weather*.61+streak*.39)*damp;
  ALBEDO=mix(ALBEDO,vec3(.46,.43,.38),.27*efflorescence);
  float lintel=1.-smoothstep(.0,.39,abs(mod(pos.y+.24,3.)-1.0));
  ALBEDO*=1.-.12*lintel*smoothstep(3.,4.,pos.y);
  float course=abs(fract((pos.y-.12)/3.)-.5);
  float cornice=smoothstep(.382,.5,course);
  float splash=smoothstep(.35,.68,grit*.43+weather*.57);
  ALBEDO*=1.-.38*soot-.16*cornice-.14*splash;
  AO*=.95-.22*cornice;
  ROUGHNESS=clamp(ROUGHNESS+.073*spall-.17*damp,.33,1.);
  EMISSION=amber*(.04*light_field.r+.08*light_field.g)*(1.-smoothstep(2.,6.,pos.y));
  ALBEDO=mix(ALBEDO,vec3(.29,.25,.23),.34*(1.-smoothstep(.25,.51,detail.b)));
 }else if(kind==2){
  float dx=axis(pos.x),dz=axis(pos.z);
  float x=min(dx,dz);
  float along=dx<dz?pos.z:pos.x;
  bool alley=half_width<3.;
  if(alley){x=abs(road_uv.x)*2.1;along=road_uv.y;}
  else if(max(dx,dz)>5.6){x=abs(road_uv.x)*4.5/max(half_width,.1);}
  float track=abs(abs(x-(alley?.02:2.03)+.13*sin(along*.23)+.14*(n-.5))-(alley?1.52:.78));
  float wet=1.-smoothstep(.04,.32,track+.15*(grit-.5));
  float tread=abs(fract(along*4.6+track*2.35)-.5);
  float groove=(1.-smoothstep(.045,.13,tread))*wet*(1.-smoothstep(8.,22.,range_m));
  float frost=smoothstep(3.13,4.59,x+.91*(n-.5)+.57*(grit-.5));
  float ice=smoothstep(.57,.72,n+.12*(detail.b-.5));
  float glaze=smoothstep(.58,.88,sin(.22*pos.x+.074*pos.z)*cos(.19*pos.z-.09*pos.x));
  ice=max(ice,glaze);
  float silt=texture(grain,vec2(x*1.17,along*.084)).b;
  float slush=smoothstep(.41,.671,.35*n+.22*grit+.29*silt+.14*weather+.19*frost-.21*wet);
  slush=max(slush,frost);
  slush*=1.-.78*glaze;
  ALBEDO=mix(vec3(.087,.096,.112)*(.21+detail.b-.18*wet),mix(vec3(.48,.533,.59),vec3(.238,.206,.177),frost*.71)*(.37+grit),slush);
  ROUGHNESS=mix(max(.095,detail.a*.62-.22*wet-.21*ice),.86,slush);
  vec2 cross_uv=abs(pos.xz);
  float road_axis=max(cross_uv.x,cross_uv.y);
  if(road_axis<8.65){
   float stripe_dist=abs(abs(road_axis-6.5)-1.03);
   float paint=1.-smoothstep(.032,.067,stripe_dist);
   if((pos.x*pos.z>0.)==(cross_uv.y>cross_uv.x) && x<2.61)
    paint=max(paint,1.-smoothstep(.097,.131,abs(road_axis-8.46)));
   paint*=1.-smoothstep(4.23,4.36,x);
   paint*=smoothstep(.27,.58,.4*detail.b+.6*grit-.104*wet);
   ALBEDO=mix(ALBEDO,vec3(.39,.374,.337)*(.4+grit),paint*(1.-slush)*.87);
  }
  float lamp=light_field.r;
  float grain_line=texture(grain,uv*vec2(.65,3.)).b;
  float melt=(1.-slush)*clamp(.24+wet*.45+ice*.65,0.,1.);
  ALBEDO*=1.-.24*melt-.17*groove;
  float salt=smoothstep(.57,.84,grit)*(.12+.88*frost);
  ALBEDO+=vec3(.21,.199,.17)*salt*(1.-wet);
  ALBEDO*=.85+.30*grit;
  ROUGHNESS=clamp(ROUGHNESS-.075*groove+.17*(grit-.5),.09,1.);
  EMISSION=vec3(.113,.148,.217)*grazing*melt*(.36+grain_line);
  // Uneven contact beneath the ploughed verge.
  float gutter=smoothstep(3.76,4.36,x+.29*(n-.5));
  ALBEDO*=1.-.39*gutter;
  float glint=max(0.,1.-abs(x-3.68+.72*(grit-.5)+.68*(detail.b-.5))*.86);
  EMISSION+=amber*lamp*(.054+glint*glint*(.29+ice+wet*.45)*grain_line*grain_line);
  if(rich){
   // Intersect the reflected sightline with a virtual row of street lamps.
   vec3 eye=CAMERA_POSITION_WORLD-pos;
   vec2 source=pos.xz-eye.xz*(3.84/max(.58,eye.y));
   float spread=1.+.17*range_m;
   float dy=abs(fract((source.y+37.)/9.+.5)-.5)*9.;
   vec2 delta=vec2(abs(source.x)-5.42,dy);
   delta.x+=(grain_line-.52)*spread;
   float lamp_strip=1./(1.+dot(delta*vec2(12.,2.6),delta)/(spread*spread));
   lamp_strip*=smoothstep(6.,12.,abs(source.y))*(1.-smoothstep(43.,48.,abs(source.y)));
   lamp_strip*=texture(power,source/300.+.5).r;
   float district=texture(district_light,clamp(source/300.+.5,vec2(0.),vec2(1.))).r;
   float puddle=smoothstep(.59,.68,.49*weather+.28*silt+.23*detail.b);
   float margin=1.-smoothstep(.0,.45,abs(puddle-.5));
   ALBEDO*=1.-.19*margin*(1.-slush);
   ROUGHNESS=mix(ROUGHNESS,.105,puddle*(1.-slush));
   vec2 reflected=-eye.xz/max(.38,eye.y);
   float ripple=(grain_line-.5)*.49+(grit-.5)*.33;
   float film=(1.-slush)*max(melt,puddle)*(.28+.72*grazing);
   vec3 facade=vec3(0.),cars=vec3(0.);
   if(film>0.){
    facade=textureLod(elevation,vec2(atan(reflected.y,reflected.x+.0001)*.15915+.5,.53-.4*inversesqrt(1.+dot(reflected,reflected)))+vec2(.017,.039)*ripple,2.1).rgb;
    cars=mirror_car(auto0,hue0,reflected,ripple)+mirror_car(auto1,hue1,reflected,ripple)+mirror_car(auto2,hue2,reflected,ripple);
   }
   float polished=1.-smoothstep(.15,.55,ROUGHNESS);
   float fresnel=.14+.86*grazing;
   EMISSION+=(facade*(.30+.55*fresnel)+cars*.91)*film*(.58+.58*polished);
   // Reproject to the last captured frame, including between updates.
   if(planar && film>.01 && range_m<35.){
    vec4 clip=reflected_vp*vec4(pos,1.);
    vec2 sample_uv=clip.xy/max(.001,clip.w)*vec2(.5,-.5)+.5;
    sample_uv+=vec2(ripple,grain_line-.5)*vec2(.012,.026);
    vec2 border=min(sample_uv,1.-sample_uv);
    float valid=smoothstep(.0,.08,min(border.x,border.y))*step(.08,clip.w);
    valid*=1.-smoothstep(22.,35.,range_m);
    if(valid>0.){
     vec3 mirrored=texture(mirror_view,sample_uv).rgb;
     float weight=valid*film*(.33+.63*polished);
     EMISSION=mix(EMISSION,mirrored*(.59+.46*fresnel),weight);
     ALBEDO*=1.-.26*weight;
    }
   }
   SPECULAR=.34+.19*polished;
   ALBEDO*=1.-.16*polished*film;
   ALBEDO*=1.-min(.47,length(cars))*film;
   // Reflect the broken line of warm shop lights in damp wheel tracks.
   vec2 glass=pos.xz-eye.xz*(1.68/max(.46,eye.y));
   float width=1.+.096*range_m;
   float gap=abs(abs(glass.x)-10.5+width*(detail.b-.5)*.81);
   float window_band=abs(abs(mod(glass.y+44.5,9.)-4.5)-2.45);
   float spill_band=1./(1.+gap*gap*3.1/(width*width));
   spill_band*=smoothstep(6.,10.,abs(glass.y))*(1.-smoothstep(42.,46.,abs(glass.y)));
   spill_band*=1.-smoothstep(1.,1.93,window_band);
   EMISSION+=amber*(.4*district+.22*local_field.g)*(.09+grain_line)*(.29+melt)*(1.-slush);
   EMISSION+=amber*spill_band*(.18+.65*grain_line)*(.19+.71*melt)*(1.-slush);
   EMISSION+=(amber*lamp_strip*1.65+vec3(.149,.192,.265)*puddle*grazing)*(.42+grain_line)*(1.-slush);
  }
  if(dot(sedan.zw,sedan.zw)>.5){
   vec2 to=pos.xz-sedan.xy;
   float reach=dot(to,sedan.zw)-2.4;
   float gap=abs(abs(dot(to,vec2(-sedan.w,sedan.z)))-.69);
   float trail=(1.-smoothstep(.06,.38+.065*max(0.,reach),gap))*smoothstep(0.,2.8,reach)*(1.-smoothstep(3.,13.,reach));
   trail*=dot(to,vec2(-sedan.w,sedan.z))>0.?intact.y:intact.x;
   EMISSION+=vec3(1.,.74,.44)*trail*(.17+.62*wet+.51*ice)*(.54+grit*.6);
  }
 }else if(kind==3){
  float x=min(axis(pos.x),axis(pos.z));
  if(min(abs(pos.x),abs(pos.z))>10.55)x+=.5;
  float path=1.-smoothstep(.35,1.44,abs(x-6.49)+grit*.39);
  float dirt=1.-smoothstep(.02,1.11,abs(x-5.06)+n*.45);
  float crust=smoothstep(.34,.72,.44*grit+.56*weather);
  float bank=1.-smoothstep(.42,.91,abs(x-5.14));
  ALBEDO*=vec3(1.)-vec3(.45,.50,.58)*dirt-.29*path;
  float ridge=smoothstep(.026,.32,pos.y)*bank;
  ALBEDO*=1.-.31*crust*bank+.21*(detail.b-.5);
  ALBEDO*=1.-.36*bank*(1.-ridge)*(.47+grit);
  ALBEDO=mix(ALBEDO,vec3(.65,.713,.78)*(.74+.44*grit),ridge);
  AO*=1.-.34*bank*(1.-ridge);
  ALBEDO=mix(ALBEDO,vec3(.22,.184,.146),bank*crust*.33);
  if(norm.y>.8 && abs(pos.y)<.02 && x>5.15 && x<10.55){
   vec2 slabs=fract(uv/1.53);
   vec2 seams=min(slabs,1.-slabs);
   float exposed=1.-smoothstep(.41,.59,n+.15*(grit-.5));
   float joint=1.-smoothstep(.003,.019,min(seams.x,seams.y));
   ALBEDO*=1.-exposed*(.23+.46*joint);
  }
  if(norm.y>.5 && pos.y<.59){
   if(abs(pos.x+30.)<3.3 && pos.z> -19. && pos.z< -6.){
   float square=1.-smoothstep(2.4,3.,abs(pos.x+30.)+.22*n);
   square*=smoothstep(-19.,-18.,pos.z)*(1.-smoothstep(-8.,-6.,pos.z));
   vec2 cobble=uv*vec2(2.,3.);
   cobble.x+=.5*mod(floor(cobble.y),2.);
   vec2 edge=abs(fract(cobble)-.5);
   float grout=smoothstep(.435,.49,max(edge.x,edge.y));
   ALBEDO*=1.-square*(.35+.31*grout+.13*n);
   }
   ALBEDO*=1.-.46*light_field.b;
   EMISSION=amber*(light_field.r*.19+light_field.g*.235)*(.48+detail.b*.7);
  }
  float windpack=smoothstep(.42,.71,n*.57+weather*.43);
  ALBEDO*=mix(vec3(.91,.935,.98),vec3(1.055,1.03,1.),windpack);
  float crystals=smoothstep(.69,.86,grit)*(.4+.6*close_detail);
  float drift=smoothstep(.48,.73,weather*.58+n*.42);
  ALBEDO=mix(ALBEDO,vec3(.69,.764,.86),.24*drift*(1.-path));
  SPECULAR=.26+.21*crystals;
  ALBEDO*=.84+.32*grit;
  EMISSION+=vec3(.071,.083,.101)*crystals*grazing;
  float thaw=path*smoothstep(.45,.7,.52*n+.48*grit);
  ROUGHNESS=.86-.32*path-.165*crystals-.19*thaw;
  ALBEDO*=1.-.19*thaw;
  EMISSION+=vec3(.12,.16,.22)*thaw*grazing;
  EMISSION+=vec3(.025,.038,.057)*grazing*path;
  // Blue transmission at thin, backlit banks. No diffusion on asphalt.
#ifndef SURFACE_KIND
  BACKLIGHT=vec3(.12,.21,.31)*ridge*(1.-crust)*.65;
#else
#if SURFACE_KIND == 3
  BACKLIGHT=vec3(.12,.21,.31)*ridge*(1.-crust)*.65;
#endif
#endif
 }else if(kind==5){
  float board=fract(uv.x*5.);
  float joint=smoothstep(.44,.5,abs(board-.5));
  ALBEDO*=.88+.15*sin(uv.x*86.+n*6.+weather*3.)-.38*joint;
  ALBEDO=mix(ALBEDO,vec3(.29,.215,.158),smoothstep(.61,.76,grit+.18*(weather-.5))*.35);
  ROUGHNESS=.64;
 }else if(kind==6){
  METALLIC=.58;
  ROUGHNESS=.23+.38*n+.16*grit;
  ALBEDO=mix(ALBEDO,vec3(.19,.071,.036),smoothstep(.68,.81,n+.13*grit));
 }else if(kind==7){
  float joint=abs(fract(uv.y*1.72)-.5);
  ALBEDO*=.72+.29*weather-.23*smoothstep(.456,.5,joint);
  ROUGHNESS=.78+.12*n;
 }
 float cavity=mix(1.,micro.b,proximity);
 AO*=cavity;
 AO_LIGHT_AFFECT=.27;
 ROUGHNESS=clamp(ROUGHNESS+(micro.a-.5)*proximity*.32,.075,1.);
 // Keep cavities legible on backends with little ambient contribution.
 ALBEDO*=mix(1.,cavity,.24);
 if(kind==1 || kind==7 || kind==5){
  float base=1.-smoothstep(.0,3.8,pos.y);
  AO*=1.-.38*base*local_field.b;
  EMISSION+=amber*(.088*local_field.r+.073*local_field.g)*base;
  ALBEDO*=1.-.15*base*local_field.b;
 }else if(kind==2){
  AO*=1.-.49*local_field.b;
  ALBEDO*=1.-.26*local_field.b;
 }
}
