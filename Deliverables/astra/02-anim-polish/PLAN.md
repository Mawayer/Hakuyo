# Hakuyō Brief 02 — Combat animation and camera framing

Make the chibi hero easy to follow in a crowded fight. Borrow the quick response and clear impact Lior enjoys in Hades while keeping Hakuyō’s own characters, voice and MMORPG feel.

## What changed in PR #34

[Main at ceb6bb3](https://github.com/Mawayer/Hakuyo/pull/34) makes the arena the primary review space. Launch `run_game.bat`. Use H for controls, I for gear, Q for Crescent, E after a successful block, and T then B for a mixed group. The old Q and F10 gear shortcuts are gone. [Current controls](https://github.com/Mawayer/Hakuyo/blob/ceb6bb302cdc5ad300a44ed0f49b73e307f71702/README.md#controls)

## In scope

- **Block.** Lean slightly forward and extend the shield. Remove the roughly 2 cm head overlap through hold, recoil and Counter. Keep the face visible.
- **Counter.** Show the catch at actual block contact, then a short brace and a forceful bash. E can come up to 1.8 s later by default. A late Counter should launch from held guard without replaying the enemy hit. Proposed effect for Claude is one short forward shockwave matching the existing hit area. Keep the 0.180 s bash impact.
- **Crescent.** Lior chose a longer wind-up and a slower projectile. Keep the slash itself crisp. Try a single bright edge with a fading trail so the wave reads as one clean arc. Test close and distant targets separately.
- **Sword.** Lior chose 10% longer cuts and 10% more time between strikes. Keep blade contact fast and add time to the preparation and follow-through. Preserve [measured arcs](https://github.com/Mawayer/Hakuyo/blob/main/config/assets.cfg#L48-L50) of 143.4°, 113.5° and 70.3°. Smooth the wrist near the original 0.150 s in cut 1 and 0.417 s in cut 3.
- **Fists.** Lior requested a dedicated left jab to replace the borrowed end of `punch3`. Keep the logical right and left entries, left hand collision and 0.3 s pause from PR #34. Give the hero a relaxed stance and a smooth return to guard. The matching right straight is a separate optional comparison.
- **Camera study.** Compare the [arena default](https://github.com/Mawayer/Hakuyo/blob/main/config/tuning.tres) (orthographic size 9.4, pitch −30°, yaw 45°) with closer and wider views of the same duel and crowded encounter. Judge visible feet, shield outline, incoming threats and safe ground at normal play size. Use the first reference’s cool stone and warm landmarks and the second’s strong action silhouettes as visual cues. Avoid confusing friendly effects with danger zones. Party UI, raids and new maps are ideas in the images, outside the agreed animation and camera study.

## Agreed sword rhythm

Times are seconds from the start of each cut at normal speed. The chain point is the earliest time a queued attack can start.

| Cut | Current duration | New duration | Current chain point | New chain point |
|---|---:|---:|---:|---:|
| 1 | 0.450 | 0.495 | 0.300 | 0.330 |
| 2 | 0.450 | 0.495 | 0.300 | 0.330 |
| 3 | 0.600 | 0.660 | 0.440 | 0.484 |

With both follow-ups queued and no hit-stop, the three cuts start at 0.000, 0.330 and 0.660 s. The finisher ends at 1.320 s. Apply the slowdown once. Check isolated attacks, early and late clicks, and alignment of feet, torso and sword at each transition.

## Proposed Crescent timing tests

- **Crescent.** Try release at 0.350 s instead of 0.279 s and a wave speed of 11 m/s instead of 14 m/s. At 6 m, flight would take 0.545 s instead of 0.429 s. Keep range and damage unchanged. These values are starting points for playtesting.
- **Cancel timing.** Keep free roll cancellation until release and charge MP and start cooldown on release. The [current roll threshold](https://github.com/Mawayer/Hakuyo/blob/main/scripts/actors/hero.gd) of 0.360 s would leave only 10 ms after the proposed release. Have Claude test shifting the recovery thresholds with the release to preserve the existing spacing. Check both the [arena wave](https://github.com/Mawayer/Hakuyo/blob/main/scripts/actors/crescent_wave.gd) and [Crossing](https://github.com/Mawayer/Hakuyo/blob/main/scripts/crossing/crossing.gd), which handle travel separately.

## Review and handoff

Astra proposes poses, camera comparisons and effect notes in this folder. Claude owns integration, mechanics and effects. Check the bake for wrist jumps and head clearance, remeasure all arcs and reach, and flag any arc change for Lior before acceptance. Compare the arena at normal zoom and close up, test gear swaps and late counters, and rerun autotests and the Crossing probe. Record files, changes and unresolved checks in [NOTES.md](NOTES.md).

## Approved scope

Lior approved the plan and requested the dedicated jab. Keep the 1.8 s Counter input window tunable in F3. The [camera study](CAMERA_STUDY.md) is a proposal only. All game-side changes, including wave speed, timing, hit-stop and shockwave, are specifications for Claude in [NOTES.md](NOTES.md).
