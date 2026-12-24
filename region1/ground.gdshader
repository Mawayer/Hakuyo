// The ground and the sea of the Dusk Coast. What lies where is painted in two maps (tools/coast/island/build.py):
// `map` says road, grass, ash and how far the waterline is; `bake` holds sunlight, contact shadows and lamp light.
// The brush (`paint`) then breaks their soft edges into painted ones.
shader_type spatial;
render_mode unshaded,shadows_disabled;
#include "res://region1/air.gdshaderinc"
uniform sampler2D map:filter_linear,repeat_disable;
uniform sampler2D bake:filter_linear,repeat_disable;
uniform sampler2D paint:filter_linear_mipmap,repeat_enable;
uniform vec4 rect;
uniform vec3 focus=vec3(0.,-100.,0.);
uniform float reach=42.;
// scripts/story/low_water.gd draws the sea back: how far, and where (middle, half its width, where it ends)
uniform float ebb=0.;
uniform vec3 strand=vec3(41.,14.,18.);
varying vec3 norm;
varying vec3 pos;

void vertex(){
 pos=VERTEX;
 norm=NORMAL;
}

void fragment(){
 vec2 p=pos.xz;
 vec2 at=(p-rect.xy)/rect.zw;
 vec4 m=texture(map,at);
 vec3 l=texture(bake,at).rgb;
 vec4 n=texture(paint,p*.19);
 vec4 b=texture(paint,p.yx*vec2(.043,-.049)+.3);
 float rag=(n.g-.5)*.55+(b.g-.5)*.2;
 float ash=smoothstep(.35,.65,m.b+rag);
 float grass=smoothstep(.45,.54,m.g+rag);
 float lip=smoothstep(.34,.47,m.g+rag)-grass;
 float way=smoothstep(.38,.62,m.r+rag);
 float tone=(b.r-.5)*2.6+(n.r-.5)*1.3;

 vec3 g=mix(vec3(.770,.625,.535),vec3(.840,.700,.590),clamp(.5+tone,0.,1.));
 g=mix(g,mix(vec3(.400,.375,.460),vec3(.515,.485,.560),clamp(.5+tone,0.,1.)),ash);
 g*=.5+n.a;
 g*=1.-.09*lip*(1.-.5*way);
 vec3 turf=COLOR.rgb*(1.+tone*.30)*(1.+(n.b-.5)*.62);
 g=mix(g,turf,grass*(1.-way));
 vec3 road=mix(vec3(.880,.735,.605),vec3(.655,.565,.555),ash)*(1.+tone*.12)*(.62+.76*n.a);
 g=mix(g,road,way*(.55+.45*grass+.3*ash));

 // steep ground breaks open into bands of earth, or of slate where the coast is black
 float steep=smoothstep(.87,.74,norm.y+(n.g-.5)*.16);
 if(steep>0.){
  float s=fract(pos.y*1.35+(b.r-.5)*3.+(n.r-.5)*1.2);
  vec3 bank=mix(vec3(.600,.455,.420),vec3(.345,.325,.420),ash);
  bank*=.86+.20*smoothstep(.1,.35,s)*smoothstep(1.,.75,s)+tone*.3;
  g=mix(g,bank,steep);
 }
 // the stone circle's ring, laid into the plateau
 vec2 ring=p-vec2(193.,-158.);
 float r=length(ring);
 if(r<8.){
  float tick=smoothstep(.12,.26,abs(sin(atan(ring.y,ring.x)*16.)));
  float band=1.-smoothstep(.10,.16,abs(r-7.08));
  g=mix(g,vec3(.520,.480,.500)*(.7+.6*n.r),tick*band*.75);
 }

 // the sea: painted by how far out it is, with the surf running along the waterline
 float sea=0.;
 if(pos.y<.55){
  float off=(.5-m.a)*24.;
  float wave=.030*sin(p.x*.9+p.y*.7+TIME*1.1)+.022*sin(p.y*1.7-p.x*.6+TIME*.8)+(n.g-.5)*.05;
  float h=pos.y+wave;
  float low=ebb*step(-.27,pos.y)*(1.-smoothstep(strand.y,strand.z,abs(p.x-strand.x)))*smoothstep(-24.,-20.,p.y);
  g=mix(g,vec3(.60,.46,.40),.75*low*(1.-smoothstep(.0,.32,pos.y)));
  h+=low*.55;
  g*=mix(vec3(1.),vec3(.70,.66,.74),1.-smoothstep(.05,.34,h)); // wet
  sea=1.-smoothstep(-.012,.012,h);
  vec2 q=p*vec2(.055,.13);
  float glint=texture(paint,q+vec2(TIME*.006,TIME*.011)).r+texture(paint,q*1.7-vec2(TIME*.009,.0)).r-1.;
  vec3 w=mix(vec3(.400,.720,.690),vec3(.190,.480,.590),smoothstep(-.3,3.4,off+glint*5.));
  w=mix(w,vec3(.150,.285,.485),smoothstep(3.,9.,off+glint*9.));
  w=mix(w,vec3(.960,.780,.730),.42*smoothstep(.10,.13,glint));
  float roll=fract(off*.30+TIME*.085+(b.g-.5)*.9);
  float surf=smoothstep(.085,.045,abs(roll-.5)+(n.g-.5)*.16)*smoothstep(5.5,.6,off);
  w=mix(w,vec3(.93,.94,.90),.62*surf);
  g=mix(g,w,sea);
  g=mix(g,vec3(.985,.965,.910),.92*(1.-smoothstep(.014,.030,abs(h+.004)))*step(-.27,pos.y));
 }

 float k=clamp(dot(norm,SUN)/SUN.y,0.,1.3);
 float sun=l.r*smoothstep(.1,.85,k);
 sun=mix(sun,.75+.25*sun,sea);
 vec3 c=g*mix(SHADE,LIT*(.88+.12*k),sun)*mix(vec3(.60,.55,.66),vec3(1.),mix(l.g,1.,.6*sea));
 c+=g*LAMP*l.b*1.15;

 if(focus.y>-80.){
  bool ots=PROJECTION_MATRIX[3][3]<.5;
  float far=length(p-focus.xz);
  // land above the eye would stand before the sky as one flat colour: it dissolves instead, as what grows on it does
  if(ots && pos.y>CAMERA_POSITION_WORLD.y-.3 && far>reach-4. && fract(52.98*fract(dot(floor(FRAGCOORD.xy),vec2(.0671,.00584))))<(far-reach+4.)*.25)discard;
  c=mix(c,air(clamp(normalize(pos-CAMERA_POSITION_WORLD).y,-.10,.4)),mist(far,reach,ots));
 }
 ALBEDO=c;
}
