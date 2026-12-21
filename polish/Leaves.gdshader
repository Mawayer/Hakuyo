shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float phase : hint_range(0.,1.)=0.;
uniform float inward : hint_range(0.,1.)=0.;
uniform float size=1.;
varying float glow;
varying float ridge;
void vertex(){
 float id=float(INSTANCE_ID);
 float t=clamp((phase-0.14*fract(id*.618))*1.18,0.,1.);
 float u=mix(t,1.-t,inward);
 float a=id*2.39996+u*.93;
 float rad=.22+.27*u+.1*sin(id*3.+u*3.);
 vec3 p=vec3(rad*cos(a),.16+u*(1.12+.24*cos(id*4.)),rad*sin(a));
 float turn=sin(a+u*5.)*.85+.3;
 float w=.48+.52*abs(cos(6.*u+id));
 vec2 b=vec2(VERTEX.x*w,VERTEX.y)*size;
 b=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*b;
 VERTEX=p+transpose(mat3(MODELVIEW_MATRIX))*vec3(b,0.);
 glow=smoothstep(.0,.16,t)*(1.-smoothstep(.63,1.,t));
 ridge=UV.x;
}
void fragment(){
 ALBEDO=mix(vec3(.55,.92,.79),vec3(1.,1.,.99),ridge);
 ALPHA=glow;
}
