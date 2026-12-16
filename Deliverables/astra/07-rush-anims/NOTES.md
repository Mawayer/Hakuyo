# Hakuyō · Brief 07 · Rush and Aegis Impact

Open [the motion review](review.html). All six GIFs use original illustrated figures driven by the pose targets at half speed. The dots mark attack events. In the Lancer E contact studies, the white line marks the stop. Foot placement, contact sparks, perspective and movement on screen are illustrative. Godot rig validation is pending.

## Timing for Claude

Frames start at zero and use 60 Hz. Seconds below are game time at the specified rate, excluding hit-stop. Travel is maximum horizontal movement before collision. Coordinates in the patch are local metres. The controller supplies horizontal motion.

| Skill and condition | Clip length | Hit frames and seconds | Travel | Cooldown |
| --- | --- | --- | --- | --- |
| Lancer E · travel or miss | F0–30 travel phase plus F30–40 brake on miss / 0.6667 s total on miss | None | Up to 3.60 m | 5 s |
| Lancer E · enemy contact | 32 frames / 0.5333 s after contact | +6 / 0.1000, +14 / 0.2333, +22 / 0.3667 after contact | 0 m after stopping | Same cast |
| Swordsman E · free path | 23 + 21 frames / 0.7333 s | 31 / 0.5167, once per enemy | 3.60 m | 3 s |
| Lancer Q · Aegis Impact, combo | 53 frames / 0.8833 s | 31 / 0.5167 | 0.68 m | 5 s |
| Lancer Q · standard | 53 source frames / 1.2619 s | 31 / 0.7381 | 0.68 m | 5 s |
| Swordsman Q · Crosscut, combo | 36 frames / 0.6000 s | 12 / 0.2000, 18 / 0.3000 | 0.24 m | 4 s |
| Swordsman Q · standard | 36 source frames / 0.8571 s | 12 / 0.2857, 18 / 0.4286 | 0.24 m | 4 s |

**Input and defence.** For both E skills and Aegis, capture the hero's WASD facing at cast start. With no movement input use the last valid facing. Ignore cursor, target assistance, block source and new steering during the move. These three skills resist stagger and forced displacement while active. Apply incoming damage and lethal outcomes normally. No invulnerability, auto-block, roll cost or automatic counter. Leave Crosscut's existing defensive rules alone.

**Two Q rates.** Claude owns playback. Use 1.00 after the third successful basic strike of a single chain and 0.70 otherwise. I interpret three hits as the qualifying event even on Swordsman, whose fourth cut remains available. Count landed basic stages once each, excluding Rush ticks, area targets and misses. Use the existing combo grace period as the proposed eligibility lifetime. Retain eligibility through cut four, consume on Q start and clear on timeout or class switch. Latch speed at cast. A 0.70 rate increases duration by 42.86%.

Use a single source-frame clock for pose, motion, trails, hits, air, recovery and exit. For a constant rate, source frame = elapsed active seconds × 60 × rate. Dispatch each event once when crossed. Freeze both clocks together during hit-stop. Keep cooldowns in real gameplay seconds. Preserve the existing initial seek compensation in source time. Do not multiply the movement distance by the rate or snap the slower Q to integer frames.

## Applying moves_patch.cfg

Read [PR 40](https://github.com/Mawayer/Hakuyo/pull/40) for the class mechanics and [PR 39 at 8272269](https://github.com/Mawayer/Hakuyo/tree/8272269eecc801d945078d3e3e6160a2839bcfc9) for the actual pike, attachment, class switch, config/assets.cfg and tools/pose_baker.gd. PR 39 merged during this brief as 0409fef. I compared the two configuration files, hero.gd, pose_baker.gd and class_check.gd on GitHub main with the reviewed branch head. All five matched. Integrate on the merged pike base. Do not fall back to the sword.

Merge [moves_patch.cfg](moves_patch.cfg) by section into config/hero_moves.cfg. Replace move_knight_rush, move_knight_impact, move_twin_rush, move_twin_impact and move_twin_cross. Add move_knight_aegis once. Preserve move_counter for legacy and Crossing. All three knight sections explicitly request prop_pike. Twin sections use the class baker convention where face drives the second sword and shield_across drives its edge.

- **scripts/actors/character_visual.gd, config/assets.cfg and the class setup in scripts/actors/hero.gd** — Register knight_aegis as a separate class clip with start 0, impact 0.5166667 and end 0.8833333. Load it in class mode and clear the override on switch. Keep the role-specific pike and 80% twin attachments. Update any explicit duration or impact entries for E. Do not let old end gates truncate the new actions.
- **tools/pose_baker.gd** — Enable the existing rim report for knight_aegis alongside counter. The inspected baker applies arm interpolation to knight_impact but not knight_rush. Check the contact blend at multiple stride phases. These clips use independent clocks. Check both with the actual pike. Preserve the twin wrist smoothing passes.
- **scripts/actors/hero.gd** — Update _skill_tick, _rush_follow_through, _rush_hit, _try_aegis, _airborne, _tick_counter, receive_hit, the invulnerability query and state exits. Remove the airborne slam_evade exemption for class Aegis only, in both query and hit handling. Remove the class block window. Keep the Lancer locked to the first enemy and use the frontal area check for Swordsman only. Keep legacy logic isolated. Retain swept body and wall checks, safe landing, enemy separation, and cover tests on every hit.
- **scripts/ui/hud.gd, controls_panel.gd and arena_stats_panel.gd** — Label Lancer Q “Aegis Impact”. Remove the class block-window prompt and obsolete window and aerial immunity settings. Show Q readiness by cooldown and combo speed. Expose the tuning below in F3. Use separate E travel durations and preserve per-class cooldowns.
- **tools/class_check.gd and capture tools** — Replace assertions that require prior guard, a counter window, airborne immunity, one Lancer hit, single-target Swordsman Rush or interruption when hit. Verify damage still reduces HP. Keep test switches and unrelated class, legacy and Crossing checks.

## Lancer E · charge, stop, then strike

Lior revised the trigger to enemy impact only. The Lancer retains PR 39’s one-handed pike and shield. Swordsman E keeps its own endpoint slash rule.

1. Play knight_rush. The hero braces through F8 and runs from F8 to F30. Carry the weapon steadily behind the shield with the tip forward. There are **zero** thrusts, hit checks, attack streaks or damage events during travel. Keep WASD facing and sweep the safe body stride, including the last increment. Use the same stop distance as the class charge. A target merely inside attack reach does not trigger the follow-up.
2. On the first valid enemy collision, stop translation immediately. Capture that enemy and start knight_impact at local F0, even on the last travel frame. For point-blank starts test at F8 after the brace. Blend the current pose into the planted pose over three frames without delaying the new clock. Consume the transition once. Clear leftover travel. No piercing, retargeting, chasing or duplicate contact hit.
3. Schedule all three damage checks relative to the new clock. At +6, +14 and +22, check that the captured enemy is alive, reachable, inside the cone and unobstructed. Each beat can hit only that enemy once. If it disappears, finish the animation and allow the remaining beats to miss. Recover through +32. Keep the five-second cooldown from the original press.
4. On a wall or at empty range, use only the F30–40 brake. For early terrain stops blend to F30 without advancing the body. Solid cover wins a tie. Do not enter knight_impact. The proposed miss rule interprets impact as contact with an enemy only.

| Test | Contact | Damage opportunities in cast frames | End |
| --- | --- | --- | --- |
| Point blank | 8 | 14, 22, 30 | 40 |
| Early | 12 | 18, 26, 34 | 44 |
| Late | 28 | 34, 42, 50 | 60 |
| Last travel frame | 30 | 36, 44, 52 | 62 |
| Clear path | None | None | 40 |

The previous travel interval was 0.265 s. The new 22-frame run covers 3.6 m in 0.3667 s, reducing average speed by 27.73%. For both E skills use a short acceleration and brake over the first and final 12% of the interval with a constant-speed middle. Normalize to 3.6 m. Keep incoming damage active and resist interruption through both phases. Do not use the old fixed F21 cancel or F27 exit to cut off the Lancer sequence.

- Suggested tuning retains 32 total raw damage before scaling, split 9 / 10 / 13. Start at 1.05 m reach from PR 39 and a 42° full cone, then remeasure each peak. Push and stagger on the final hit only to keep the target in range. Suggested hit-stop 0 / 0 / 0.055 s and final knockback 3.6. Use light gold tip ticks for the first two and one stronger finish. Replace the old shield impact audio on the thrusts.

## Swordsman E · run into one wide cut

F0–7 lowers the blades, F7–23 covers 3.6 m in 0.2667 s. This deliberately gives the Swordsman a quicker stride than the Lancer. Keep the normal combat run forward-facing. The backward carry belongs only to E.

Transition to twin_impact on first body, wall or maximum travel. Use one transition, including a miss. For a point-blank obstruction, finish the short preparation and start the cut at F7. For a stop on source frame S between 7 and 23, deal damage at S + 8 and finish at S + 21. A stop on F12 hits on F20 and ends on F33. Blend the arriving stride into the plant over two to three frames. At full distance the end pose and feet already match. No movement during the cut.

One right-hand sweep with the off hand opening for balance. Take a single snapshot of all eligible enemies in a proposed 135° full frontal arc, 1.05 m reach plus target radius. Keep the existing base 24 damage per eligible enemy, knockback 1.6, stagger 0.27 s and hit-stop 0.046 s. Check cover individually and apply shared hit-stop and camera feedback only once. A run past open space still finishes with a slash. No damage during travel and no second blade hit.

## Lancer Q · Aegis Impact

Q starts from idle, travel, combat or held guard whenever ready. No successful block, source enemy or window is needed. Transition from the current pose into the common pike-ready entry over about 0.06 s. If stowed, attach pike and shield at the transition and prevent a one-frame duplicate. Do not play a block first. F4 gathers, F7 leaves the floor, F20.5 is the apex, F31 hits and the boots settle at F33. Keep the 0.68 m safe advance between F7 and F28. Keep the current 1.85 m radius, 2.0 power multiplier and 0.10 s hit-stop. Emit a single golden ring from the rim at F31. Damage remains centred on the landing point, with no damage through solid cover.

The old mesh report spanned −1.8 to +2.3 mm. The new keys hold a 0.1836 m shield centre target from F30 to F38, with a near-vertical 89° face plane and body compression behind it. These extra keys keep the steep descent and recovery from pulling the Catmull-Rom interpolation below the F31–37 hold. This is a calibration target. The actual vertex height depends on the mesh, arm reach and pose solve. Check all seven frames and subframes at both rates. If any rim sample falls outside 0–3 mm, adjust the adjacent centre keys by the measured residual toward 1.5 mm and rebake. Do not move the damage frame.

## Swordsman Q · Crosscut

Keep the two existing damage gates and the 0.24 m advance over the original 0.083–0.18 s source interval. Preserve the 1.42 m reach, 106° frontal arc and two 14-damage stages. The revised keys separate the high opening, right diagonal, left return and unwind. Trigger each trail and its hit on the same source clock. The slower version uses the exact same animation.

## Files and verification

- [Late contact](lancer-rush.gif) stops on F28, [early contact](early-stop.gif) on F12 and [empty path](lancer-miss.gif) shows a clean brake without an attack. [Swordsman E](swordsman-rush.gif) shows the low run and one finish.
- [Aegis Impact](aegis-impact.gif) and [Crosscut](crosscut.gif) compare the two Q rates. Both lanes share an additional half-speed viewing factor. The top lane rests after finishing.
- [Event table](events.csv) gives machine-readable source timing. [Review](review.html) collects the studies. This NOTES.md and the patch complete the handoff.
- Static and numerical checks cover the six sections, frame order and track lengths, pike peak timing, independent run and contact clocks, shield target interpolation, both Q event schedules, and GIF decoding. These are target-space checks. No Godot bake, game code changes, gameplay tests or measured mesh clearance are claimed.
- Claude should import with Godot 4.8, run --bake-moves --verify and --measure-hits, update and run the class suite, then the full project autotests. Record idle, run, combat and guard entries, plus early, late, wall and open-ground casts. Check eight facings with the mouse moving. Verify no tip clipping, skating, shield/head intersection or double damage. Test getting hit during each move, including lethal damage, and confirm the Q event positions are identical at both rates. Test Lancer alignment on main with --pike. Check the thrust streak length and F3 pike label against the new model.
