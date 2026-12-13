# Asset sources

Every generated asset: tool, task id, inputs/prompt, credits, status.
Rejected generations live in `assets/_rejected/` (not in git).

| Asset | Tool / model | Task id | Input | Credits | Status |
|---|---|---|---|---|---|
| Hero mesh v1 | Meshy multi-image-to-3D, meshy-7.1 geometry, remesh 12k tris (triangle), texture meshy-n1, A-pose, image_enhancement off | `01a26baf-d73e-7265-a257-9b2d5861cf87` | `references/hero_front.jpeg`, `references/hero_back.jpeg` | 30 | **approved** 2026-12-12 → `assets/characters/hero/source/hero_mesh_v1.glb` |
| Monster mesh v1 | Meshy multi-image-to-3D, meshy-7.1 geometry, remesh 8k tris (triangle), texture meshy-n1, A-pose, image_enhancement off | `01a26bc1-9e5a-759c-b14e-2108fd1a2b80` | `references/monster_front.jpeg`, `references/monster_back.jpeg` | 30 | **approved** 2026-12-12 → `assets/characters/monster/source/monster_mesh_v1.glb` |
| Sword v1 | Meshy image-to-3D, smart topology meshy-t2, 2k tris target (1,985), texture meshy-n1 | `01a26bca-055c-779c-a709-6775407878be` | `references/sword.jpeg` | 15 | **approved** 2026-12-12 → `assets/props/sword/source/sword_v1.glb` |
| Buckler v1 | Meshy text-to-3D preview, smart topology meshy-t2, 2k tris target (2,024) + refine texture (inherited model). Prompt: "A small round buckler shield for a chibi fantasy game character, stylized hand-painted low-poly game prop. Simple slightly domed circular dark metal face, thin raised rim, a small rounded central boss, a single short leather strap handle on the back. Chunky clean shapes, no engravings, no spikes." Texture prompt: "Stylized hand-painted game texture, flat painted colors with soft painted highlights, no baked dark shadows. Dark charcoal-grey metal face, a thin crimson red painted ring just inside the rim, darker iron rim and rivets, small dark iron central boss, brown leather strap on the back. Clean, minimal, slightly worn." | preview `01a26bd1-272d-7076-af7e-69da28938830`, refine `01a26bd1-aad0-71ad-a78d-1c47ed33e29f` | text only | 5 + 10 | **approved** 2026-12-12 → `assets/props/buckler/source/buckler_v1.glb` |
| Hero rig | Meshy auto-rig (24 bones, includes walk + run) on the approved hero mesh | `01a26bd4-854a-708f-97b6-d0a205f46f40` | hero mesh v1 | 5 | **approved** 2026-12-12 |
| Monster rig | Meshy auto-rig (24 bones, includes walk + run) on the approved monster mesh | `01a26bd4-98a7-7005-82f3-3e78afcb3561` | monster mesh v1 | 5 | **approved** 2026-12-12 |
| Hero clips ×8 | Meshy animate: idle, slash1, slash2, slash3, block, roll, hurt, death | `01a26bd5-eae6-726c-8788-2d288e0fdebb` | hero rig | 24 | **approved** 2026-12-12 |
| Monster clips ×4 | Meshy animate: idle, attack (hand swipe), hurt, death | `01a26bd5-edc4-7033-a7ad-3e6ba52b9b7f` | monster rig | 12 | **approved** 2026-12-12 |
| Hero clips ×10 (revision 1) | Meshy animate, actions 0, 11, 12, 243, 244, 245 (idles), 14, 15 (runs), 156, 157 (stand dodges). Kept as idle_look, idle_hip, idle_calm (default), idle_relaxed, idle_ready, run2, run3, dash_a (default), dash_b; the big-stretch idle was dropped. The old crouched idle is kept as idle_combat | `01a26c2d-d4de-70c7-86e8-69702a04a58a` | hero rig | 30 | **approved** 2026-12-12 |
| Hero sword attacks ×9 (revision 2) | Meshy animate, actions 4, 92, 105, 102, 240, 241, 221, 199, 202 → sw_attack, sw_double, sw_triple (default combo hits 1-2 via sw_tri1 / sw_tri2), sw_judgment, sw_thrust, sw_combo2, sw_upward, sw_combo, sw_combo1 | `01a26e1c-823c-7496-bc2a-9c8e32d14b94` | hero rig | 27 | **approved** 2026-12-13 |
| Hero blocks and stance ×10 (revision 2) | Meshy animate, actions 139-146, 147, 85 → block2-block10 (block5 default), block_parry, idle_axe | `01a26e1c-8458-7608-9b07-f1a54a4b5934` | hero rig | 30 | **approved** 2026-12-13 |
| Hero custom clips ×6 (revision 2) | Meshy text-to-motion (prime, 10 each) then animate (3 each), prompts describe a sword in the right hand and a round shield on the left forearm: ready stance → idle_stance (combat idle default); shield block brace → block_brace; horizontal right-to-left cut → cut_across; backhand cut → cut_back; overhead downward finisher → cut_overhead (sword hit 3 default); relaxed empty-hands idle → idle_free | motion `01a26e1c-90d9-743e-a2a1-baa4aa571823`, `01a26e1c-9711-763b-96f9-e4af82c09f48`, `01a26e1c-9c50-7592-a5b6-2f715bd2e4a5`, `01a26e1c-a18e-741a-ab78-7a973ce74adc`, `01a26e1c-a984-76a7-9179-1c91280fa0c7`, `01a26e1c-aea7-70d3-a443-d17383c18220`; animate `01a26e1d-b098-7503-a4bd-31bd242cc6a8`, `01a26e1d-b3d7-7430-8b74-1c7b0e96701a`, `01a26e1d-b782-7605-9457-f2deb083cbc1`, `01a26e1d-bb02-7006-8121-3841e39a8383`, `01a26e1d-be59-7001-b5f1-1f08267dbd9a`, `01a26e1d-c128-71db-8094-a4013926efef` | hero rig | 60 + 18 | **approved** 2026-12-13 |

Renamed in revision 2: slash1-3 → punch1-3 (unarmed set), block → block_guard.

Game-ready files (Blender cleanup: merged clips as NLA tracks, origin at feet / grip, textures 1024 / 512, bone shapes cleared):
`assets/characters/hero/hero.glb`, `assets/characters/monster/monster.glb`, `assets/props/sword/sword.glb`, `assets/props/buckler/buckler.glb`.

Running total: 301 credits.
