# Astra 20 · Playable skill showcase

[Launch Play.bat](Showcase/Play.bat) · [Full-resolution gallery](Showcase/Gallery.html) · [Measured costs](Showcase/shots/costs.csv) · [Frame log](Showcase/shots/frames.csv) · [Nave grid](Showcase/shots/nave.csv)

Lior approved all three directions. The ten new effects run in **Showcase/**, a fresh copy of the 19 cave with its own Godot project. The earlier **Cave/** directory remains the doorway study. The files in **Sheets/** are the original concept references. No game integration, gameplay event changes, AI, damage or new audio.

## Play and compare

Double-click **Showcase/Play.bat** on Lior’s PC. It imports the preview and starts Stage.tscn through the shared Godot lock. The chosen move loops. Use R to restart, Space to pause, left/right to step one 60 Hz frame, S to toggle quarter speed, F to hide or restore effects, Z for detail or game zoom and Esc to exit. E selects Crystal Flurry and toggles its F5 fast entry. Q and W are preview shortcuts for the two simultaneous casts. P swaps between the overview and the highest measured camera position. To see the worst case, press **Q then P**, then **W** to compare Spiral with the same camera.

| Key | Skill and clip | Contact timing in 60 Hz frames | Peak effect calls | Peak effect primitives |
|---|---|---|---:|---:|
| 1 | [Thrust](Showcase/shots/skill01.png) · knight_jab1–3 | Local F12, F11, F18. Chained at F12, F31, F57 | 2 | 50 |
| 2 | [Shieldquake](Showcase/shots/skill02.png) · knight_aegis | Rim at F31. Floor seams fade by F47 | 2 | 712 |
| 3 | [Breakthrough](Showcase/shots/skill03.png) · knight_rush → knight_impact | Run F8–30. Stop +6, +14, +22 | 2 | 74 |
| 4 | [Guardian’s Roar](Showcase/shots/skill04.png) · knight_roar | Spirit F7, shout F13, crest reaches 6 m at F23, out F32 | 3 | 1,212 |
| 5 | [Guard break](Showcase/shots/skill05.png) · shield_block → hurt | Show guard for 12f. Break at hurt F0, out +18 | 2 | 128 |
| 6 | [Blade Combo](Showcase/shots/skill06.png) · twin_cut1–4 | Local F7, F7, F8, F11/F13. Chained F7, F21, F35, F53/F55 | 2 | 152 |
| 7 | [Crystal Flurry](Showcase/shots/skill07.png) · twin_cross | F7, 12, 17, 22, 27, 32, 37, 42, 47, 51, fan F56 | 2 | 170 |
| 8 | [Passing Cut](Showcase/shots/skill08.png) · twin_rush → twin_impact | Run F7–23. Stop +8, spiral out +18 | 2 | 438 |
| 9 | [Blade Spiral](Showcase/shots/skill09.png) · twin_spin | Sweep F11–35, front passes F16, F28, F34, out F45 | 2 | 698 |
| 0 | [Bell Slam](Showcase/shots/skill10.png) · bell_slam | Fixed dashed 3.5 m radius, crest F61, contact F72, danger clears by F80, ripple fades F90 | 3 | 540 |

These are measured maximum differences between identical rendered frames with the complete effect hidden and shown. Each skill is below both limits of 4,000 primitives and four draw calls. The isolated screenshots use detail views. Cost measurements use the 9.4 m game camera. Screenshot frames were selected for legibility and may differ from the highest cost frames.

## Simultaneous casts in the Bell-Keeper’s Nave

The full R5 wave contains one Elite, two Cultists, one Cinder Caster, one Summoner and two Bound Shades. The preview keeps all seven on their original markers and adds the Ward with class weapons, Shiori and the 2.40 m Bell Warden. The Warden stands at (−0.45, 0, 32.4). His original warning from 19 is replaced inside this showcase with the new effect. The two skill clocks share a common impact at Warden F72. Roar starts at F59 and Spiral at F44, so Roar F13 or the upper blade’s F28 lines up with the slam.

| Pair | Peak frame | Identical pose without FX | FX only | Full view | Remaining primitives |
|---|---|---:|---:|---:|---:|
| [Q · Roar + Slam](Showcase/shots/worst10.png) | F75 | 37 / 113,218 | 6 / 1,752 | **43 / 114,970** | 5,030 |
| [W · Spiral + Slam](Showcase/shots/worst11.png) | F78 | 37 / 110,645 | 5 / 1,238 | **42 / 111,883** | 8,117 |

Each cell shows draw calls / primitives. The highest measured view uses the full wave and normal zoom at (0, 0, 31). The first tied position was (−2, 0, 32). Both were held and captured. [Roar alternate](Showcase/shots/peak10.png) · [Spiral alternate](Showcase/shots/peak11.png). The centered overview peaked at 43 / 112,528 and 42 / 109,441. [Roar on contact](Showcase/shots/contact10.png) · [Spiral on contact](Showcase/shots/contact11.png) · [Bell wind-up](Showcase/shots/warning.png)

### Verification

- Godot 4.8 stable, GL Compatibility on Intel UHD, 1920 × 1080, orthographic −30° pitch and 45° yaw. The isolated scene uses the dressed R5 floor and hides other actors. The stress scene keeps all ten characters. No HUD, external spells, floating damage text, game logic or live shadow maps are included.
- source/measure.gd measured 1,266 complete frame pairs at integer clip frames. It compares whole-renderer totals with the same camera and animation pose. All deltas matched the submitted triangles and surfaces. The fast-entry variant uses a suffix of the same Flurry clip.
- source/grid.gd sampled 696 player-centred views per pairing at peak effect geometry across the 1 m Nave grid at 9.4 and 8.272 m. It excluded positions too close to a character. Of those, 69 per pairing kept every character within the conservative framing check. The peak was the same across both sets. The 120,000 threshold is a primitive budget, not an FPS result.
- The launcher passed its startup check. source/controls.gd exercised the skill keys, both stress combinations, fast entry, stepping, pause, slow mode, effects visibility and zoom. The sampled shield shoe was 2.23 mm above the floor on F31.
- Live gameplay may use different travel distances or play rates. This fixture uses the full 3.6 m run for both rushes, a 1.2 m Shieldquake advance and the existing hurt pose compressed to a 30-frame guard-break recovery. Those choices are preview-only. The first impact frame is relative to the actual stop. For live integration bind to the stop event, and keep the normal animation clock for the flurry after skipping preparation. Recheck frame time and full combat overhead in the game before integration.

### Implementation files

- **Showcase/Stage.tscn and Stage.gd** provide the clip player, keys, grip transforms, timing, and simultaneous casts. The Ward's right and left hand bones drive the pike, kite and twin swords. The blade history is sampled from the actual clips. The Kite Shield is 0.46 m and twin swords are each 80% of the 0.62 m sword.
- **Brush.gd, Echo.gd, Paint.gdshader and Crimson.gdshader** draw the batched trails, tapered seams, faceted shards, contact glints, silver fallen knight with pale gold crest, and the crimson warning. Guardian uses gold and pearl. Duelist uses cyan, blue and silver. No separate draw per spark, shard or enemy.
- **Clips/** contains the [main animation library](https://github.com/Mawayer/Hakuyo/blob/main/assets/characters/hero/moves.res) verified against GitHub blob ffee570d3578a4ddc7c02d42f86abb313ce3338e, plus the approved 10 Duelist, 11 Roar and 12 Shieldquake libraries under distinct animation names. The copied 16 Warden GLB provides bell_slam. props/ contains the original sword, one-handed pike and Kite Shield copies. These review libraries must stay separate from the game's shared library.
- **Living.tscn, Living.gd, TideCave.scn, assets/, reference/** and the support shader and launch files are preview copies from 19. Living.gd and TideCave.scn still match their originals by SHA-256. Play.bat launches the new stage using the local project.godot. The old warning shader stays as a dependency of the copied cave.
- **source/** contains the Godot checks, captures and gallery builder. **shots/** contains full PNGs and the three measurement CSVs. **cache/** and **.godot/** are generated scratch data. To reproduce, run Play.bat once and exit. From Showcase, run powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Run.ps1 --disable-vsync -s source/measure.gd. Repeat with grid.gd, views.gd and controls.gd in source/, then run python -B source/gallery.py.

---


## Earlier doorway preview and concept sheets

[Review every crossing and sheet](Review.html) · [Walk the copied cave](Cave/Walk-Living-Cave.bat) · [Guardian](Sheets/Guardian.png) · [Duelist](Sheets/Duelist.png) · [Bell Warden](Sheets/Bell-Warden.png)

The doorway study remains separate. Its B key shows the earlier preview from 19. The approved skill builds and measured figures are above.

## Doorway review

Run Cave/Walk-Living-Cave.bat on the development PC. The local wrapper shares the Godot lock and runs the copy at 1920 × 1080 internally. Use **T** to walk from the entrance, **F** to toggle the cutaway, **1–7** to jump, **WASD** to steer and **Shift** to run. **Z** swaps the two gameplay zooms. **Tab** retains the wave switch. **Home** resets, **Esc** exits.

The dressed mesh combines floor and prop geometry by area. Cave/Living.gd duplicates its material in memory. Cave/source/fade.txt and reveal.txt add two view-space capsules centred 0.62 m and 0.77 m above the respective roots. Only raised scenery in front of either actor is eligible. A 0.34 m clear core feathers out to 0.84 m, with depth falloff from 0.07 to 0.48 m. The edge uses a stable screen-door pattern that may show fine stippling up close. As the characters move clear, the original pixels return without a timer. Water, floor, actor materials, routes, lighting and collisions stay unchanged. The fade applies to other raised props if they block a character, including lamps and the exit torii.

### Matched captures

The [offline viewer](Review.html) switches between the Ward and Shiori at every passage. Each pair holds the camera, pose, monster group and actor positions fixed. The two actor samples are different moments in the same tour. For the selection, source/crossings.py projected the cave triangles from brief 15 against 15 body probes per character along 19's recorded path. source/pairs.gd froze animation playback for the pairs and toggled only the material setting.

| Passage | Frame for Ward / Shiori | Ward | Shiori |
|---|---|---|---|
| Landing → Floodgate | 432 / 465 | [Before](Cave/shots/D1_Ward_before.png) · [After](Cave/shots/D1_Ward_after.png) | [Before](Cave/shots/D1_Shiori_before.png) · [After](Cave/shots/D1_Shiori_after.png) |
| Floodgate → Causeway | 864 / 873 | [Before](Cave/shots/D2_Ward_before.png) · [After](Cave/shots/D2_Ward_after.png) | [Before](Cave/shots/D2_Shiori_before.png) · [After](Cave/shots/D2_Shiori_after.png) |
| Causeway → Cistern | 1404 / 1437 | [Before](Cave/shots/D3_Ward_before.png) · [After](Cave/shots/D3_Ward_after.png) | [Before](Cave/shots/D3_Shiori_before.png) · [After](Cave/shots/D3_Shiori_after.png) |
| Cistern → Nave | 1872 / 1905 | [Before](Cave/shots/D4_Ward_before.png) · [After](Cave/shots/D4_Ward_after.png) | [Before](Cave/shots/D4_Shiori_before.png) · [After](Cave/shots/D4_Shiori_after.png) |
| Nave → Shrine | 2337 / 2346 | [Before](Cave/shots/D5_Ward_before.png) · [After](Cave/shots/D5_Ward_after.png) | [Before](Cave/shots/D5_Shiori_before.png) · [After](Cave/shots/D5_Shiori_after.png) |
| Shrine → Arena | 2583 / 2631 | [Before](Cave/shots/D6_Ward_before.png) · [After](Cave/shots/D6_Ward_after.png) | [Before](Cave/shots/D6_Shiori_before.png) · [After](Cave/shots/D6_Shiori_after.png) |
| North torii → Exit | 2838 / 2817 | [Before](Cave/shots/D7_Ward_before.png) · [After](Cave/shots/D7_Ward_after.png) | [Before](Cave/shots/D7_Shiori_before.png) · [After](Cave/shots/D7_Shiori_after.png) |

The two shrine-to-arena pairs are byte-identical before and after because neither character was obstructed. The torii masks the Ward at the end. Shiori never crosses behind that post on this route, so her sample shows the earlier approach. All 14 [matched pairs](Cave/shots/pairs.csv) have identical draw and primitive counts. The [continuous tour](Cave/shots/continuous.csv) took 2,839 frames and peaked at 33 draws and 105,724 primitives, matching 19's independent maxima. The additional 240-frame R5 hold peaked at 101,446 primitives. [Walking and running](Cave/shots/walk.txt) passed all seven rooms, with the launcher exiting successfully in the startup test. Shader time was not profiled. The SHA-256 checks for 19's Living.gd and TideCave.scn match the pre-work values. The copied scene itself is byte-identical.

## Skill selections

Read at 60 Hz from F0. Each thrust or cut resets the local frame. Travel ends on collision or at maximum range. For both E skills, +0 is the actual start of the impact clip. Elsewhere + means frames after the listed event. Follow animation playback speed, stops and cancels in any future integration.

### Guardian · G1–G5

Use cream-white steel #FFF8DE, pale gold #FFD37F and a little amber #FF9E42 for breakage. Painted, short glints leave the shield silhouette readable. Reserve the broad cool silver echo for Roar. Keep gold away from the floating crit-number area.

| Pick | Wind-up | Contact | Fade | Shape and upper allocation per cast |
|---|---|---|---|---|
| G1 Thrust | F0–11, 0–10, 0–17 | F12, 11, 18 | Each +1–7 | Trace the pike socket in a single narrow taper. One tip spark only on contact. 160 trail + 260 sparks = **420 / 2 calls** |
| G2 Shieldquake | F0–30, brighten the lower rim in descent | F31 | F32–47 | A rim spark, chipped circle and radial seams stay within the 1.85 m landing radius. 640 seams + 480 band + 720 chips = **1,840 / 3** |
| G3 Breakthrough | F0–7, low wakes F8 to stop by F30 | Stop +6, +14, +22 | Wakes end at stop, last pulse +23–30 | Two boot-height streaks end at the obstacle. Three forward pulses mark pike hits, with the last brightest. 320 wakes + 360 pulses + 480 flecks = **1,160 / 3** |
| G4 Guardian’s Roar | F0–12, echo starts F7 | F13 shout and immediate 6 m boundary | Crest reaches edge F23, spirit gone F28, ring gone F32 | A faceted fallen knight rises behind the planted hero. A hollow silver wave leaves the interior visible. 1,200 echo + 960 rings + 360 breath and motes = **2,520 / 3** |
| G5 Guard break | Instant | F0 guard depletion | F1–18 | Four fragments of an amber shield outline fall inward while the actual shield stays intact. 384 outline + 256 embers = **640 / 2** |

### Duelist · D1–D4

Use silver #E4F7FF along the leading edges, glacier cyan #65E5FF on the near blade and deeper blue #518DFF on the return. Split each trail into a bright edge and a translucent painted flank. Keep the X exclusive to the end of the basic combo.

| Pick | Wind-up | Contact | Fade | Shape and upper allocation per cast |
|---|---|---|---|---|
| D1 Blade Combo | F0–6, 0–6, 0–7, 0–10 | Right F7, left F7, right F8, left F11 then right F13 | Each +1–5 | Short alternating trails, then one converging X with a single hit confirmation. 640 paired trails + 220 contacts = **860 / 2 calls** |
| D2 Crystal Flurry | F0–4 optional, hands settle F5–6 | F7, 12, 17, 22, 27, 32, 37, 42, 47, 51 then F56 | Each needle ≤4f, fan F57–66 | Ten staggered parallel cuts. Nine crystal points and 13 chips open forward ±45° on the single finisher. 660 streaks + 540 shards + 360 flash and chips = **1,560 / 3** |
| D3 Passing Cut | F0–6, twin wakes F7 to stop by F23 | Stop +8 | +9–18 | Two low lines curl up into one airborne corkscrew. The far side stays thin to expose the hero. 360 wakes + 640 spiral + 240 flash = **1,240 / 3** |
| D4 Blade Spiral | F0–10 | F11–35 sweep, blade passes near F16, 28, 34 | F36–45 | Two distinct heights turn around a grounded pivot, inside 1.55 m. 720 high + 720 low + 240 spray = **1,680 / 3** |

Crystal Flurry fast entry after hit four or Passing Cut starts at source F5. Subtract five from every contact, giving F2, 7, 12, 17, 22, 27, 32, 37, 42, 46 and 51. Preserve the rhythm and remove only preparation.

### Bell Warden · W0–W2, one continuous skill

Keep #FF4251 crimson exclusive to danger, with a dark plum underlay and brief coral highlights. The fixed dashed rim is the gameplay boundary. The player should never have to infer the radius from flying debris.

- **W0** at F0 draws a dashed 3.5 m boundary. A low-opacity fill grows inside it over F0–71. One 2-triangle floor card.
- **W1** intensifies the mask and palms at the high pose near F61. The hands descend F62–71. Allow 160 more primitives in one accent batch.
- **W2** at F72 places two short flashes under the palms and one low ripple that stays inside the warning. The fill and rim disappear by F79. Remaining fragments fade through F90. The rest of recovery stays clear. No second impact.
- The complete Warden effect peaks at **1,460 primitives / 3 calls**, including the 2-triangle card, up to 160 accents and a 1,298-primitive allowance for the ripple, flashes and fragments. The three sheet rows show cumulative ceilings, not additive passes.

### Basis and performance limits

[Hero playback on GitHub main](https://github.com/Mawayer/Hakuyo/blob/main/scripts/actors/hero.gd) and [move configuration](https://github.com/Mawayer/Hakuyo/blob/main/config/hero_moves.cfg) informed the pike hits, Shieldquake, travel, E contact offsets and radial limits. Use the [approved Duelist animation draft](../10-duelist-anim/NOTES.md) and [Roar draft](../11-guardian-roar/NOTES.md) for the proposed set. Main at review time still lists basic Duelist hit frames 9, 8, 10, 13 and two Q strikes. D1 and D2 depend on the newer clips and events. Warden reference comes from [16](../16-monsters/NOTES.md) and the existing [19 preview](../19-living-cave/NOTES.md).

The original sheet costs below the doorway review are **proposed peak allocations**, including simultaneous strokes, repeated hits, sparks and fading tails. Use one shared material batch per listed component, no independent draw per enemy or particle, no shadow casting and no whole-character duplicate for Roar. Each proposal stays below 4,000 primitives and 4 calls. The largest proposed effect adds 2,520 to the measured 105,724, projecting **108,244 primitives** and at most 36 calls against the independent peak. See the measured results at the top of this file. This estimate excludes unrelated combat UI and other simultaneous casts.

### Files

Cave/ holds the independent Godot copy, launcher, source, captures and test records. Review.html is the local side-by-side viewer. Sheets/ holds the original SVG storyboards, PNG versions, boards.py for the vector layouts and print.ps1 for offline rendering. No models, gameplay or skill resources were changed in the original projects.
