# 35 · Duelist and Guardian, built from real motion

A standalone proposal. Nothing outside this folder was changed. Revised 2026-12-22 after a second review; see [What the review changed](#what-the-review-changed).

- **Look:** open [gallery.html](gallery.html), or run [stage/Play.bat](stage/Play.bat) for the live stage.
- **Apply:** [moves_patch.cfg](moves_patch.cfg), split by class in [clips/](clips/).
- **Hit-stop:** [HITSTOP.md](HITSTOP.md), separate from the clips.

Stage keys: **1** Dash, **6** Combo, **7** Flurry, **8** Passing Cut, **9** Spiral, **4** Roar. **Q/W/X** crowd with Roar, Spiral, Flurry. **I** hit-stop, **S** slow, **F** effects, **Space** pause, arrows step, **Z** zoom, **Esc** quit.

## Contact frames (60 Hz, from the start of each clip)

| Section | End | Contact | Smear | Reads as |
|---|---:|---|---|---|
| `twin_cut1` | 19.2 | right F9 | F8 | Right shoulder loads high, diagonal drop with a forward step |
| `twin_cut2` | 18 | left F8 | F7 | Left blade whips down through the returning torso |
| `twin_cut3` | 20.4 | right F10 | F9 | Knees compress at F2.6, steep overhead chop |
| `twin_cut4` | 27.6 | both F13 | F12 | Both rise, hang F7–9.6, drop together, low hold to F20 |
| `twin_cross` | 66 | F7, 12, 17, 22, 27, 32, 37, 42, 47, 51, fan F56 | one before each | **11 hits**, as `FLURRY_FRAMES` in hero.gd. Other fist pulls back during each cut |
| `twin_rush` | 23 | none | none | Low blades, clean stride |
| `twin_impact` | 21 | left F5, right F13 | F4, F12 | Rising catch, crushing drop, brake F14–21 |
| `twin_spin` | 68 | turns F11–32.16 and F32.16–53.16 | F12, F33 | Low and compact, foot exchange about F31–37, open second turn, deep brake F56–60 |
| `twin_roll` (new) | 24 | none | none | Dive, over the shoulder, low exit at F19–20, ready |
| `knight_roar` | 60 | plant F17, **shout F30** | F16, F29 | Tall at F11, compress, inhale, release, hold to F39, recover |

Every contact frame matches the current game. The stage's uninterrupted combo contacts are F9, 24, 41 and 61. Passing Cut contacts appear at F28 and F36 there, because a full 23-frame rush comes first. Smears are preview geometry, not baked into the clips.

## Source clips

Only the torso, hip and weight timing was read from the Meshy clips. It was scaled to chibi proportions and retimed to our contacts. Arms and blades are ours, with pack 34's Frostleaf grip unchanged.

| Move | Built on (60 Hz source frames) | Why |
|---|---|---|
| Cut 1 | `sw_combo2` F32–78 | Largest shoulder load and body turn into a diagonal |
| Cut 2 | `sw_triple` F83–103, mirrored | Hips drive a fast returning cut |
| Cut 3 | `cut_overhead` F48–80 | Straight overhead drop with a low finish |
| Cut 4 | `sw_attack` F22–65 | Both hands rise, float, then the hips fall |
| Passing Cut | `sw_upward` F48 and F61, then `sw_double` F35–46 | Rising catch, then a sharp strike and brake |
| Dash | `roll` F0–104, retimed directly | The only real shoulder roll on the rig |

Used as reference only, with hand-made keys:

- **Spiral:** `sw_combo1` for the foot exchange, `sw_judgment` for the turn.
- **Flurry fan:** `sw_thrust` for the open arms.
- **Roar:** no source clip. It extends pack 34.

`twin_rush` keeps pack 34's arms with a new stride. Not used: `sw_combo`, `cut_across`, `cut_back`, `dash_a`, `dash_b`.

## Crowded fight cost

Budget: 150 draws, 120,000 primitives. Setup: Nave, Warden using Echoing Toll, seven enemies, Shiori, HUD and damage numbers. Intel UHD Graphics, GL Compatibility, 187 frames per run.

| Scene | Camera size | Peak draws | Peak primitives |
|---|---:|---:|---:|
| Roar | 9.4 | 49 | **103,196** |
| Roar | 8.272 | 46 | 97,882 |
| Spiral | 9.4 | 48 | 99,875 |
| Spiral | 8.272 | 45 | 94,555 |
| Flurry | 9.4 | 48 | 99,513 |
| Flurry | 8.272 | 45 | 94,199 |

All pass. The tightest leaves 16,804 primitives. Data: [stage/fight.csv](stage/fight.csv). This measures rendering in the rehearsal, not frame time or a live fight.

## Checks

- **In the real game:** a throwaway copy of the project at `6767b2d`, with this pack applied by [integration/apply_to_copy.py](integration/apply_to_copy.py). The game's own baker baked it, and the full autotest passed: class 319, core 249, boss 79, Shiori 84, view 27, none failed. The baked clips match `clips/` within 0.5°, measured on the first version of this pack. [autotest](proof/game-pack35.txt), [bake](proof/game-bake.txt), [frames](media/in-game.jpg)
- **`--measure-hits`:** one line of `assets.cfg` changed, a monster swipe this pack doesn't touch. [diff](proof/measure-diff.txt)
- **Blades against the body:** no crossings in 585 sampled Duelist poses or 13 blends. Blade to body stays at 6 mm or more, the limit of the test. The guard comes within 2.96 mm of the wrist in Spiral and 4.78 mm in Passing Cut. [clearance](proof/clearance.txt), [blends](proof/blends.txt)
- **Reach:** combo and Passing Cut contacts reach further forward than pack 34, and the ten rapid Flurry hits match or beat it. The fan points 7 cm less far forward because the arms open wider. The game damages the fan by a 1.85 m, 120° rule, so that is visual only. [reach](proof/reach.txt)
- **Back foot during the lunge:** slides 6–9 cm in cuts 1–3 (pack 34: 13–14) and 21 cm in cut 4 (pack 34: 32). [skate](proof/skate.txt)
- **Spiral:** 720° net, never airborne. Points up to 1.86 m are swept twice and 1.861 m is not. This tests the angular rule only. [metrics](proof/metrics.txt)
- **Roar:** the pike butt stays 0.5–1.6 mm above the floor from F17 to F51. The pike clears the right cuff by 2.8 mm at its closest (pack 34: 3 mm). [kite](proof/kite.txt)
- **Dash:** the body stays within 12 mm of the floor through the roll, except for one frame: at F12 it floats 44 mm, with the right blade's tip under it at 35 mm.
- **Fast joints:** the game's baker prints its 30° per frame warning for cut 4 and Passing Cut. The fastest joints are 45° (cut 4 leg), 44° (Passing Cut forearm) and 43° (roll leg). No blade exceeds its 70° limit. [verify](proof/verify.txt)

**Not tested:** a person playing it, and the hit-stop values in the game.

## Applying it

1. Replace the eight Duelist sections and `[move_knight_roar]` with the same-name sections, and add `[clip_twin_roll]`. Then re-bake the full library. Don't replace the game's `moves.res` with the subsets in `clips/`.
2. **The roll needs a small baker addition:** [integration/pose_baker_roll.patch](integration/pose_baker_roll.patch). It adds `warp`, `lift`, `arm_keys` and `over` to `[clip_*]` sections. Other sections take the old path.
3. **Dash, Duelist only:** [integration/hero_dash.patch](integration/hero_dash.patch) plays `twin_roll` and keeps the swords in hand. Distance, duration and charges don't change, and the other classes keep `roll`. One class check expects the swords to be stowed during the roll, so [integration/class_check_dash.patch](integration/class_check_dash.patch) updates it. **That is a behaviour change to approve.**
4. **Effects** are in `stage/Stage.gd` (`draw_skill`, `smear`) and `stage/Echo.gd`:
   - Second Spiral ribbon is 0.215 m wide, up from 0.143.
   - Fallen Knight scale is 1.42 to 1.68, up from 1.24.
   - The fan has 13 crystals over 120°, reaching about 1.8 m.
   - The Roar ring reads its radius from `stage/range.json` (6 m, the current `flow.roar_radius`). Bind it to the runtime value.
5. Check the dash from a wide pose. Blending from cut 2 into the roll turns one joint up to 47° per 120 Hz step. It doesn't clip, but look at it at game speed.

`source/` holds the authoring scripts; `D/` and `G/` are the bake fixtures. To rebuild, run `Run.ps1 --headless --import` once in `D/` and `G/`, then `source/iter.sh`, `source/roar.sh` and `python source/package.py`. This was run from a clean folder and gave identical clips. Generated caches were removed.

## What the review changed

| Found | Now |
|---|---|
| Rebuilding the Duelist failed after cleanup | `iter.sh` makes the missing files itself, and `package.py` writes the patches |
| The back foot skated while the hero lunged | It gives way less, then steps up. Cuts are deeper lunges |
| Flurry blades moved steadily between hits | Each blade holds its chamber, then strikes in the last frames |
| The Flurry fan slowed down at its contact | The arms are already flying open at F56 |
| Passing Cut's wrist snapped 52° in one frame | 44° is now its fastest joint, and the crush starts earlier |
| The dash roll floated 89 mm at F12 | 44 mm for that frame |
| The Roar pike came within 0.9 mm of the cuff | 2.8 mm |
| Passing Cut's rising smear was edge-on to the camera | The preview faces the other diagonal. In the game it still depends on where the player aims |
