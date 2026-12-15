# Camera study · Hakuyō combat arena

**Try Balanced first.** One step closer than the arena default makes a standing hero about 16 pixels taller at 1080p. It leaves space for the incoming swing and room to read the line of a six metre Crescent. Keep the existing zoom control so a player can pull back in a busy fight.

These are proposals. No camera, saved zoom, viewport, HUD or scene has changed.

## Three views and the control

Use a 16:9 viewport at 1920 × 1080 and repeat at 1280 × 720. Hold pitch at −30°, yaw at 45°, distance at 30 m and keep vertical size fixed across aspect ratios. Change only orthographic size in the first comparison. Distance alone does not zoom an orthographic view.

| View | Vertical size | Ground width × depth along screen axes | Hero height | Pixels at 720p / 1080p | Main tradeoff |
|---|---:|---:|---:|---:|---|
| Current control | 9.400 | 16.71 × 18.80 m | 10.7% | 77 / 115 | Familiar framing and room for approach |
| Close | 7.279 | 12.94 × 14.56 m | 13.8% | 99 / 149 | Best view of the fist and shield. More risk of losing a flanking enemy |
| **Balanced** | **8.272** | **14.71 × 16.54 m** | **12.1%** | **87 / 131** | Readable attack silhouettes with moderate follow |
| Wide | 10.600 | 18.84 × 21.20 m | 9.5% | 68 / 102 | More context for groups. Small hand detail and exposed level edges are the risks |

The [current rig](https://github.com/Mawayer/Hakuyo/blob/ceb6bb302cdc5ad300a44ed0f49b73e307f71702/scripts/core/camera_rig.gd) uses KEEP_HEIGHT, a saved zoom, and a 12% size step. From full zoom out, use one step in for Balanced or two for Close. Wide exceeds the 9.4 cap, so it is a hypothetical trial for Claude. Retain the existing 4.0 minimum. Raising the cap also changes the follow calculation. For a fair comparison, match the camera centre for the static shots and check normal follow separately.

These are geometric estimates. Width equals size × 16/9. Ground depth equals size divided by sin(30°). A vertical 1.16 m line projects to 1.16 × cos(30°) divided by size as a fraction of screen height. Hair, pose, the depth of a chibi head, and camera effects change the visible silhouette. Ground coverage describes an infinite plane, not extra playable space.

## What to borrow from the references

- **First image.** Cool stone and water make the warm bells and lanterns easy to locate. Keep strong detail at the perimeter and a quieter floor under the actors. Preserve Hakuyō’s own costumes, scarf and proportions.
- **Second image.** The large boss silhouette and bright leading edge of the player’s swing survive a crowded frame. Several warning colours, party labels and similar red arcs compete for attention. Give danger a persistent ground outline, a friendly strike a short moving edge, and the bash a compact forward burst. Distinguish them by shape and timing even without colour.
- **Scale.** Use both images to judge what must stay legible. Neither image establishes world units, exact camera angles or the need for party panels. Keep nameplates and effects clear of the hero’s feet and the closest safe path. Treat any future party UI as a separate design decision.

## Comparison for Claude and Neon

1. Start the arena with the sword and shield equipped. Match actor positions, facing, quality, viewport and animation beat. Zoom is remembered between runs. Wait for camera easing and any hit zoom to settle. Capture a front and a side view of held block, then the shield at contact and the finisher at its low point.
2. Repeat against a single enemy and a mixed group via T then B. Use the same count within the existing 12-enemy cap. Cross the centre and move to a corner. Check whether an enemy can begin an attack from behind the HUD or off screen. Follow a full-range Crescent across and away from the camera.
3. At both resolutions, identify the hero, striking hand, shield direction, nearest threat and one escape path without F2. Turn F2 on for a separate collision check. If Close hides the wind-up, reject it for default play. If Balanced hides an attacker visible at the control, keep 9.4 as default and allow the player to zoom in.
4. If bodies still hide the ground after picking a size, compare −33° pitch at the same size and yaw. It reveals more ground between overlapping actors on screen but shortens upright silhouettes. Check top and bottom cropping again. Keep the Crossing’s painted backdrop and fixed camera separate.
