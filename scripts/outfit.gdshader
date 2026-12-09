shader_type canvas_item;
uniform bool enabled = false;
uniform vec4 outfit_color : source_color = vec4(0.1,0.2,0.3,1.0);
varying vec4 vertex_tint;
void vertex(){vertex_tint=COLOR;}
void fragment(){
 vec4 c = texture(TEXTURE, UV);
 float hi=max(c.r,max(c.g,c.b));
 float lo=min(c.r,min(c.g,c.b));
 bool clothing=(max(c.g,c.b)-c.r>0.035 && c.b>c.r*1.08 && hi-lo>0.04);
 if(enabled && clothing){
  float target_max=max(outfit_color.r,max(outfit_color.g,outfit_color.b));
  vec3 recolored=outfit_color.rgb*(hi/max(target_max,0.01));
  c.rgb=mix(c.rgb,recolored,0.92);
 }
 COLOR=c*vertex_tint;
}
