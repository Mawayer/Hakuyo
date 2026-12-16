# Brief 08 · Lancer pike clearance

The proposed [moves patch](moves_patch.cfg) fixes the two reported poses in an isolated Godot 4.8 check against [Hakuyō e402c2a](https://github.com/Mawayer/Hakuyo/tree/e402c2a). The main game is untouched. [Frame data](clearance.csv) covers all nine knight clips at 120 Hz plus the two replacement clips.

![Changes in clearance across the two clips](clearance.png)

## Changes

- **knight_jab2** — Adjusted only the right hand and its orientation targets at frames 5, 11 and 14. The wind-up moves the hand outward earlier and rolls the wrist progressively. The two extension targets keep the shaft away from the sleeve as the torso rotates. Start, return, feet, shield, lean, twist and all timestamps match the original. No edits to the attachment, grip setting, model, shared hit reach or gameplay.
- **knight_run** — Changed only the arm key's right hand position and edge orientation. The target moves 7 mm outward and 16.2 mm back. The blade direction, source gait, relax weight, shield and loop duration remain unchanged.
- Jab 2 still hits at F11 (0.183333 s), chains at F19, permits movement cancellation at F23 and ends at F25. The gameplay reach remains 1.05 m. Horizontal tip distance at F11 is 1.043172 m in both versions. Maximum sampled distance is 1.052126 m in both. The visual maximum occurs at F12 instead of F13. The new F11 tip is closer to the aim centre and about 32 mm higher. Compare this silhouette in gameplay. Run has no hit event.
- Including the forearm, Jab 2 clears by 9.177 mm at F11, 8.999 mm at F12 and at least 5.241 mm across the clip. The run clears by at least 10 mm throughout. No changes to the other seven clips.

## Every frame checked

Zero-based frames at 60 Hz. The interval is inclusive in steps of 0.5 frame. The run ends at 0.625 s, so the last sample is F37.5. 774 reference samples plus 127 revised samples give 901 rows. Reference means the project's original moves.res. Final means the new two-section patch. Distances at or above 10 mm are reported as 10. A zero means mesh surfaces touch or intersect. It is not a penetration depth.

| Clip | Frames | Samples per version | Body minimum, mm | Including right forearm, mm |
| --- | --- | ---: | ---: | ---: |
| knight_ready | 0–102 | 205 | ≥10 | 4.60 |
| knight_run | 0–37.5 | 76 | 0 → ≥10 | 0 → ≥10 |
| knight_step | 0–29 | 59 | ≥10 | 5.24 |
| knight_impact | 0–32 | 65 | 6.97 | 0 |
| knight_rush | 0–40 | 81 | ≥10 | 5.24 |
| knight_jab1 | 0–26 | 53 | 0 | 0 |
| knight_jab2 | 0–25 | 51 | 0 → ≥10 | 0 → 5.24 |
| knight_jab3 | 0–38 | 77 | 4.94 | 0 |
| knight_aegis | 0–53 | 107 | 4.27 | 0 |

**Additional findings in unchanged clips.** Full shaft thickness against the body flagged Jab 1 at F13–15. Including the forearm also flagged Jab 1 at F8.5–23, Jab 3 at F14–34, Impact at F5–8.5, F12–16.5 and F20.5–27.5, and Aegis at F16–23. These are pre-existing geometric contacts. They need visual review to distinguish a visible sleeve intersection from contact hidden by the pose. The project line check excludes the forearm. No change to those clips is included.

## Measurement method and limits

The isolated [verification fixture](verification/README.md) uses Godot 4.8 stable, the GitHub hero, pike, buckler and original animation library, and the relevant pose math from tools/pose_baker.gd. The downloaded binary files were checked against their GitHub blob IDs. A control bake of the unmodified run and Jab 2 reproduced hand, tip and butt positions within 0.001 mm of the existing animation library.

The project-style line test samples from 70 mm behind the hand toward the butt. It reproduced the Jab 2 hit at F12 and missed the run. Both edited clips now pass. The second test skins the hero at each sample and checks triangle distances against the rear surface of the imported pike, including its thicker end. It cuts the geometry at a plane 70 mm behind the hand projected onto the shaft axis. Body excludes triangles where any vertex has more than 40% combined weight on the right hand and forearm, as in the baker. The wider check excludes only the gripping hand using the same threshold. The mesh inside the hand zone is outside this audit. The original body contacts were F11.5–14.5 on Jab 2 and F13–14 plus F29–37.5 on the run.

These are discrete, isolated playback samples. They do not guarantee clearance during runtime blending. No game code, game project files or original animations were edited. No live arena test or full project autotest was run.

## Claude integration

1. Replace only [clip_knight_run] and [move_knight_jab2] in [config/hero_moves.cfg](https://github.com/Mawayer/Hakuyo/blob/e402c2a/config/hero_moves.cfg#L770-L910) using moves_patch.cfg. Do not append duplicate sections. Keep the shared [prop_pike] settings and [class timing](https://github.com/Mawayer/Hakuyo/blob/e402c2a/scripts/actors/hero.gd#L1866-L1879).
2. In an integration worktree, rebake with --bake-moves --verify and run --measure-hits. Confirm Jab 1/2/3 still read 1.04 / 1.05 / 1.06 m. Confirm there are no new rear-shaft warnings and compare all nine clips. Inspect run entry and exit, full-stride hip clearance, and the Jab 1 → 2 → 3 blends in the arena from the rear right and side. Review the additional frame ranges above separately.
3. Run class checks and project autotests. Keep verification/ as a local QA fixture only. It contains source copies, intermediate trial inputs, caches and audit data. Do not install it or its moves.res in the game. The folder-level .gdignore keeps this deliverable out of the parent project's importer.
