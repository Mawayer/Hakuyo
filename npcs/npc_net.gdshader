// npc.gdshader with the net's holes cut out: Sachi and her net frame only, since discard costs early depth testing.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled;

#define CUT
#include "res://npcs/npc_skin.gdshaderinc"
