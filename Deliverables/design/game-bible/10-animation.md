# 10. Animation

## The feeling to aim for

- **Guardian: heavy and certain.** He plants, drives and holds. You should feel the ground answer.
- **Duelist: quick and precise.** The blade arrives before the thought. Speed comes from the strike, not from rushing the whole move.
- **Cultist: readable and wrong.** A slow, strange wind-up, then a sudden lunge.
- **Bell Warden: tired weight.** Every step costs him, and every blow finishes its arc.

## Timing principles

1. **Load, strike, hold.** A clear wind-up, a very fast strike over a few frames, then a held finish.
2. **Start from the hips.** The hips turn, the torso follows, the arm comes last.
3. **The blade's edge leads.** Never slap with the flat.
4. **The other hand pulls back** to balance the cut.
5. **Feet stay planted** when weight is on them.
6. **Vary the rhythm.** The third hit loads longer and lands harder than the first two.
7. **Return to ready.** Every move ends in a pose the next one can start from.
8. **Response beats beauty.** An evade must always win.

Weight comes from contrast. When an attack feels weak, lengthen the load or the hold before touching the strike.

## Contact frames

**The contact frame is a contract.** It is the moment the blade visibly arrives, and damage, sound, sparks and shake hang on it. Change it only together with the code.

| Move | Contact, in 60 Hz clip frames |
| --- | --- |
| Blade Combo 1 / 2 / 3 | F14 / F13 / F20 |
| Thrust 1 / 2 / 3 | F12 / F11 / F18 |
| Crystal Flurry | F7, 12, 17, 22, 27, 32, 37, 42, 47, 51, then the fan at F56 |
| Passing Cut, after stopping | F5 left, F13 right |
| Blade Spiral | First turn F11 to F32, second to F53 |
| Leaping Slash | F24 in the air, F33 landing |
| Shield Bash | F7 shield, F19 pike |
| Shieldquake | F31 |
| Breakthrough, after stopping | F6, F14, F22 |
| Guardian's Roar | F17 plant, F30 shout |

These are frames in the clip. The game plays the Blade Combo 1.33× faster than the pace set in D135 (D173), stretches the Dash to 0.60 s and Step Back to 0.68 s, and plays some clips slower (D135, D140), so real time is longer: Thrust, Breakthrough and Roar at 0.85×, Leaping Slash 0.75×, slow Shieldquake 0.7×, Shield Bash and slow Crystal Flurry 0.6×. Flurry's draw-back before the fan (F51 to F55) is slowed further, to 0.40 s, or 0.24 s when Q is fast.

**Known quirk:** basic attacks can hit from 2 frames before the contact frame to 3 after. An enemy already in reach may be hit slightly before the blade looks like it arrives.

## Combo flow

| | Next swing from | Can walk from | Ends |
| --- | --- | --- | --- |
| Blade Combo | F24 / F23 / F34 | F27 / F26 / F38 | F29 / F28 / F41 |
| Thrust | F20 / F19 / F33 | F24 / F23 / F35 | F26 / F25 / F38 |

One Blade Combo to the next takes about 1.72 s.

## Impact

| | Light hits | Third hit |
| --- | --- | --- |
| Duelist hit-stop | 0.029 s | 0.065 s (**Merging**, D201; 0.06 before) |
| Guardian and Wanderer hit-stop | 0.05 to 0.06 s | 0.075 s (**Merging**, D201; 0.09 before) |
| Knockback, Duelist / Guardian | 0.5 / 2.5 to 3 | 2.7 / 7.5 |
| Step into the hit, Duelist | 0.13 to 0.16 m | 0.32 m |
| Step into the hit, Guardian | 0.25 to 0.30 m | 0.85 m |

- **On a hit:** a tiny freeze, a push of the camera along the blow, a bright edge on the victim, sparks and a number. Heavy hits and crits add a small zoom. [Chapter 4](04-combat-systems.md) has the three strengths (**Merging**, D201).
- **The victim bends away from the blow,** further for heavy ones.
- Crystal Flurry's rapid cuts have no freeze. Ten freezes would ruin the rhythm. The fan gets the weight.
- Only the hero's death slows time.

The skills' freezes are longer since D201 (**Merging**), which answers Astra's proposal in pack 35.

## Movement

- The hero leans into a run, plants to stop and turns back without snapping (Built).
- **Walking eight ways** (**Merging**, D204): over the shoulder in a fight, the hero watches the crosshair while his hips and legs turn toward the way he goes. Past about 115° he steps backward, on his forward gaits played from their end. There are no clips made for strafing. A planted foot slides 0.33 to 0.43 m/s, as in a plain run. A blow brings his legs back under him before the blade is out.
- Shiori's legs follow where she walks while her body faces the hero.

## Making a clip

| Rule | Why |
| --- | --- |
| Take body timing from real motion, hand-key the arms and blades | It grounds the weight and keeps chibi reach |
| Keep the shared 24-bone rig and names | Every tool depends on it |
| Joint turns over 30° in one frame, or blade turns over 70°, raise a warning | They look like pops |
| Check at real game size, in both cameras | Close-ups flatter everything |
| Bake with the project's tool, then re-measure hits | Damage areas come from the clip |
| Smears are only a preview effect | They aren't baked in |

**Check before handing over:** Can you name the move from its silhouette? Does the contact frame match the table? Do the feet hold? Does it still work at 118 pixels tall?
