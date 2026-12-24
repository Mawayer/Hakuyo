shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;
void fragment(){
 float a=COLOR.a;
 if(UV.x>-1.1){
  float rr=dot(UV,UV);
  a*=pow(max(0.0,1.0-rr),3.);
 }
 ALBEDO=COLOR.rgb;
 ALPHA=a;
}
