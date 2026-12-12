# Asset sources

Every generated asset: tool, task id, inputs/prompt, credits, status.
Rejected generations live in `assets/_rejected/` (not in git).

| Asset | Tool / model | Task id | Input | Credits | Status |
|---|---|---|---|---|---|
| Hero mesh v1 | Meshy multi-image-to-3D, meshy-7.1 geometry, remesh 12k tris (triangle), texture meshy-n1, A-pose, image_enhancement off | `01a26baf-d73e-7265-a257-9b2d5861cf87` | `references/hero_front.jpeg`, `references/hero_back.jpeg` | 30 | **approved** 2026-12-12 → `assets/characters/hero/source/hero_mesh_v1.glb` |
| Monster mesh v1 | Meshy multi-image-to-3D, meshy-7.1 geometry, remesh 8k tris (triangle), texture meshy-n1, A-pose, image_enhancement off | `01a26bc1-9e5a-759c-b14e-2108fd1a2b80` | `references/monster_front.jpeg`, `references/monster_back.jpeg` | 30 | **approved** 2026-12-12 → `assets/characters/monster/source/monster_mesh_v1.glb` |
| Sword v1 | Meshy image-to-3D, smart topology meshy-t2, 2k tris target (1,985), texture meshy-n1 | `01a26bca-055c-779c-a709-6775407878be` | `references/sword.jpeg` | 15 | **approved** 2026-12-12 → `assets/props/sword/source/sword_v1.glb` |
| Buckler v1 | Meshy text-to-3D preview, smart topology meshy-t2, 2k tris target (2,024) + refine texture (inherited model). Prompt: "A small round buckler shield for a chibi fantasy game character, stylized hand-painted low-poly game prop. Simple slightly domed circular dark metal face, thin raised rim, a small rounded central boss, a single short leather strap handle on the back. Chunky clean shapes, no engravings, no spikes." Texture prompt: "Stylized hand-painted game texture, flat painted colors with soft painted highlights, no baked dark shadows. Dark charcoal-grey metal face, a thin crimson red painted ring just inside the rim, darker iron rim and rivets, small dark iron central boss, brown leather strap on the back. Clean, minimal, slightly worn." | preview `01a26bd1-272d-7076-af7e-69da28938830`, refine `01a26bd1-aad0-71ad-a78d-1c47ed33e29f` | text only | 5 + 10 | awaiting approval |

Running total: 90 credits.
