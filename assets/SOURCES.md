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

Game-ready files (Blender cleanup: merged clips as NLA tracks, origin at feet / grip, textures 1024 / 512, bone shapes cleared):
`assets/characters/hero/hero.glb`, `assets/characters/monster/monster.glb`, `assets/props/sword/sword.glb`, `assets/props/buckler/buckler.glb`.

Running total: 166 credits.
