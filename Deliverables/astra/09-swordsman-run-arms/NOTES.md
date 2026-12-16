# Brief 09 · Swordsman combat run

## Claude handoff

In config/hero_moves.cfg on the inspected GitHub main, replace lines 690–694 inclusive with the five lines of moves_patch.cfg. Locate [clip_twin_run] immediately before [move_twin_spin] if lines shift. Only line 693 (arm) and 694 (relax) differ. Replace the existing section once. Leave the following section intact.

No pose_baker.gd patch is required. Its existing _bake_clip blend at lines 886–891 already supports this. Re-bake moves.res in your worktree using the standard project bake. Check the twin_run clip under the Swordsman combat locomotion selection in scripts/actors/hero.gd. Check the transitions from ready and back, and verify knight_run and the sheathed run remain unchanged. No gameplay, attachment, model, timing or speed edits.

## Motion

The run contributes 41% of the upper arm and forearm rotations, up from 4%. The held pose supplies the rest and keeps local hand rotations fixed. Separate hand targets and blade orientations leave room for the sleeves and thighs. Existing torso and head motion, lean, root and leg tracks stay intact. The 0.625 s loop retains the original footfalls. Forward/back wrist travel increased from 112 to 230 mm on the right and 101 to 235 mm on the left. Same-side wrist and foot forward positions correlate at −0.79 and −0.85 respectively, showing the alternating swing.

## 120 Hz clearance

Godot 4.8 isolated fixture, samples 0–75 inclusive at n/120 seconds, including both endpoints. 76 poses and 152 sword checks. Zero sampled contacts outside the grip exclusion.

| Minimum gap | Right | Left |
|---|---:|---:|
| Body including sleeves and legs | 18.10 mm at sample 65 | 10.78 mm at sample 25 |
| Hips and legs | ≥24 mm | 19.51 mm at sample 19 |
| Floor | 323.45 mm | 333.31 mm |

Sword meshes remained separated along the lateral axis by at least 128.34 mm. Measurement used the full sword meshes at 80% with the offhand mount offset from character_visual.gd. Each was checked against the skinned hero triangles excluding only triangles where any vertex has over 40% weight on that sword's gripping hand. Lower-body classification uses over 40% combined hips and leg weight on any vertex. Mesh distances use triangle intersections and vertex-face and edge-edge distances with a 24 mm search limit. A value of 24 means at least 24 mm.

The original config reproduced the reference moves.res samples within 0.000001 per component. Only LeftArm, LeftForeArm, LeftHand and their right-side equivalents changed beyond 0.00001 in the skin transforms. Maximum foot or hip position component difference from the reference was below 0.001 mm.

## Files and limits

- moves_patch.cfg is the only integration input.
- clearance.csv records all 76 samples in millimetres and time in seconds.
- run-comparison.gif is an offline view of the sampled meshes with diagnostic colors. Orange marks right and cyan marks left. GIF timing rounds the loop to 0.63 s.
- NOTES.md contains this handoff.
- verification/ and .gdignore are local QA only. Leave the fixture, trial configs, imported resources and caches out of game integration. In verification/, audit.gd with arguments baseline ref final produces the pose samples. Run measure.py with NumPy for the CSV and preview.py with Pillow and NumPy for the GIF. final.cfg mirrors the patch.

The check covers the standalone run at the sampled times. Runtime transition blends, other gear and the integrated arena still need review after Claude re-bakes. No repository animation library was changed.
