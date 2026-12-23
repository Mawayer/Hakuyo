// The game's toon look (shaders/toon.gdshader) for townsfolk: same sun, shade band and rim.
// Differences: both sides draw (cloth, hair and nets are single sheets), holes are cut only in npc_net.gdshader,
// and flame colours in the prop strip keep their own light.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled;

#include "res://npcs/npc_skin.gdshaderinc"
