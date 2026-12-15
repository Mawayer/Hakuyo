shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float fill = 0.0;
uniform bool danger = true;
void fragment(){
	vec2 q = UV*2.0-1.0;
	float r = length(q);
	float a = atan(q.y,q.x);
	float rim = 1.0-smoothstep(.009,.025,abs(r-.96));
	float stroke = 1.0-smoothstep(.008,.021,abs(r-.82));
	float glyph = smoothstep(.84,.98,cos(16.0*a+TIME*1.4))*step(.84,r)*step(r,.933);
	float wave = 1.0-smoothstep(.008,.029,abs(r-fill*.96));
	float inlay = max(max(stroke*.55,rim),glyph);
	vec3 ink = danger ? vec3(.96,.065,.17) : vec3(1.,.69,.24);
	ALBEDO = mix(ink,vec3(1.0,.98,.69),wave*.8+glyph*.45);
	ALPHA = max(max(wave,inlay),(.19+.22*step(r,fill*.96))*step(r,.96));
}
