// Everything that stands on the Dusk Coast. One sheet of painted tiles (region1/coast/atlas.res); the light is in the
// corners' colour: r shade, g sunlight, b lamp light. a says what the face is: 1 a thing, 0.5 a flame or lit paper,
// 0 paving, which takes its light from the ground's own map.
// tools/coast/island/build.py and tools/coast/roadside_bake.gd write them.
shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
#include "res://region1/air.gdshaderinc"
uniform sampler2D atlas:filter_linear_mipmap,repeat_disable;
uniform sampler2D bake:filter_linear,repeat_disable;
uniform vec4 rect;
uniform vec3 focus=vec3(0.,-100.,0.);
uniform float reach=42.;
varying vec3 norm;
varying vec3 pos;

void vertex(){
 // the island stands at the origin; what the quests put down or carry does not
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 norm=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);
}

void fragment(){
 bool play=focus.y>-80.;
 bool ots=PROJECTION_MATRIX[3][3]<.5;
 float d=length(pos.xz-focus.xz);
 if(play){
  // what stands between him and the eye opens like a screen door
  vec3 f=(VIEW_MATRIX*vec4(focus+vec3(0.,.79,0.),1.)).xyz;
  vec2 delta=VERTEX.xy-f.xy*(ots?VERTEX.z/f.z:1.);
  float hole=length(delta*vec2(1.3,.87));
  if(VERTEX.z>f.z+.38 && pos.y>focus.y+.04 && hole<1.55){
   float screen=fract(dot(floor(FRAGCOORD.xy),vec2(.5,.25)));
   if(screen>=smoothstep(.81,1.55,hole)*.98+.01)discard;
  }
  // and the farthest things come out of the air grain by grain, not all at once
  if(ots && d>reach-4. && fract(52.98*fract(dot(floor(FRAGCOORD.xy),vec2(.0671,.00584))))<(d-reach+4.)*.25)discard;
 }
 vec3 base=texture(atlas,UV).rgb;
 vec3 n=normalize(norm);
 vec3 l=vec3(COLOR.r*1.25,COLOR.g,COLOR.b);
 if(COLOR.a<.25){
  vec3 t=texture(bake,(pos.xz-rect.xy)/rect.zw).rgb;
  l=vec3(l.r*mix(.62,1.,t.g),t.r,t.b);
 }
 float v=dot(n,SUN);
 float sun=l.g*smoothstep(-.08,.42,v);
 vec3 c=base*l.r*(mix(SHADE*(1.+.16*n.y),LIT*1.08,sun)+.10*smoothstep(.72,.95,v)*l.g);
 c+=base*LAMP*l.b*.95;
 if(COLOR.a>.25 && COLOR.a<.75)c=base*1.22+vec3(.06,.02,.0);
 if(play)c=mix(c,far_tone(normalize(pos-CAMERA_POSITION_WORLD).y),mist(d,reach,ots));
 ALBEDO=c;
}
