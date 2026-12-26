shader_type spatial;
uniform int kind;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform vec3 tint : source_color;
varying vec3 pos;
varying vec3 norm;
void vertex(){
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 norm=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
 vec2 uv=pos.xz;
 if(kind==1){uv=vec2(abs(norm.x)>.5?pos.z:pos.x,pos.y);}
 float n=texture(grain,uv*.18).r;
 float grit=texture(grain,uv*1.7).r;
 ALBEDO=tint*(.73+.33*n+.18*grit);
 ROUGHNESS=.89;
 if(kind==1){
  vec2 b=uv*vec2(3.35,8.5);
  b.x+=mod(floor(b.y),2.)*.5;
  vec2 edge=abs(fract(b)-.5);
  float joint=smoothstep(.43,.5,max(edge.x,edge.y));
  ALBEDO*=.75+.48*texture(grain,floor(b)/256.).r;
  ALBEDO=mix(ALBEDO,vec3(.31,.27,.25),joint*.55);
 }else if(kind==2){
  float x=min(abs(pos.x),abs(pos.z));
  float track=abs(abs(x-2.05)-.81);
  float wet=1.-smoothstep(.15,.55,track+n*.2);
  float frost=smoothstep(3.45,5.25,x+n*.85+grit*.45);
  ALBEDO=mix(vec3(.085,.093,.11)*(.46+n+grit*.15-wet*.3),vec3(.64,.72,.81),frost);
  ROUGHNESS=mix(.41-.26*wet,.9,frost);
  float lamp=abs(mod(pos.z+7.,18.)-9.);
  EMISSION=vec3(.61,.32,.115)*pow(max(0.,1.-abs(abs(pos.x)-3.65+grit*.4)*.68),4.)*(.25+.75*wet)*n*(1.-smoothstep(0.,8.,lamp));
 }else{
  float path=abs(min(abs(pos.x),abs(pos.z))-6.45);
  ALBEDO*=1.-.61*(1.-smoothstep(.3,1.3,path+grit*.5))*(.55+n);
 }
}
