shader_type spatial;
uniform vec3 wool:source_color;
uniform vec3 scarf:source_color;
uniform vec3 skin:source_color;
varying vec3 tint;
void vertex(){
 int key=int(round(COLOR.r*10.0));
 vec3 c=vec3(.024,.019,.018);
 if(key==1)c=skin;
 if(key==2)c=wool;
 if(key==3)c=mix(wool,vec3(.022,.021,.028),.59);
 if(key==4)c=scarf;
 if(key==5)c=vec3(.72,.61,.45);
 if(key==6)c=vec3(.047,.023,.016);
 if(key==7)c=vec3(.037,.017,.01);
 if(key==8)c=vec3(.35,.21,.08);
 if(key==9)c=wool*1.35;
 tint=c*COLOR.g;
}
void fragment(){
 ALBEDO=tint;
 ROUGHNESS=.84;
 RIM=.16;
 EMISSION=tint*.055;
}
