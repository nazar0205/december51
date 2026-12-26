shader_type spatial;
uniform int kind;
uniform sampler2D relief : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform vec3 tint : source_color;
varying vec3 pos;
varying vec3 norm;
void vertex(){
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 norm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float axis(float a){
 a=abs(a);
 return min(a,min(abs(a-52.),abs(a-106.)));
}
void fragment(){
 vec2 uv=pos.xz;
 bool wall=abs(norm.y)<.5;
 bool east=abs(norm.x)>.5;
 if(wall)uv=vec2(east?pos.z:pos.x,pos.y);
 float n=texture(grain,uv*.08).b;
 float grit=texture(grain,uv*.54).b;
 vec4 detail=texture(relief,uv*(kind==1?vec2(.445,.72):vec2(.65)));
 vec3 bump=vec3(detail.rg-.5,0.);
 if(wall)bump=east?bump.zyx:bump;
 else bump=bump.xzy;
 NORMAL=normalize(NORMAL+(mat3(VIEW_MATRIX)*bump)*(kind==1?.89:.36));
 vec3 base_color=tint;
 if(kind==1 || kind==4){
  base_color=COLOR.rgb;
  if(!OUTPUT_IS_SRGB)base_color=pow(base_color,vec3(2.2));
 }
 ALBEDO=base_color*(.38+.75*detail.b+.32*n);
 ROUGHNESS=detail.a;
 AO=clamp(.24+detail.b,0.,1.);
 if(kind==1){
  float damp=1.-smoothstep(.0,1.4,pos.y+n*.46);
  ALBEDO*=.63+.55*detail.b-.34*damp;
  ALBEDO=mix(ALBEDO,vec3(.29,.25,.23),.34*(1.-smoothstep(.25,.51,detail.b)));
 }else if(kind==2){
  float dx=axis(pos.x),dz=axis(pos.z);
  float x=min(dx,dz);
  float along=dx<dz?pos.z:pos.x;
  float track=abs(abs(x-2.03+.13*sin(along*.23)+.14*(n-.5))-.78);
  float wet=1.-smoothstep(.045,.31,track+.13*(grit-.5));
  float frost=smoothstep(3.13,4.59,x+.91*(n-.5)+.57*(grit-.5));
  float ice=smoothstep(.57,.72,n+.12*(detail.b-.5));
  float slush=clamp(frost+.6*smoothstep(.43,.75,n+.26*(grit-.5))*(1.-wet),0.,1.);
  ALBEDO=mix(vec3(.103,.116,.15)*(.29+detail.b-.23*wet),vec3(.39,.405,.414)*(.3+grit),slush);
  ROUGHNESS=mix(max(.095,detail.a*.62-.22*wet-.21*ice),.86,slush);
  float lamp=abs(mod(along-1.5,9.)-4.5);
  float glint=max(0.,1.-abs(x-3.68+.72*(grit-.5)+.68*(detail.b-.5))*.86);
  EMISSION=vec3(.53,.254,.075)*glint*glint*(.16+ice+wet*.45)*grit*(1.-smoothstep(0.,4.4,lamp));
 }else if(kind==3){
  float x=min(axis(pos.x),axis(pos.z));
  float path=1.-smoothstep(.35,1.44,abs(x-6.49)+grit*.39);
  float dirt=1.-smoothstep(.02,1.11,abs(x-4.56)+n*.45);
  ALBEDO*=vec3(1.)-vec3(.49,.54,.61)*dirt-.29*path;
  if(norm.y>.8 && abs(pos.y)<.02 && x>4.65 && x<8.55){
   vec2 slabs=fract(uv/1.53);
   vec2 seams=min(slabs,1.-slabs);
   float exposed=1.-smoothstep(.41,.59,n+.15*(grit-.5));
   float joint=1.-smoothstep(.003,.019,min(seams.x,seams.y));
   ALBEDO*=1.-exposed*(.23+.46*joint);
  }
  ROUGHNESS=.89-.24*path;
 }else if(kind==4){
  float blind=step(.85,fract(uv.y*13.));
  float curtain=.81+.13*sin(uv.x*33.)+.06*sin(uv.x*12.);
 ALBEDO=base_color*.27;
  EMISSION=base_color*(.27+.54*fract(uv.y/3.))*curtain*(1.-.52*blind);
  ROUGHNESS=.23;
 }else if(kind==5){
  ALBEDO*=.82+.17*sin(uv.x*46.+n*9.);
  ROUGHNESS=.64;
 }else if(kind==6){
  METALLIC=.61;
  ROUGHNESS=.32+.32*n;
  ALBEDO=mix(ALBEDO,vec3(.19,.071,.036),smoothstep(.68,.81,n+.13*grit));
 }
}
