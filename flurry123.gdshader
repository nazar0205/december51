shader_type particles;
render_mode disable_force, disable_velocity;
uniform vec3 wind;
uniform float snowfall=.45;

// Keep the field in world coordinates. Only flakes crossing a box face
// wrap, even with a fast-moving car. No need to warm up on camera cuts.
float random01(float x){
 vec3 p=fract(vec3(x)*vec3(.1031,.1030,.0973));
 p+=dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}
const vec3 span=vec3(22.,9.,24.);
void start(){
 float seed=float(INDEX)+17.;
 vec3 point=vec3(random01(seed),random01(seed+1201.),random01(seed+2402.));
 TRANSFORM=mat4(1.);
 TRANSFORM[3].xyz=EMISSION_TRANSFORM[3].xyz+(point-.5)*span;
 CUSTOM=vec4(random01(seed+3603.),random01(seed+4804.)*6.283,0.,0.);
}
void process(){
 CUSTOM.y+=DELTA*(.8+CUSTOM.x);
 vec3 drift=vec3(sin(CUSTOM.y),0.,cos(CUSTOM.y*.73))*.31;
 vec3 rel=TRANSFORM[3].xyz-EMISSION_TRANSFORM[3].xyz;
 rel+=DELTA*(wind+drift-vec3(0.,.85+1.12*CUSTOM.x,0.));
 rel=mod(rel+span*.5,span)-span*.5;
 float size=(.32+CUSTOM.x*.9)*(.55+snowfall);
 TRANSFORM[0].x=size;
 TRANSFORM[1].y=size;
 TRANSFORM[2].z=size;
 TRANSFORM[3].xyz=EMISSION_TRANSFORM[3].xyz+rel;
 vec3 edge=1.-smoothstep(vec3(.39),vec3(.5),abs(rel)/span);
 COLOR=vec4(1.,1.,1.,edge.x*edge.y*edge.z*smoothstep(.02,.4,TRANSFORM[3].y));
}
