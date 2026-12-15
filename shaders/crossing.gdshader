shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D plate : source_color, filter_linear, repeat_disable;
uniform float dawn = 0.0;

void fragment(){
	vec2 p = UV;
	vec2 q = abs(p - vec2(0.5,0.493));
	float edge = q.x + q.y * mix(1.46,1.24,step(0.493,p.y));
	float water = smoothstep(0.46,0.51,edge) * smoothstep(.32,.42,p.y) * (1.0-smoothstep(.78,.88,p.y));
	float ripples = sin(p.y*310.0 + TIME*2.0 + 3.0*sin(p.x*34.0 + TIME));
	p.x += water * 0.0008 * ripples;
	vec3 c = texture(plate,p).rgb;
	float island = 1.0-smoothstep(.414,.45,edge);
	// Warm highlights grow with each entry, while flagstone values stay legible.
	c *= mix(vec3(.84,.9,.99),vec3(1.19,1.04,.99),dawn);
	c += vec3(0.052,0.046,0.055)*island;
	vec2 lamp = (q - vec2(.124,.35))*vec2(10.0,6.0);
	c += vec3(.19,.093,.012)*exp(-dot(lamp,lamp)*2.3)*(.82+.15*sin(TIME*3.8)+dawn);
	c += water*vec3(.023,.025,.053)*max(0.0,ripples);
	ALBEDO=c;
}
