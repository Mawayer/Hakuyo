shader_type spatial;
render_mode unshaded,cull_disabled;
void fragment(){
 ALBEDO=vec3(.065,.025,.075);
 ALPHA=.52*(1.-smoothstep(.24,.5,length(UV-.5)));
}
