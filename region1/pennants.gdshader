shader_type spatial;
render_mode unshaded,cull_disabled;
varying vec3 p;
void vertex(){
 p=VERTEX;
 float a=UV.y;
 VERTEX.z+=.16*a*sin(a*6.4+TIME*2.+MODEL_MATRIX[3].x)+a*.054*sin(UV.x*10.+a*3.6+TIME*4.);
 VERTEX.x+=a*a*.14;
}
void fragment(){
 vec2 v=UV-vec2(.5,.46);
 float trim=min(.48-abs(v.x),.42-abs(v.y));
 vec3 silk=mix(vec3(.43,.13,.17),vec3(.84,.28,.16),smoothstep(-.5,.52,sin(v.x*7.+v.y*3.7)));
 if(trim<.0)silk*=.78;
 vec2 q=vec2(v.x,v.y*2.75);
 float leaf=length(vec2(q.x*3.8,q.y*2.7))+.39*abs(q.y)*2.;
 float side=length(vec2(4.7*(abs(q.x)-.16+q.y*.62),3.5*(q.y-.065)));
 float sigil=min(max(leaf,.99+step(abs(q.x),.014)*.4-.11),side);
 if((sigil<1. && abs(q.y)<.35)||abs(trim-.019)<.011||abs(abs(v.y)-.4)<.012)silk=vec3(1.,.79,.47);
 ALBEDO=silk*(.95+.06*cos(UV.x*21.+UV.y*6.));
}
