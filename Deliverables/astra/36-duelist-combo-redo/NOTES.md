# Hakuyō • Duelist 36 • Twin Blades

Local animation proposal for the pack35-integration snapshot. The four basic cuts are the entire integration change. The stage and gallery are review tools. All project art, sounds and code remain subject to their existing project rights.

## Revision 36.2 · Descending right-hand cuts

**compare.html** shows 36.1 on the left and 36.2 on the right, alternating solo cuts 1 and 3. Choose the shoulder view for the clearest sense of height and the isometric view to judge the cross-body motion. The contact cards stop both versions at the same source frame. The archived comparison in review/v361/compare.html shows the previous revision.

- The right hand now cuts down from the hero's right toward his left in both 1 and 3. The opener has a broader diagonal. The third cut draws the sword higher beside the head for a steeper drop. Only these two upper-body and weight-transfer tracks changed. The complete sections for 2 and 4, all feet, gate poses, durations and contact markers are preserved from 36.1.
- The left-handed return on 2 travels from the hero's left to his right. The paired blades close inward on 4. Direction is relative to the hero, so the apparent screen direction changes with camera bearing.
- Baked dimensions in review/direction.txt use the actor's right as positive X. The first tip traveled from (+61, 104) cm in X and height at F6 to (−39, 21) cm at F12. The third traveled from (+48, 115) cm at F7 to (−25, 8) cm at F13. Both the wrist and the tip moved left and down on each half-frame from 1.5 frames before contact to 1.5 frames after. The blade edge axis and tip travel have positive dot products of 0.91 and 0.93 at the contacts.
- The current moves_patch.cfg includes all four sections. For a worktree already using 36.1, replace only [move_twin_cut1] and [move_twin_cut3] and rebake. The data in review/before and review/v361 is for visual comparisons only.

## View

Open **gallery.html** beside **frames/**. It works offline. The two shots share one playhead. Choose Full chain, Chain + Q, or a single cut with its complete recovery. Click a card to freeze that contact. Space toggles playback and the arrow keys step. Initial playback is half speed. Switch to 1× for game tempo.

Run **stage/Play.bat** on Lior's Windows machine. The launcher uses the installed Godot 4.8 console build through the stage copy of tools/godot.ps1. Keep the included .godot import cache. It waits for the shared Hakuyo-wt lock, opening the existing lock file exclusively for reading. It never invokes Git. The stage redirects Godot data and logs into its own folder.

- Left click four times. Queue each next click during the current cut, or wait up to the existing 0.8 s resume window after recovery.
- Press Q during the last recovery for fast Crystal Flurry. The buffered skill can start at the F24 gate. Its first pose is F5 of twin_cross with a 25 ms blend and its first strike is F7.
- C cycles enlarged game projection, shoulder, and the game start zoom. T toggles quarter speed. F resets and performs the chain with Q using simulated input. Backspace resets. Close the window to exit.
- The stage uses the game's Hero, CharacterVisual, Sfx, special arcs and trails. It starts with both blades drawn. Facing stays fixed for comparison. Normal playback has no opponent. The automated target test adds a hidden stationary receiver at 0.90 m, with critical hits disabled, so effects and hit-stop can be measured independently of enemy rendering.

## The score

Frame numbers are zero based, at 60 Hz and 1×. Each contact is the single intended silhouette at the game's existing impact marker. The two blades in the fourth cut share one beat.

| Cut | Contact | Clip duration | Next input gate | Movement cancel | First registered hit in the stationary test |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 · High slash | F9 / 150 ms | 19.2 F / 320 ms | F16 | F18 | F7.5 |
| 2 · Silk sweep | F8 / 133.3 ms | 18 F / 300 ms | F15 | F17 | F6.5 |
| 3 · Overhead cut | F10 / 166.7 ms | 20.4 F / 340 ms | F17 | F19 | F8 |
| 4 · Twin shear | F13 / 216.7 ms | 27.6 F / 460 ms | F24 → Q | F26 | F11 |

With immediate chaining the nominal sequence contacts are F9, F24, F41 and F61. Fast Q starts at sequence F72. Physics tick rounding, speed modifiers and hit-stop affect elapsed time in play.

**Damage timing caveat.** The stock Hero opens its area sweep two frames before impact and closes it three frames after. It filters each enemy through the swing's hit set. An opponent already in range can receive damage and hit-stop before the artistic contact. Both graphical tests recorded exactly one basic hit per cut, then eleven skill hits. No timing, damage or targeting rules were changed. If exact frame-locked damage is wanted, a separate mechanics decision is needed. The integrator could gate the Duelist's damage sweep at the impact marker while keeping the existing ribbon window. That would alter gameplay.

## What changed

1. The right sword loads above the shoulder, then sweeps down and left across the target. The left blade opens into a low guard.
2. The left foot takes the lead. The left blade rises across the chest while the right side counterbalances the turn.
3. The blade rises almost vertically beside the head, then cuts down and inward. The front knee absorbs the follow-through as the tip passes the left side.
4. A longer crouch draws the blades apart. The right blade closes low and the left closes high, with vertically separated follow-through paths. The feet settle to the fast Q lead before the optional idle recovery.

All four sections have newly authored hands, sword directions, edge roll, upper body twist, lean, drop, forward weight shift, head counter-turn and foot tracks. The shared interface poses are the existing ready stance and Crystal Flurry entry. Grip sign stays fixed. The model, 24-bone rig, hand curl, sockets, Frostleaf blade meshes, VFX, idle, Q and class constants are unchanged. No new asset purchases or model imports were required.

## Integrate on a Claude worktree

Source snapshot was C:\AI PROJECTS 2027\Hakuyo-wt\pack35-integration. The source duelist.cfg SHA-256 was 20EDF725BE6C97F8F3A43256842C9594B180F8EC7924522B591066072829CD4C.

1. Compare the target config/hero_moves/duelist.cfg and scripts/actors/hero.gd CLASS_CLIPS with the snapshot. Resolve any later timing or rig changes before integrating.
2. In config/hero_moves/duelist.cfg replace the four complete [move_twin_cut1] through [move_twin_cut4] sections with **moves_patch.cfg**. Preserve [move_twin_ready], [move_twin_cross] and everything else. Do not append duplicate sections. The staged config is a complete reference copy. The only changed block starts at cut1 and stops immediately before cross.
3. Run the locked baker from that worktree with `./tools/godot.ps1 --headless '--' --bake-moves`. Rebuild assets/characters/hero/moves.res from that worktree's full config set. The copy in stage is for playback only.
4. Run `./tools/godot.ps1 --headless '--' --bake-moves --check-only`, then `./tools/quick_check.ps1` and `./tools/run_autotest.ps1` in sequence. Check live enemies, different bearings, interrupted chains, delayed clicks and buffered Q at the intended zoom. Follow the project review and merge process.
5. Only the four sections and the regenerated animation library belong in the runtime change. Keep review material separate from the game. The stage has a custom launcher, main scene, camera, shader, stage-only light direction, marker floor, controls and diagnostic scripts. Do not substitute its project settings, caches, wrapper or scripts into the game.

## Evidence and limits

- The copied pose baker reported a matching moves.res on a fresh check. No arm exceeded its 30° per-frame warning threshold in these four moves. The largest measured adjacent 60 Hz joint changes by cut were 25.37°, 28.57°, 24.17° and 29.18°. The four modeled blends stayed at or below 14.26° per 120 Hz sample across the tracked joints. Each solo clip returns to the combat ready pose.
- Fresh visual pass on each cut at preparation, contact and follow-through from both cameras. Reworked the left shoulder path on cut 4 after a 35° jump, lowered its upper blade, moved the offhand out on cut 1, raised the start of both right-hand strikes and turned their edges into the descending cut, separated the boot recoveries and adjusted the shoulder camera for the attack silhouettes. The chibi head can still occlude a far hand in projection during windup or recovery. The existing depth-independent trail can draw over the character.
- review/volume.txt covers 176 poses across the four cuts including fractional endpoints, 20 modeled join samples and 21 samples through Q F10. The test reconstructs the drawn sword frames from the two stock hand offsets, checks the socket distances and compares each blade's full-width bounding box from blade_from to tip with the posed mesh triangle bounds. Zero candidate overlaps, including the holding hands. The check excludes the intentional handle grip. These samples cover 120 Hz playback. Arbitrary interruption blends remain untested. Lowest sole height stayed at or just under the floor as in the base model. Minimum sampled tip height was 0.080 m. Minimum blade-axis distance to head vertices was about 0.066 m, and to torso or leg vertices about 0.082 m.
- review/test-real.txt and review/late-real.txt cover immediate input and a 0.75 s wait after recovery at each link, including Q. Both produced 1 → 2 → 3 → 4 → Q F5. Accelerated headless runs also completed the sequence but reported resources in use at shutdown. Normal-clock headless reruns finished cleanly.
- **Measured whole stage** on Intel UHD Graphics, Godot 4.8 GL Compatibility, 1280 × 720 window, 60 fixed simulation frames per second, 120 Hz physics. Values are independent peak counters during each action, including the floor, labels, shadows and effects. No frame-rate or crowded-scene claim. The project's full integration autotests and crowd benchmark remain with the integrating worktree.

| Quality | Four cuts, draws | Four cuts, primitives | Fast Q, draws | Fast Q, primitives |
| --- | ---: | ---: | ---: | ---: |
| Low | 15 | 16,454 | 23 | 16,590 |
| Medium | 18 | 32,424 | 26 | 32,573 |

- Gallery playback uses 450 Godot-rendered WebP frames at 800 × 450. It samples the baked poses, nominal lunge travel, game trails and the existing Q effect without hit-stop. The enlarged orthographic view uses the configured −30° pitch and 45° yaw. The shoulder view uses a 35° perspective field of view. For game zoom of 8.272 m use C twice in the live stage. Browser QA in Chrome decoded both views of all six modes and checked the contact buttons, frame stepping and phone width.
- review/score.py is the authoring source. It writes only the local patch and stage config. stage/check.gd exports the pose and skin data for review/audit.py and review/volume.py. review/capture.ps1 regenerates the gallery and runs the graphical target checks through Play.bat. The review scripts are optional and are not needed for viewing.
