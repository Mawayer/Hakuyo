# Brief 06 · Roll and guard integration for Claude

Lior retired Warrior (Swordsman) cross block. Space roll is the only defensive action. No guard gauge, block, parry, riposte or RMB evade. E Rush is an attack. Spin Sweep moves to Swordsman R. Lancer keeps the shield, Aegis and backward step. Leave Lancer R empty. The root gallery and source archive describe the earlier build.

## Apply the motion data

1. Start from the working Brief 06 class preview. Compare with the 14 files in ../preview-source.zip if local changes have landed. Preserve unrelated edits. Keep the existing class pose baker and weapon attachments.
2. In config/hero_moves.cfg replace move_shield_block, move_counter and clip_twin_run. Add move_twin_spin once. Exclude move_twin_block, move_twin_riposte, move_twin_dodge and move_knight_spin from the class loadout and remove their forced loads. Keep the legacy spin_sweep for the isolated legacy mode. Use the class twin baker and both 80% swords.
3. Keep Lancer shield hold at 0.12 s, sway through 0.26 s and recoil from 0.26 to 0.42 s.
4. In the integration copy, import with Godot 4.8, run the existing bake and measurement passes, then refresh the preview evidence. The following commands are for Claude inside that copy.

```bat
run_game.bat --headless --import
run_game.bat --headless -- --classic --bake-moves --verify
run_game.bat --headless -- --classic --measure-hits
run_game.bat --headless --fixed-fps 60 -- --classic --class-check
run_game.bat -- --classic
```

| Section | What to inspect at 60 Hz |
| --- | --- |
| move_shield_block | At 120 ms the hips drop 105 mm, versus 76 mm before. Shield target moves 13 mm forward and 19 mm down. Feet stay planted. Check knees, shoulder reach, head clearance and forearm twist through recoil. |
| move_counter | Match the held block at entry. Blend into compression at 65 ms. Keep the existing apex. Use the revised descent after frame 20.5. The rim hits at frame 31, 516.7 ms after Q. Keep the shield planted through frame 37 as the body settles. Check actual lowest mesh vertex against the floor for all seven samples, including foot contact at 33. Aim for 0 to 3 mm clearance. Correct for IK if needed. Trigger one gold pulse at the rim on frame 31. Keep damage centred on landing and stop at obstacles. End at frame 53. No extra damage on takeoff. |
| move_twin_spin | R winds up for 11 frames. Release at frame 11, complete radial coverage by frame 32 and finish at frame 47. Keep continuous yaw, two blade trails and one damage event per enemy. |
| clip_twin_run | Keep the run gait. Both blade targets have positive forward component 0.964. The higher left wrist leads. Inspect front, profile and rear with 80% blades. Keep both sheathed for travel. |
| clip_roll, reused | No hit. Original 0.25–1.60 source slice, 320 ms travel and 80 ms recovery. Protect for the original 400 ms. Preserve the original easing and recovery drift. |

## Gameplay and presentation by file

- **scripts/actors/hero.gd** — Route Space by class. Fists get one 4.50 s charge. Swordsman gets two, restoring one every 2.25 s. Lancer retains a 1.50 s backward step. Spend on successful start only. Start recharge on the first spend, preserve elapsed time on the next, carry excess tick time into a pending refill and stop at full. Use a fresh press per roll, never auto-repeat. Keep one buffered action through the uninterruptible roll. Bypass enemy stopping only during the two roll types. Preserve terrain collision. Check that the hero exits cleanly when the endpoint overlaps an enemy.
- **scripts/actors/hero.gd** — Remove the cross block state, timer, buffer, animation triggers, cooldown, prompts and damage interception. Remove Flash, precision bonuses and enhanced riposte. Only Lancer can enter guard, receive guard damage or open Aegis. On class switch clear held state, guard window, temporary defence, queued actions and clip overrides. Test RMB held through a switch.
- **scripts/actors/hero.gd** — Allow Lancer Q from held guard or movement within 1.8 s after a successful ordinary block. No trigger on guard break. Spend the window only on successful Q and enforce its own 5 s cooldown. Re-enable the existing Counter state, landing event and golden impact. Remove both the gate and window consumption from E. Rush is a forward attack with an impact stop, 5 s for Lancer and 3 s for Swordsman. Route R exclusively to Swordsman spin with its existing MP cost, radius and cooldown. Separate Q Crosscut and R inputs and timers. Apply one shared enemy hit list to both blades. Retain Q Crosscut for Swordsman. Keep basic attacks single target and the old combos intact.
- **controls.gd and arena input routing** — Bind R only for arena Swordsman. Preserve Crossing restart and the legacy controls. Keep test switches 1, 2 and 3. Avoid duplicate Q/E actions from old aliases. Respect UI focus and buffered inputs.
- **scripts/actors/character_visual.gd and config/assets.cfg** — Keep the existing roll clip. Stow both swords during the tuck. Restore the previous drawn state on exit, including an immediate buffered attack or block. Check for a one-frame draw delay. Use the existing twin pose convention where face and shield_across drive the second blade. Override spin with twin_spin only on Swordsman. Preserve the existing spin impact and end metadata.
- **scripts/core/fx.gd and scripts/actors/special_arcs.gd** — Inspect shield contact in isolation before making any shared change. The existing spark is a 9 cm additive billboard with depth tests disabled. Compare the same blocked strike with contact sparks off, then with [guard-spark.svg](guard-spark.svg) as a separate texture, tinted pale gold at reduced intensity. Enable depth testing on the isolated variant. Preserve other impacts. If the square persists, inspect the shield mesh, popup and GIF palette against the raw frame. Keep gold on Aegis, silver-cyan on both R trails and other twin effects, physical contact only for Fists.
- **scripts/ui/hud.gd** — Show guard only for Lancer. Show R only for Swordsman. Show two separate charge pips for Swordsman with progress to the next charge. Put the available counter prompt on Q. Keep Rush and Spin cooldowns independent. Remove Flash and special timing labels.
- **scripts/ui/arena_stats_panel.gd** — Expose Fists recharge 4.50 s, Swordsman recharge 2.25 s and maximum charges 2, Swordsman Spin Sweep settings and backstep 1.50 s. Retain the 1.80 s Q window, independent skill cooldowns and travel settings. Clamp live values and reset to defaults. Remove Swordsman block and parry settings.
- **scripts/ui/controls_panel.gd** — Use the copy below. **tools/class_check.gd and tools/class_film.gd** — Replace obsolete expectations and captures. Keep the previous legacy regression suite separate.

| Class | Space | RMB | Q | E | R |
| --- | --- | --- | --- | --- | --- |
| Fists | Roll | — | — | — | — |
| Lancer | Backstep | Hold shield | Aegis Reversal after a block | Rush | — |
| Swordsman | Roll ×2 | — | Crosscut | Rush | Spin Sweep |

## Acceptance runs still required

- Roll at 0 and 0.40 s. Reject an immediate third roll. With no further input, expect 1 charge at 2.25 s and 2 at 4.50 s. Also spend the second at 2.20 s and verify the first returns 50 ms later. Test a held key, collision against a wall, an enemy between hero and open ground, recovery into each combat action and class switching mid-refill.
- Hold RMB as Swordsman through a normal incoming hit. Verify ordinary damage, no guard UI and no block or parry. Check roll immunity and both refills. Switch to Lancer, absorb 20, 20, 10 guard damage and expect 50 left at defaults. Verify guard break and recovery.
- Lancer Q requires a nonbreaking block in the previous 1.8 s. Check during held guard and on cooldown. E works independently for both classes. Lancer R does nothing. Swordsman R must hit eligible targets all around once, respect walls, and return to twin_ready. Verify Q and R can be used independently. Keep Crossing restart intact.
- Record original and revised shield contact with identical camera and timing. Inspect raw frames and encoded playback. In the old 624 × 480 media/guard.gif, zero-based frames 15–20 and 25 have pixels with every channel above 240. Frame 25 has 389 such pixels within x 229–281 and y 243–295. These counts identify review frames only.
- Recheck the 1.5 m roll, guard clearance and forward blade orientation in the baked rig. Run the full project autotests and record fresh results before integration. No previous pass count covers these edits.
