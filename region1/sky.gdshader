// Dusk over the coast: coral on the horizon, indigo overhead, two ranges of hills across the water, and the sea.
// It never moves, so the engine draws its light only once.
shader_type sky;
render_mode use_debanding;
#include "res://region1/air.gdshaderinc"
float dot1(float x){return fract(sin(x*127.1)*43758.55);}
float dot2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.55);}
float line(float x){float i=floor(x),f=x-i;return mix(dot1(i),dot1(i+1.),f*f*(3.-2.*f));}
float soft(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.-2.*f);
 return mix(mix(dot2(i),dot2(i+vec2(1.,0.)),f.x),mix(dot2(i+vec2(0.,1.)),dot2(i+vec2(1.,1.)),f.x),f.y);}
float puff(vec2 p){return .55*soft(p)+.29*soft(p*vec2(2.1,2.3)+7.)+.16*soft(p*vec2(4.6,4.9)+3.);}
void sky(){
 vec3 r=EYEDIR;
 float y=r.y;
 vec3 c=air(y);
 float s=distance(r,LOW_SUN);
 c=mix(c,vec3(1.,.70,.48),.62*exp(-3.1*s)*smoothstep(-.05,.05,y));
 vec2 q=vec2(atan(r.x,-r.z)*2.6,y*13.);
 if(y>.05){
  // long clouds, dark above and lit from under
  vec2 lean=q+vec2(y*9.,0.);
  float body=puff(lean)+.10*soft(lean*vec2(9.,5.));
  float cover=smoothstep(.565,.645,body)*smoothstep(.06,.15,y)*smoothstep(.85,.45,y);
  float under=smoothstep(-.02,.09,puff(lean+vec2(.10,-.34))*-1.+body);
  vec3 cloud=mix(vec3(.560,.420,.610),vec3(1.,.680,.590),under);
  cloud=mix(cloud,vec3(.330,.310,.560),smoothstep(.22,.62,y)*(1.-.55*under));
  c=mix(c,cloud,cover*.86);
  vec2 cell=floor(q*vec2(14.,6.)*1.7);
  float star=step(.985,dot2(cell))*smoothstep(.20,.04,length(fract(q*vec2(14.,6.)*1.7)-.5));
  c+=vec3(.75,.75,.85)*star*(1.-cover)*smoothstep(.42,.8,y);
 }
 c=mix(c,vec3(1.,.93,.74),1.-smoothstep(.054,.058,s));
 float a=atan(r.x,-r.z)/TAU; // once round
 float w=fract(a+.5);
 float back=.024+.085*pow(line(w*17.),1.5)+.018*line(w*61.)+.005*line(w*190.);
 float near=.002+.058*pow(line(w*23.+9.),2.)+.012*line(w*83.)+.004*line(w*260.);
 back*=smoothstep(0.,.03,w)*smoothstep(1.,.97,w);
 near*=smoothstep(0.,.03,w)*smoothstep(1.,.97,w);
 if(y>0.){
  c=mix(c,mix(vec3(.720,.500,.640),vec3(.520,.420,.630),smoothstep(.0,.09,y)),1.-smoothstep(back,back+.0022,y));
  c=mix(c,mix(vec3(.560,.430,.620),vec3(.375,.345,.565),smoothstep(.0,.06,y)),1.-smoothstep(near,near+.0022,y));
 }else{
  vec3 sea=mix(vec3(.300,.350,.560),vec3(.440,.420,.620),smoothstep(-.005,-.085,y));
  float strokes=soft(vec2(a*420./(1.-y*9.),-90./(y-.012)*.12));
  float path=exp(-pow(distance(normalize(r.xz),normalize(LOW_SUN.xz))*4.2,2.));
  sea=mix(sea,vec3(.980,.660,.560),smoothstep(.70,.80,strokes)*(.22+.6*path));
  c=mix(sea,air(y),smoothstep(-.03,-.10,y));
 }
 COLOR=c;
}
