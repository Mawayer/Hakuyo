shader_type canvas_item;
render_mode unshaded,blend_disabled;
uniform sampler2D scene:hint_screen_texture,filter_linear,repeat_disable;
uniform bool fine=true;
float luma(vec3 c){return dot(c,vec3(.299,.587,.114));}
void fragment(){
 vec2 p=SCREEN_UV;
 vec2 s=SCREEN_PIXEL_SIZE;
 vec3 color=textureLod(scene,p,0.).rgb;
 float a=luma(textureLod(scene,p-s*.65,0.).rgb);
 float b=luma(textureLod(scene,p+vec2(s.x,-s.y)*.65,0.).rgb);
 float c=luma(textureLod(scene,p+vec2(-s.x,s.y)*.65,0.).rgb);
 float d=luma(textureLod(scene,p+s*.65,0.).rgb);
 float lo=min(min(a,b),min(c,d)),hi=max(max(a,b),max(c,d));
 if(hi-lo>max(.055,.135*hi)){
  vec2 slope=vec2(c+d-a-b,a+c-b-d);
  vec2 t=clamp(slope/(min(abs(slope.x),abs(slope.y))+.03),vec2(-3.),vec2(3.))*s;
  vec3 v=.5*(textureLod(scene,p-t*.21,0.).rgb+textureLod(scene,p+t*.21,0.).rgb);
  if(fine){
  vec3 w=v*.5+.25*(textureLod(scene,p-t*.5,0.).rgb+textureLod(scene,p+t*.5,0.).rgb);
  color=mix(color,(luma(w)<lo||luma(w)>hi)?v:w,.85);
  }else{color=mix(color,v,.78);}
 }
 COLOR=vec4(color,1.);
}

