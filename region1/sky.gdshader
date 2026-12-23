shader_type sky;
render_mode use_debanding;
void sky(){
 vec3 r=EYEDIR;
 float y=r.y;
 vec3 c=mix(vec3(.99,.75,.62),vec3(.40,.40,.67),smoothstep(.0,.49,y));
 c=mix(c,vec3(.20,.26,.50),smoothstep(.46,.99,y));
 float s=distance(r,normalize(vec3(.955,.164,-.255)));
 c+=vec3(.30,.18,.06)*exp(-4.5*s);
 c=mix(c,vec3(1.,.97,.78),1.-smoothstep(.057,.059,s));
 float a=atan(r.z,r.x);
 float q=a*14.+y*6.;
 float v=y+.014*sin(q*3.)+.007*cos(q*6.7);
 float stripe=smoothstep(.54,.71,sin(v*57.+sin(q))) * smoothstep(.05,.91,cos(a*9.+y*27.+sin(a*17.)));
 c=mix(c,vec3(.99,.83,.79),stripe*.45*smoothstep(.05,.23,y));
 float high=.053+.027*sin(a*10.)+.02*sin(a*23.)+.009*sin(a*56.);
 float low=.014+.027*sin(6.*a)+.019*cos(20.*a)+.005*cos(91.*a);
 c=mix(c,vec3(.74,.59,.67),1.-smoothstep(high,high+.002,y));
 c=mix(c,vec3(.61,.52,.64),1.-smoothstep(low,low+.002,y));
 c=mix(c,vec3(.86,.68,.69),1.-smoothstep(-.04,.04,y));
 COLOR=c;
}
