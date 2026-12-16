# Hakuyō · Combat moves 04

**Play the preview** by opening [run_game.bat](../../../../Hakuyo-preview/astra-04/run_game.bat) in `C:\AI PROJECTS 2027\Hakuyo-preview\astra-04`. The original launcher still opens the regular game. The preview is a separate, plain project copy for Godot 4.8 Compatibility. It has no Git metadata.

[Open the motion gallery](review.html) · [Still frames and looping GIFs](media/) · [Baker sections](moves_patch.cfg) · [Tested AnimationLibrary](moves.res)

## Revision 2 · Spin Sweep and Aegis

[Spin Sweep](media/spin-sweep.gif) · [Aegis](media/counter.gif) · [Point blank without special effects](media/close-counter.gif) · [Sword alone](media/solo-spin.gif) · [Q at arena zoom](media/arena-spin.gif) · [E at arena zoom](media/arena-counter.gif)

- **Q** follows the blade through a complete turn. The half-turn trail has a white-gold edge, an amber wake and two thinner wind lines. Light gathers on the blade, contact sparks appear on successful hits, and the trail fades before control returns. The dim floor line marks range. The effect works with either sword loadout.
- **E** lifts the buckler, swings the sword clear to the side, then plants the lower shield rim as the knees fold behind it. The contact flash sits under the shield. A double wave expands from the hero's actual landing position. In the baked mesh the lowest point is 0.48 mm above the floor on frame 31. The same clearance was measured in play at impact.
- **Travel** checks a 48 cm radius around the hero along the jump. An obstacle or a living enemy in the landing space can shorten the jump to zero. The missing distance is discarded. During the move the shield's collision hull also checks for overlap and adjusts the visible stance when crowded. The body collision stays active.
- **Cover** uses a ray from the hero to each eligible enemy's center at attack height, 51 cm for Q and 24 cm for E. Only solid scenery on layer 1 provides cover. The hit list updates after the check. An enemy emerging during the spin can still be hit once. E checks only on landing. Damage and hit feedback stop at cover. The visual boundary uses 128 directions sampled at release or landing.
- **Review files** include the [accepted plan](REVISION-PLAN.md), [revision alone](revision-only.diff) against the first preview, [full change set](preview-changes.diff) against the base, and the generated [effect script UID](special_arcs.gd.uid). Use one comparison for review. The full comparison includes the new script. The isolated build is ready to run without copying a patch. The gallery retains [original Q](media/first-spin.gif) and [original E](media/first-counter.gif).

## Try these in order

1. **Default sword and shield.** Press H for controls. Use T to spawn more enemies. With enemies near each other in front, tap left mouse once. The closest eligible enemy should take the hit. Chain three clicks, then click again during the quarter-second rest. The next chain should start after the pause. The first two chain points are unchanged.
2. **Q · Spin Sweep.** Cluster enemies on both sides. Tap Q with the sword equipped. The hero coils, pivots through a full turn and settles facing the original direction. The amber ribbon should stay attached to the blade. Each nearby enemy can be hit once, including enemies behind the hero. Space during preparation cancels for free. No projectile is launched.
3. **Right mouse · Block.** Face a normal incoming attack and hold right mouse. Look at the deeper knee bend, the head above the rim and the brief shield recoil.
4. **E · Aegis Reversal.** After a successful block, press E within 1.8 seconds. The hero springs toward the attacker, tucks behind the shield, drops shield-first and lands in a gold shockwave. The 5 s cooldown starts on activation. Airborne protection ends at landing. Try E too late and during cooldown. The block, shield-led arc and short forward travel distinguish this move from a future vertical Ground Slam.
5. **Sword alone.** In I, click the filled shield slot to remove the buckler. Leave the sword equipped. Watch the idle, move and attack. The left hand opens, the arm counterbalances each cut and Q uses the free-arm version. Re-equip the shield to check that the old grip returns. The walk can also be seen at partial analog movement or in the gallery.
6. **Fists.** In I, remove the sword. Try a right straight, left jab, then rising right. Keep tapping to feel the end pause. The third punch is a new clip. [The old punch3](media/legacy-punch3.gif) has a very broad measured sweep (170.6°) and a long recovery. Its configured segment would take 1.51 s at 0.95×. The new finisher takes 0.617 s and ends at the current fist guard.
7. **F3.** Scroll inside the hero column. Each change applies to the session. Reset Defaults restores the preview values. Use F2 to check the normal attack path. Move near the arena edge to see the effects stop at the boundary. The wall and pillar test fixtures appear only in the focused suite.

## Controls and starting values

| F3 controls | Preview defaults |
| --- | --- |
| Sword end pause / Fist end pause | 0.25 s each, after completing the finisher |
| Fist hits | 3, adjustable to 2 |
| Normal targets / Front cone | 1 per swing, 180° frontal eligibility, still limited by the measured animation and contact test |
| Q radius / cooldown / MP / damage | 1.55 m / 3 s / 9 MP / 2.2× hit one |
| E radius / cooldown / travel / damage | 1.85 m / 5 s / up to 0.68 m toward the attacker, limited by space / 2× hit one |
| E hit-stop / air immunity | 0.10 s once per successful slam / 1 on, 0 off |
| Counter window | 1.8 s from the block, independently adjustable |

The radius tests include an enemy whose body edge reaches the circle. A normal swing uses its own narrower measured attack arc and tests a real hand or blade sweep. The default limit is one for the entire swing. A miss still costs the skill's usual cooldown after commitment.

## Timing sheet

Frames are zero-based at 60 Hz, measured from the start of each clip. The game tests contacts at 120 Hz. Timing marks describe the animations. First contact can occur sooner depending on enemy placement. GIFs are sampled at 30 fps with a short review hold after most actions. The captures use the existing −30° pitch and 45° yaw, a tighter orthographic zoom and a central crop to show the hand and feet. The arena otherwise keeps the regular camera.

| Move and media | Mark | End or loop |
| --- | --- | --- |
| [Spin Sweep](media/spin-sweep.gif) · [coil](media/spin-coil.png) | Frame 11, 0.183 s, sweep begins. The sweep reaches full coverage at 0.536 s, by frame 33. Last active sample around frame 35. Each target takes one hit as the sweep reaches it. | Frame 47, 0.783 s |
| [Counter](media/counter.gif) · [apex](media/counter-apex.png) · [landing](media/counter-contact.png) | Frame 7 takeoff, apex near frame 20, frame 31 landing and damage at 0.517 s | Frame 53, 0.883 s |
| [Block](media/block.gif) · [recoil](media/block-recoil.png) | No outgoing hit. Hold at 0.120 s. On contact, play 0.260–0.420 s recoil | Held loop |
| [Idle](media/solo-idle.gif) · [walk](media/solo-walk.gif) · [run](media/solo-run.gif) | No damage. The sword-only combat stance loops over 1.8 s, with the free arm following the gait when moving. | Existing gait and phase timing |
| [Cut 1](media/solo-cut-1.gif) · [cut 2](media/solo-cut-2.gif) · [cut 3](media/solo-cut-3.gif) | Frames 13 / 13 / 17 at 0.217 / 0.217 / 0.283 s. Arcs remain 143.4° / 113.5° / 70.3°. | 0.495 / 0.495 / 0.660 s |
| [Straight](media/straight.gif) · [jab](media/jab.gif) · [uppercut](media/uppercut.gif) | Frames 15 / 8 / 14 at 0.250 / 0.133 / 0.233 s. Jab speed stays 0.95×, giving about 0.140 s to impact. Uppercut contact window 0.158–0.233 s, reach 0.41 m. | 0.640 / 0.440 / 0.617 clip seconds |

[Full sword sequence](media/sword-chain.gif) · [Full fist sequence](media/fist-chain.gif) · [Rising punch contact](media/uppercut-contact.png). Every GIF has a still PNG with the same stem. Individual cut and punch GIFs show excerpts from the connected sequence. The block and Counter clips use a scripted incoming hit through the real block handler. Revised Counter captures show an attacker with collision enabled. Its AI is paused to make spacing repeatable. The wide shots use normal zoom and a second enemy with a staged floor warning. The separate close shot disables the new effects and retains the target's own flash.

## Implementation and review

The baseline is [Mawayer/Hakuyo main e108a3a](https://github.com/Mawayer/Hakuyo/tree/e108a3a94502b29557192be10e099f72e4253b48). I compared the local gameplay sources involved with GitHub before editing the separate preview. The copy excludes Git metadata, import caches, output folders and other agents’ deliverables. I did not edit the original project outside this delivery. No Git commands, external uploads, paid asset generation or new models were used.

[Preview changes](preview-changes.diff) is a text comparison for the 15 source files below. It excludes binaries, generated sidecars, imports and film frames. The working code lives in the isolated preview. This delivery also contains the [source animation sections](moves_patch.cfg) and the [baked library](moves.res). The library contains both changed and retained clips.

| File in preview | Change |
| --- | --- |
| `config/hero_moves.cfg` | Replace shield_block and counter. Remove move_crescent. Add spin_sweep, uppercut, solo_combat_idle, solo_sword_cut1 through 3, solo_spin_sweep, solo_idle_calm, solo_walk and solo_run. |
| `config/assets.cfg` | Bind spin and counter, add punch_rise, set three unarmed entries, preserve gait phases for solo variants and update measured entries. |
| `tools/pose_baker.gd` | Solve body turn in unwrapped degrees and lift in metres after IK. Mix held left-arm rotations into the source gait using relax. With --verify, log the lowest actual buckler vertex and forward extent for every Counter frame. |
| `assets/characters/hero/moves.res` | Generated Godot AnimationLibrary, also supplied as moves.res. |
| `scripts/actors/character_visual.gd` | Provide relaxed, stowed and gripping hand mesh choices. Change the left arm's animation filter with equipment. Isolate the per-actor clip map. |
| `scripts/actors/hero.gd` | Gear-aware selection, chain and end pause, closest frontal target limit, fresh enemy group after T spawns, spin sweep, block-source tracking, bounded jump, air protection, landing damage, tunable values, feedback and cooldowns. Remove arena projectile spawning. Test cover before recording hits and sweep the landing volume. Account for the initial animation seek tick so damage and mesh contact coincide. |
| `scripts/actors/monster.gd` | Recognize spin damage for stagger. |
| `scripts/actors/special_arcs.gd` | Draw the two effects and contact sparks, clip against solid scenery and fit the buckler hull to available space. The old edits to `scripts/core/fx.gd` and `shaders/ring.gdshader` have been restored to baseline in this revision. |
| `scripts/ui/arena_stats_panel.gd` | Add 15 live settings, keep the Counter window setting and show current skill damage and cooldowns. |
| `scripts/ui/controls_panel.gd` | Update H for Spin Sweep, Jump Counter and the three-hit combos. |
| `scripts/ui/hud.gd`, `scenes/main.tscn` | Replace the lower hint and match its gear-dependent hiding rule. |
| `scripts/core/game.gd` | Add two opt-in test switches. Neither runs on ordinary startup. |
| `tools/astra_film.gd` | Script the arena inputs and close camera captures. Add --revision for six revised clips, including normal zoom and point blank. `build/astra04/.gdignore` keeps generated film frames out of future imports. |
| `tools/astra_check.gd` | Run 89 checks covering five-enemy placement, contact, gear changes, F3, rest, cancellation, immunity, thin solids, a corner, a moving target, live collision shapes, shield clearance and timing. Godot generated a .gd.uid alongside each new script. |
| `scripts/core/autotest.gd` | Update expectations tied to the old two-punch combo, projectile and timing. Test Q against an enemy behind the hero. Check the third punch and its end pause. |

**For Claude.** Review the changes on the matching rig. If taking the source animation sections, replace the two existing sections by name, remove the old Crescent section and append the new sections once. Keep all other sections, including settings. The modified baker and clip bindings are required. The generated library is already installed in the preview. Rebuild it after any source changes. No need to install the gallery, film frames, logs or checks in the shipping game.

## Verification and reproduction

Run from the preview folder in PowerShell. The first command rebuilds the import cache. The next two write the baked library and measured entries. The windowed test uses the real mouse. Leave the arena in front during that run.

```powershell
Set-Location -LiteralPath 'C:\AI PROJECTS 2027\Hakuyo-preview\astra-04'
& 'C:\Users\lioro\OneDrive\Desktop\Godot_v4.8-stable\Godot_v4.8-stable_win64_console.exe' --path . --headless --import
.\run_game.bat --headless --fixed-fps 60 -- --bake-moves --verify
.\run_game.bat --headless --fixed-fps 60 -- --measure-hits
.\run_game.bat --headless --fixed-fps 60 -- --classic --astra-check
.\run_game.bat --windowed --audio-driver Dummy -- --autotest
.\run_game.bat
```

Optional capture replay with `run_game.bat --windowed --fixed-fps 60 --disable-vsync --audio-driver Dummy -- --classic --astra-film --revision` writes PNG frames under the preview's `build/astra04`. The original game launcher is unchanged and already passes the project path.

- The actual preview launcher opened the arena. [Normal zoom screenshot](arena.png) and [launcher output](evidence/rev-launch-console.log).
- Godot 4.8 completed [headless import](evidence/rev-import-console.log), [bake and verification](evidence/rim-console.log) and [measurement](evidence/rev-measure-console.log). The held guard is 3.4 cm lower. The shield-disc to head proxy minimum was +5.5 cm for block, +4.6 cm for Counter and +7.3 cm for Spin Sweep. The baker probes a sword even on unarmed moves. Negative blade numbers on fist clips refer to a hidden prop. No sword or shield is drawn during punches.
- [Windowed preview suite](evidence/rev-window-console.log) passed 337 checks with zero failures. This is the updated preview suite. The earlier headless run produced 23 failures, including cursor and real-time camera checks. The final run used a real window. [Focused suite](evidence/rev-check-console.log) passed 89 checks with zero failures. Both sword and fists selected the nearer enemy on all three hits. Q with and without shield and E each struck four surrounding targets exactly once and left the farther fifth untouched.
- The revised run uses `rev-*` logs plus `rim*`. The first-pass evidence folder also contains the engine and console log pairs for import, bake, measure, smoke, capture, skills, regression, checks-audit, final-import, final-bake, final-measure, checks, window-test and launch. The earlier checks-audit identified sound playback still active on accelerated exit. The final harness waits for playback to finish. See [file inventory](inventory.txt) for the full list.

## Limits and review questions

- This is an arena preview. No review, publication or merge took place. The optional Crossing trial and its old projectile-specific UI and tests were outside this pass. The Q input, enum and cooldown keep legacy identifiers for compatibility. The arena launches no Crescent projectile.
- The existing rig has no separate animated scarf track in this pass. The scarf follows the body. The original mesh and props stay intact. This build uses original choreography, with the TERA Lancer references informing the timing and weight. No TERA assets were used.
- The videos show scripted in-engine actions. The new gallery is a local index. I checked the original Godot screenshots and decoded the GIFs, and did not run a subjective multiplayer or endurance playtest.
- **Further review.** At point blank, the chibi heads can overlap in the camera view when an enemy stands directly between the camera and the hero. The shield hull cleared the tested colliders. A future camera pass could fade foreground enemies during impact if this bothers players. The 48 cm travel envelope is conservative in crowds. Check the feel of a short jump before reducing this margin.
- The cover test checks the enemy center. Very narrow gaps at an obstacle edge can differ slightly from the sampled visual boundary. Effects use the scenery at cast time while damage uses current positions. Revisit the visual sampling if moving walls are introduced. Arbitrary imported meshes, multiplayer and prolonged frame pacing were outside the test.
