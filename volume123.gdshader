shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D eddies : repeat_enable, filter_linear_mipmap;
uniform float strength=.1;
uniform float neck=.078;
uniform vec3 warmth : source_color=vec3(1.,.79,.49);
varying vec3 local_exit;
varying vec3 world_exit;
varying flat vec3 local_eye;
void vertex(){
 local_exit=VERTEX;
 world_exit=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 local_eye=inverse(MODELVIEW_MATRIX)[3].xyz;
}
void fragment(){
 // Back faces are the ray exit. Reconstruct the nearest opaque surface
 // and integrate only the visible interval in cone-local coordinates.
 float depth=texture(depth_map,SCREEN_UV).r;
 vec4 scene=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
 float stop_at=length(scene.xyz)/max(.000001,scene.w);
 float far_t=length(VERTEX);
 vec3 travel=(local_exit-local_eye)/max(far_t,.001);
 float chord=min(1./max(abs(travel.y),.0001),2./max(length(travel.xz),.0001));
 float begin=max(0.,far_t-chord);
 float ds=max(0.,min(stop_at,far_t)-begin)/7.;
 if(ds<=0.) discard;
 vec3 ray=(world_exit-CAMERA_POSITION_WORLD)/max(.001,far_t);
 vec2 wind=vec2(.029,-.014)*TIME;
 float optical=0.;
 for(int i=0;i<7;i++){
  float t=begin+(float(i)+.5)*ds;
  vec3 p=local_eye+travel*t;
  float h=.5-p.y;
  float radius=mix(neck,1.,clamp(h,0.,1.));
  float radial=1.-smoothstep(.06,1.,dot(p.xz,p.xz)/(radius*radius));
  float axial=smoothstep(0.,.065,h)*(1.-smoothstep(.12,1.,h));
  vec3 w=CAMERA_POSITION_WORLD+ray*t;
  float ground=smoothstep(.02,.29,w.y);
  if(radial>0. && axial>0. && ground>0.){
   float noise=textureLod(eddies,w.xz*.19+w.y*vec2(.09,.17)+wind,1.).b;
   optical+=radial*axial*(.59+.83*noise)*ground*ds;
  }
 }
 ALBEDO=warmth;
 ALPHA=(1.-exp(-strength*optical*1.35))*smoothstep(.08,.75,far_t);
}
