// Enemy attack telegraph on the floor.
// shape_mode: 0 = frontal sector (default, cultist & boss sweeps),
//             1 = full 360 ring (red slam / echoing toll),
//             2 = frontal corridor rectangle (sea-gate lunge).
// dashed > 0.5 draws a high-contrast dashed outer border (red unblockable, D73).
// Mesh: a PlaneMesh centred on the actor; UV (0.5, 0.5) = actor, -V = forward.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 fill_color : source_color = vec4(0.62, 0.22, 0.95, 0.42);
uniform vec4 edge_color : source_color = vec4(0.85, 0.35, 1.0, 0.9);
uniform vec4 flash_color : source_color = vec4(1.0, 0.85, 1.0, 0.85);
uniform float reach = 1.35;      // metres (outer radius for sector / ring)
uniform float half_size = 1.6;   // metres from the centre to the plane edge
uniform float arc_deg = 110.0;
uniform int shape_mode = 0;      // 0 sector, 1 ring, 2 corridor
uniform float dashed = 0.0;      // > 0.5 = dashed outer rim (unblockable warning)
uniform float box_width = 1.4;   // corridor width (metres)
uniform float box_length = 4.2;  // corridor length forward along -y (metres)

instance uniform float progress : instance_index(0) = 0.0;
instance uniform float flash : instance_index(1) = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * half_size;  // metres, -y = forward
	float inside = 0.0;
	float edge = 0.0;
	float filled = 0.0;
	if (shape_mode == 2) {
		float half_w = box_width * 0.5;
		float fwd = -p.y;
		float ax = abs(p.x);
		float aa = max(fwidth(fwd), fwidth(ax)) * 1.5;
		float in_x = 1.0 - smoothstep(half_w - aa, half_w, ax);
		float in_y = smoothstep(-aa, aa, fwd) * (1.0 - smoothstep(box_length - aa, box_length, fwd));
		inside = in_x * in_y;
		if (inside <= 0.001) {
			discard;
		}
		float edge_x = smoothstep(half_w - 0.08 - aa, half_w - 0.08, ax);
		float edge_y = max(smoothstep(box_length - 0.08 - aa, box_length - 0.08, fwd),
				1.0 - smoothstep(0.0, 0.08 + aa, fwd));
		edge = max(edge_x, edge_y);
		filled = 1.0 - smoothstep(progress * box_length - aa, progress * box_length, fwd);
	} else {
		float r = length(p);
		float aa = fwidth(r) * 1.5;
		float inside_r = 1.0 - smoothstep(reach - aa, reach, r);
		if (shape_mode == 1) {
			inside = inside_r;
			if (inside <= 0.001) {
				discard;
			}
			float edge_r = smoothstep(reach - 0.11 - aa, reach - 0.11, r);
			if (dashed > 0.5) {
				float theta = atan(p.x, -p.y);
				float dash = step(0.0, sin(theta * 24.0));
				edge = edge_r * dash;
			} else {
				edge = edge_r;
			}
			filled = 1.0 - smoothstep(progress * reach - aa, progress * reach, r);
		} else {
			float ang = degrees(abs(atan(p.x, -p.y)));
			float half_arc = arc_deg * 0.5;
			float inside_a = 1.0 - smoothstep(half_arc - 2.0, half_arc, ang);
			inside = inside_r * inside_a;
			if (inside <= 0.001) {
				discard;
			}
			float edge_r = smoothstep(reach - 0.08 - aa, reach - 0.08, r);
			float edge_a = smoothstep(half_arc - 7.0, half_arc - 4.0, ang);
			edge = max(edge_r, edge_a);
			filled = 1.0 - smoothstep(progress * reach - aa, progress * reach, r);
		}
	}
	vec4 c = fill_color * (0.25 + 0.75 * filled);
	c = mix(c, edge_color, edge);
	c = mix(c, flash_color, clamp(flash, 0.0, 1.0));
	ALBEDO = c.rgb;
	ALPHA = c.a * inside;
}
