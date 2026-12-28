shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
uniform sampler2D city : source_color, repeat_enable, filter_linear_mipmap;
uniform float mist=0.;
uniform bool wiping=false;
uniform int broken=0;
uniform vec2 doors=vec2(0.);
varying flat int pane;

void vertex(){
 pane=int(UV2.x+.5);
 if(pane==2 || pane==3){
  float side=pane==2?-1.:1.;
  float yaw=pane==2?doors.x:doors.y;
  vec2 hinge=vec2(.846*side,-.81);
  VERTEX.xz=mat2(vec2(cos(yaw),-sin(yaw)),vec2(sin(yaw),cos(yaw)))*(VERTEX.xz-hinge)+hinge;
 }
}
void fragment(){
 vec2 edge=min(UV,1.-UV);
 float rim=min(edge.x,edge.y);
 if((broken & (1<<pane))!=0){
  // Tiny irregular fragments remain in the gasket.
  vec2 shard=UV*vec2(43.,16.);
  float jag=fract(sin(dot(floor(shard),vec2(7.31,13.43)))*831.);
  vec2 tooth=1.-abs(fract(shard)-.5)*2.;
  float bottom=.046+(.026+.158*jag*jag)*tooth.x;
  float lip=max((UV.y>.5?bottom:.066+.077*jag*tooth.x)-edge.y,
                .026+.041*tooth.y*jag-edge.x);
  if(lip<0.)discard;
  ALBEDO=mix(vec3(.29,.48,.56),vec3(.81,.928,1.),jag);
  ALPHA=lip<.007?.97:.68;
 }else{
  vec3 r=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
  vec2 uv=vec2(atan(r.z,r.x+.00001)*.159155+.5,.531-.46*r.y);
  vec3 sky=textureLod(city,uv,1.25).rgb;
  float edge_light=1.-abs(dot(NORMAL,VIEW));
  float frost=1.-smoothstep(.0,.074,rim+.019*sin(43.*UV.x));
  float seal=1.-smoothstep(.008,.017,rim);
  ALBEDO=mix(vec3(.042,.083,.125)+sky*.66+vec3(.24,.28,.31)*frost,vec3(.022,.026,.029),seal);
  float condensation=mist*(.11+.45*(1.-smoothstep(.02,.33,rim)));
  if(pane==0 && wiping){
   vec2 sweep=vec2(fract(UV.x*2.)-.78,1.-UV.y);
   condensation*=smoothstep(.68,.77,length(sweep));
  }
  ALBEDO=mix(ALBEDO,vec3(.55,.65,.71),condensation);
  ALPHA=clamp(.24+condensation+.54*edge_light*edge_light+.26*frost+.7*seal,.0,1.);
 }
}
