shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform float turn=0.;
uniform float shutter = 0.0;
void fragment(){
 vec2 ray = SCREEN_UV - vec2(.5,.46);
 float rim = smoothstep(.055,.34,dot(ray,ray));
 vec2 step_uv = (ray+vec2(turn,0.))*rim*shutter;
 // Symmetric shutter, leaving the central road and later UI layer sharp.
 vec3 rgb=texture(frame,SCREEN_UV).rgb*.34;
 rgb+=(texture(frame,SCREEN_UV-step_uv).rgb+texture(frame,SCREEN_UV+step_uv).rgb)*.23;
 rgb+=(texture(frame,SCREEN_UV-step_uv*2.).rgb+texture(frame,SCREEN_UV+step_uv*2.).rgb)*.1;
 COLOR = vec4(rgb,1.);
}
