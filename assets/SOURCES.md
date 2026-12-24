# Asset sources

Every generated asset: tool, task id, inputs/prompt, credits, status.
Rejected generations live in `assets/_rejected/` (not in git).

| Asset | Tool / model | Task id | Input | Credits | Status |
|---|---|---|---|---|---|
| Crossing plate | OpenAI built-in image generation | local V2 | Text-only request for a painted orthographic ferry court with dusk water, lanterns and open playable center. No private assets sent. | No third-party credits | V2 playtest; removed with the Crossing (D108) |
| Ferry dusk score and bell | tools/ferry_audio.gd | local V2 | Original synthesis | 0 | V2 playtest; removed with the Crossing (D108) |
| Crescent and Shield Counter | tools/pose_baker.gd | local V2 | Authored poses in config/hero_moves/*.cfg on the existing Ward | 0 | V2 playtest |
| **Hero head v3 (in the game)** | `tools/hero_rebuild/new_head/` (numpy, Pillow): the hair and face shape of pack 45's test model fitted to Hero body v2, new locks, eyes from the approved drawing, the rest painted by script; hats fitted by `tools/gear_art/make_props.py`; HUD portrait drawn from the model | local | `Deliverables/neon/45-hero-reimagine/model/hero_reimagine_test.glb`, `directions/dir_a_face.png` | 0 | **approved** by Lior 2026-12-24 (D212) → `assets/characters/hero/hero.glb`, `assets/ui/hud38/portrait.png` |
| **Hero body v2 (in the game)** | `tools/hero_rebuild/` (numpy, scipy, Pillow, numba): new ring topology for clothes and limbs, the sculpt's own head cleaned and relaxed, weights from the v1 rig, texture and armor painted by script | local | Neon's pack 45, Direction A: `Deliverables/neon/45-hero-reimagine/model/hero_reimagine_test.glb` (Meshy, credits counted in its `04-meshy-test-model.md`); armor from packs 40a and 40b | 0 | Design **approved** by Lior 2026-12-23 (D181) → `assets/characters/hero/hero.glb`, `assets/gear/*_armor.png`, `*_boots.png` |
| Hero mesh v1 | Meshy multi-image-to-3D, meshy-7.1 geometry, remesh 12k tris (triangle), texture meshy-n1, A-pose, image_enhancement off | `01a26baf-d73e-7265-a257-9b2d5861cf87` | `references/hero_front.jpeg`, `references/hero_back.jpeg` | 30 | **approved** 2026-12-12 → `assets/characters/hero/source/hero_mesh_v1.glb` |
| Monster mesh v1 | Meshy multi-image-to-3D, meshy-7.1 geometry, remesh 8k tris (triangle), texture meshy-n1, A-pose, image_enhancement off | `01a26bc1-9e5a-759c-b14e-2108fd1a2b80` | `references/monster_front.jpeg`, `references/monster_back.jpeg` | 30 | **approved** 2026-12-12 → `assets/characters/monster/source/monster_mesh_v1.glb` |
| Sword v1 | Meshy image-to-3D, smart topology meshy-t2, 2k tris target (1,985), texture meshy-n1 | `01a26bca-055c-779c-a709-6775407878be` | `references/sword.jpeg` | 15 | **approved** 2026-12-12 → `assets/props/sword/source/sword_v1.glb` |
| Sword looks (D140) | No generation | n/a | `sword.glb` is Sword v1's game-ready file with its original texture again; `sword_dual.glb` is the Duelist's drawn pair: Astra 34's tapered-grip geometry with that same texture. Astra 31's blue Frostleaf copies of the two were removed, unused, at Lior's say-so (Dec 23) | 0 | plain pair is the shape hits are measured with; since D182 the hero is seen holding pack 39's models; pack 39 has its own Frostleaf |
| Sights and lamps on the coast road (D218) | No generation: 21 pieces of Astra's pack 14 (`Deliverables/astra/14-island-kit/`), cut out by `tools/coast/kit_cut.py` and set along the road by `tools/coast/roadside_bake.gd` | n/a | `region1/roadside.scn`, `region1/roadside_pieces.res` | 0 | in the game |
| Tide Cave (D216) | No generation: Astra packs 15 and 29, authored geometry, paint and baked light (`Deliverables/astra/29-warden-attacks/Cave/source/`: `cave.py` builds it, `pack.gd` packs the scene) | n/a | `region1/tide_cave.scn`, the delivered `Cave/TideCave.scn` unchanged | 0 | in the game |
| Weapons and shields (D182) | No generation: Astra pack 39, authored geometry and paint (`Deliverables/astra/39-weapon-set/source/build.py`) | n/a | `p1`–`p5` pikes, `s1`–`s5` blades with `_dual` versions for the hands, `k1`–`k3` kites. Vertex colours hold the outline's directions (`tools/gear_art/outline_normals.py`). Shrine-Iron's and Stormfork's colours are changed from the pack's (`tools/gear_art/repaint.py`). Icons of Stormfork, Cinder & Gale, Tidecrest, Shrine-Iron Pike and Dawnbell Kite: `tools/gear_art/icons.cjs` | 0 | in use |
| Armor, helmets and gloves with a shape (D214, D215) | No generation: `tools/gear_art/fitted.py` (numpy, Pillow), drawn after pack 41's item icons; Tier 3's paint is pack 40b's in other colours (`tools/gear_art/tier3_paint.py`) | local | `fit_*` chests, `hlm_*` helmets and headbands, `glv_*` gloves; `assets/gear/t3_*` | 0 | in use |
| Buckler v1 | Meshy text-to-3D preview, smart topology meshy-t2, 2k tris target (2,024) + refine texture (inherited model). Prompt: "A small round buckler shield for a chibi fantasy game character, stylized hand-painted low-poly game prop. Simple slightly domed circular dark metal face, thin raised rim, a small rounded central boss, a single short leather strap handle on the back. Chunky clean shapes, no engravings, no spikes." Texture prompt: "Stylized hand-painted game texture, flat painted colors with soft painted highlights, no baked dark shadows. Dark charcoal-grey metal face, a thin crimson red painted ring just inside the rim, darker iron rim and rivets, small dark iron central boss, brown leather strap on the back. Clean, minimal, slightly worn." | preview `01a26bd1-272d-7076-af7e-69da28938830`, refine `01a26bd1-aad0-71ad-a78d-1c47ed33e29f` | text only | 5 + 10 | **approved** 2026-12-12 → `assets/props/buckler/source/buckler_v1.glb` |
| Pike v1 | An existing Meshy model in the account (a stylized winged pike), downloaded by Neon for its pike plan; not generated for this task | `01a25755-9820-70d9-9b34-905ca259471c` | none | 0 | **approved** 2026-12-15 (pike PR) → `assets/props/pike/source/pike_v1.glb` |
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

## Next-phase assets (2026-12-13, branch `claude/meshy-assets`)

Made from the briefs in `Deliverables/asset_briefs.md` and decisions D12 / D13 in `AntigravityInbox/04_decisions.md`. Lior told the session to do the work without asking about credits. Concept images (Meshy text/image-to-image, model nano-banana-pro, 9 credits each) are in `references/concepts/` (Godot-ignored).

| Asset | Tool / model | Task id | Input | Credits | Status |
|---|---|---|---|---|---|
| Boss 1 concept, front (Tall Bell-Cloak Warden) | image-to-image, nano-banana-pro | `01a270ba-e1f4-758e-bef2-d887d6febe14` | `references/monster_front.jpeg` + brief prompt | 9 | approved → `references/concepts/boss_dungeon_1_front.png` |
| Boss 1 concept, back | image-to-image, nano-banana-pro | `01a270bb-bab7-7407-a1de-dfed703aa899` | the front image | 9 | approved → `boss_dungeon_1_back.png` |
| Shrine maiden concept v1 (holding a wand, arms not in A-pose) | image-to-image, nano-banana-pro | `01a270ba-ec5f-7043-b841-c0e08f73c7c9` | `references/hero_front.jpeg` | 9 | rejected (pose not riggable) |
| Shrine maiden concept, front (v2, A-pose) | image-to-image, nano-banana-pro | `01a270bb-c034-76fc-a3bc-13283b956525` | v1 + `hero_front.jpeg` | 9 | approved → `shrine_maiden_front.png` |
| Shrine maiden concept, back | image-to-image, nano-banana-pro | `01a270bc-8b1e-76d1-95cb-fc695c5568f2` | the front image | 9 | approved → `shrine_maiden_back.png` |
| Old Haru concept v1 (ledger held under the arm) | image-to-image, nano-banana-pro | `01a270ba-f6ad-7590-8d27-81050283aefb` | `hero_front.jpeg` | 9 | rejected (arm locked to body) |
| Old Haru concept, front (v2, A-pose, ledger on a cord at the hip) | image-to-image, nano-banana-pro | `01a270bb-cc76-7758-9d2f-533401309b59` | v1 + `hero_front.jpeg` | 9 | approved → `old_haru_front.png` |
| Old Haru concept, back | image-to-image, nano-banana-pro | `01a270bc-8f28-77cc-bd2d-343040c39b07` | the front image | 9 | approved → `old_haru_back.png` |
| Dusk floor v1 (brick rows, orange grout) | text-to-image, nano-banana-pro | `01a270ba-fd5e-72ce-82b3-a8579990e6d9` | brief prompt | 9 | rejected (too busy, high contrast) |
| Dusk floor v2 | text-to-image, nano-banana-pro, 1024² | `01a270bb-f1d3-736a-a5ae-a84e788e816b` | brief prompt, tightened for low contrast | 9 | approved → `assets/environment/floor_dusk.png`. Its edge seam is mild (mean edge step 0.009–0.012 vs 0.006 inside); a cross-fade fix left ghost joints, so the original is kept |
| Dusk backdrop | text-to-image, nano-banana-pro, 16:9 (1376×768) | `01a270ba-ff4b-7649-919f-b36b252ded68` | brief prompt | 9 | approved → `assets/environment/backdrop_dusk.png` |
| Portraits ×5: Knight calm / guarded, Haru dry / quiet, maiden | image-to-image, nano-banana-pro | `01a270be-cecc-74fd-b61e-e986b3029126`, `01a270be-d5bd-7158-9e5d-a9a0660166c1`, `01a270be-dc5b-741a-822a-ea9035e4d777`, `01a270be-e217-714e-93c2-45fe0ed633f5`, `01a270be-e741-774a-9edc-308e18523e8a` | `hero_front.jpeg`, Haru / maiden fronts | 45 | approved → `assets/portraits/portrait_*.png` (1024²) |
| Boss 1 mesh | multi-image-to-3D, meshy-7.1, remesh 11k tris (triangle), texture meshy-n1, A-pose, image_enhancement off | `01a270bc-8016-72b1-b9ae-291e70d00d34` | boss front + back | 30 | approved |
| Shrine maiden mesh | multi-image-to-3D, same settings, 9k tris | `01a270bd-4a72-76eb-bb41-8bc9e964d3eb` | maiden front + back | 30 | approved |
| Old Haru mesh | multi-image-to-3D, same settings, 8k tris | `01a270bd-55b1-70d1-ac1f-e1fd13c08b21` | Haru front + back | 30 | approved |
| Boss 1 rig | Meshy auto-rig, height 1.9 m (24 bones, same names as the hero and cultist rigs: one shared rig family per D12; includes walk + run) | `01a270be-58eb-752b-9998-48868eb9cc19` | boss mesh | 5 | approved |
| Shrine maiden rig | Meshy auto-rig, 1.15 m (24 bones) | `01a270bf-b789-72dd-be4b-f8d1d34682a0` | maiden mesh | 5 | approved |
| Old Haru rig | Meshy auto-rig, 1.1 m (24 bones) | `01a270bf-c9f4-746c-be00-35617904eeeb` | Haru mesh | 5 | approved |
| Boss 1 clips ×7 | Meshy animate, actions 0, 128, 99, 127, 382, 178, 189 → idle, swipe_attack (Heavy Hammer Swing), swipe_alt (Reaping Swing), red_slam (Charged Ground Slam), hurt, death; 382 Jump and Slam is a full flip and was dropped | `01a270bf-3fe5-73a6-8fdb-5e2966b67658` | boss rig | 21 | approved (6 of 7 kept) |
| Cultist cast clips ×4 on the existing monster rig | Meshy animate, actions 125, 126, 129, 131 → cast_alt, summon_rite, cast_bolt; 131 (a spin) dropped | `01a270bb-241f-71a9-b06d-7f42e0f0a5cd` | monster rig `01a26bd4-98a7-7005-82f3-3e78afcb3561` | 12 | approved (3 of 4 kept) |
| Shrine maiden clips ×4 | Meshy animate, actions 243, 1, 130, 125 → idle_float, glide_follow, cast_heal, cast_cleanse | `01a270c1-b00e-759e-a15c-a3bef879bb94` | maiden rig | 12 | approved |
| Old Haru clips ×4 | Meshy animate, actions 0, 38, 313, 309 → idle, idle_doze, talk_gesture, talk_hip | `01a270c1-b1bf-7382-a709-b72f119bb820` | Haru rig | 12 | approved |
| Caster staff | text-to-3D preview, smart topology meshy-t2, 1.5k target + refine texture (inherited). Prompt: twisted dark ritual staff, spiral head, violet crystal, cloth wraps, paper talisman | preview `01a270bc-e092-70af-8b6e-d77470823bb4`, refine `01a270be-7995-7003-a33e-396d2d2c59b7` | text only | 5 + 10 | approved → `assets/props/cultist_staff/cultist_staff.glb` |
| Summoner censer | text-to-3D preview, smart topology meshy-t2, 1.5k target + refine texture. Prompt: hanging pierced iron incense censer on a short chain with a wooden handle | preview `01a270bc-f19b-7796-9dea-35b2cf02bf59`, refine `01a270be-8df2-7675-98b5-5e5973d6e7d5` | text only | 5 + 10 | approved → `assets/props/cultist_censer/cultist_censer.glb` |

Game-ready files (Blender 5.2 headless: clips merged as NLA tracks, origin at the feet, textures 1024; props welded, floating fragments removed, origin at the grip, textures 512):

| File | Tris | Height | Clips |
|---|---:|---:|---|
| `assets/characters/boss_dungeon_1/boss_dungeon_1.glb` | 11,000 | 1.93 m | idle, walk, run, swipe_attack, swipe_alt, red_slam, hurt, death |
| `assets/characters/cultist_caster/cultist_caster.glb` | 8,000 | 1.14 m | the monster's idle, walk, run, attack, hurt, death + cast_bolt, summon_rite, cast_alt; crimson trim recoloured violet-indigo in the texture (0 credits). Tall split hood by `tools/make_cultist_heads.py` (D196, 0 credits), 1.41 m to its tips |
| `assets/characters/cultist_summoner/cultist_summoner.glb` | 8,000 | 1.14 m | same clips; trim recoloured to faded bone-gold, cloak lifted to ash grey (0 credits). Bell frame by `tools/make_cultist_heads.py` (D196, 0 credits), 1.48 m to its top |
| `assets/characters/shrine_maiden/shrine_maiden.glb` | 9,000 | 1.11 m | idle_float, glide_follow, cast_heal, cast_cleanse (no hurt / death: she can't be hit) |
| `assets/characters/old_haru/old_haru.glb` | 8,000 | 1.08 m | idle, idle_doze, talk_gesture, talk_hip |
| `assets/props/cultist_staff/cultist_staff.glb` | 1,478 | 0.95 m | origin at 45% of the height (grip) |
| `assets/props/cultist_censer/cultist_censer.glb` | 1,411 | 0.32 m | origin at the handle (top) |
| `assets/props/pike/pike.glb` | 2,199 | 1.00 m (1.10 m in game) | `tools/prop_cleanup/build_pike.py`: plain shaft shortened and thickened 20%, origin at the grip (a third from the butt), texture 512 |

`assets/characters/monster/monster.glb` is unchanged; the caster and summoner are full copies of it with the extra clips. The tier B / C variants and the summoner minions stay palette swaps in the shader, as the brief says. Nothing is wired into the game yet: `config/assets.cfg` and the code are untouched.

This round: 336 credits (16 images × 9 = 144; meshes 90; rigs 15; clips 57; props 30). Balance went from 609 to 273.

Running total: 637 credits.

## Parked assets (imported, not wired yet)

These are approved and kept on purpose; no script or scene uses them until Area 1 is built (Neon's audit of 2026-12-15 flagged them as orphans):
`assets/environment/floor_dusk.png`, `assets/environment/backdrop_dusk.png` (the `[environment]` paths in `config/assets.cfg` are empty), `assets/portraits/portrait_maiden.png`, `assets/characters/old_haru/old_haru.glb`, `assets/characters/shrine_maiden/shrine_maiden.glb`.

## Skill icons

`assets/ui/skills/*.png`: the 14 icons of Astra pack 37 (`Deliverables/astra/37-skill-icons/`, original vector work, `icons.svg` is the editable master); no credits spent. Imported with mipmaps, as they are drawn well under their 256 px.

## The island's map

`assets/ui/map/dusk_coast.png` and `marks.png`: made by `tools/map/map_paint.py` from Astra's photo of the island from above (`Deliverables/astra/42-region1-map/qa/overhead.png`) and the compass frame of pack 38; the marks are drawn by the script. No credits spent. Imported with mipmaps, as the minimap draws them small.

## Music

`assets/music/*.ogg`: **music generated with Stable Audio** (web, Free plan, 2026-12-23) from the takes and prompts listed in `Deliverables/audio/music/SOURCES.md`. Cut to a loop and levelled with `tools/music/loop_cut.py`, encoded with `tools/music/to_ogg.py`. The raw takes stay outside Git. A Steam release must declare AI content.

| File | From the take | Cut |
| --- | --- | --- |
| `dusk_coast.ogg` | `dusk_coast_loop.wav` | 32 bars from 14.60 s, -16 LUFS |
| `tide_cave.ogg` | `tide_cave_loop.wav` | 36 bars from 13.90 s, -17.5 LUFS |
| `boss_warden_p1.ogg` | `boss_warden_p1_loop.wav` | 44 bars from 57.23 s, -14.5 LUFS |
