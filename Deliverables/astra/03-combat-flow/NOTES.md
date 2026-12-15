# Hakuyō · Combat flow 03

Astra · 15 December 2026 · Godot 4.8 Compatibility · Proposal for Claude  
Source reference [Mawayer/Hakuyo main at 2e09c1a](https://github.com/Mawayer/Hakuyo/tree/2e09c1a38ac82b6fdf4ddd8bf3a814d182e54fbf)

**Start with [review.html](review.html)**. Open the file in a desktop browser. It works offline and starts paused on cut three at 0.250 s. Use **−1 / +1**, **Play**, the camera menu and **Inspect change**. Pick **Hurt** to see the shield gap at 0.500 s. The two panels show synchronized joint tracks on simplified shapes. Only the AVI shows the game’s actual art, effects and camera.

## Files in this delivery

| File | Purpose |
| --- | --- |
| [moves_patch.cfg](moves_patch.cfg) | Source for six replacement sections in the hero pose baker. Integrate from this file. |
| [moves_preview.res](moves_preview.res) | Candidate Godot AnimationLibrary for A/B review. All 12 clips are present. Six have revised tracks. |
| [review.html](review.html) | Self-contained comparison with ten selectable motions. The jab, block, Counter and Crescent are unchanged references. It embeds both library snapshots. |
| [arena-baseline.avi](arena-baseline.avi) | Local evidence from the existing classic arena, 420 frames at 1600 × 900, 60 fps. Open in a video player. Keep out of the game and source control. |
| [arena.log](arena.log) | Local Godot startup log for the manual pass. Do not commit. |
| [autopilot.log](autopilot.log) | Local Godot startup and movie settings for the recorded pass. Do not commit. |
| [NOTES.md](NOTES.md) | This review, the revision plan and integration instructions. |

## What I changed

The hero stays recognizable at arena scale. I kept the chibi proportions, equipment and shared starting pose. Input timing and the follow-through now have separate things to test. A player who chains immediately skips the recovery work on cuts one and two.

| Section | Revision | Where to look |
| --- | --- | --- |
| `move_combat_idle` | A deeper knee bend, small outward guard shift and delayed motion of the point. The loop meets the same pose at both ends. | 0.73–1.22 s of the 1.8 s loop |
| `move_sword_cut1` | Guide the hand back through center and ease into the hip. An extra pose spreads the last wrist turn across several frames. | Let the first cut finish alone, especially 0.42–0.49 s |
| `move_sword_cut2` | Elbow folds earlier as the point returns, then the shield follows. | Stop after two clicks and watch 0.38–0.49 s |
| `move_sword_cut3` | Shift the hand target inward by 2.5 mm at 0.2353 s, adjust the elbow and edge at 0.2593 s, then add a small settling motion after the restart pose. | Frames 14–17 and 29–40 |
| `move_right_straight` | Replace the 0.598 s static tail with a rebound and a small breath. Preserve the guard at 0.512 and 0.640 s and the exact left jab entry at 0.340 s. | One unarmed click, then try a pair |
| `clip_hurt` | Keep the original body flinch and right arm. Give the held left arm a lower, wider shield target to clear the head. | 0.500 s, side and front |

The six other clips retain their original track values. There is no new character mesh, weapon, change to attack speed, foot targets, combat rules, camera or effects in these files.

## How Claude should integrate

1. In an isolated Claude task worktree, compare the current [hero poses](https://github.com/Mawayer/Hakuyo/blob/2e09c1a38ac82b6fdf4ddd8bf3a814d182e54fbf/config/hero_moves.cfg) and rig with the snapshot above. Reconcile any newer edits first. **Replace only the six matching sections** in `config/hero_moves.cfg`. Keep their existing order, the settings section and every unrelated section. Replace stale comments alongside each section. Do not append duplicate headers or replace the entire file.
2. Keep `config/assets.cfg` clip mappings and reviewed time markers as they are. In that worktree, run the normal [pose baker](https://github.com/Mawayer/Hakuyo/blob/2e09c1a38ac82b6fdf4ddd8bf3a814d182e54fbf/tools/pose_baker.gd) and measure the result. These commands write generated files.

```powershell
.\run_game.bat -- --bake-moves --verify
.\run_game.bat -- --measure-hits
.\tools\run_autotest.ps1
.\run_game.bat -- --classic
```

3. Inspect `assets/characters/hero/moves.res`, clearance warnings and measured changes to `config/assets.cfg`. Keep the engine bake as the integration version. The optional preview is an offline reconstruction using per-key rotation and hip deltas on the GitHub library. To inspect it separately in Godot, open a copy as an AnimationLibrary in a disposable matching project and inspect the named clips on the hero skeleton. Do not load both sets of identical clip names into one player. No runtime dependency on this delivery is needed.
4. Review the arena at normal zoom and then F2. Press H for controls. Click once, twice and three times, then continue into another first cut. Repeat while steering out of recovery, rolling with Space and holding right mouse to block. Check both facing directions and an enemy directly above the hero on screen. Use I to remove the sword, then compare a single right straight with a queued left jab. Re-equip the sword and shield, check Q, and press E after a block within 1.8 s. Verify a hit taken with the shield down from front and side. Check the actual hair silhouette and the wrist at blend boundaries.

## Offline verification

I decoded the existing library, reconstructed the skeleton and sampled the proposed pose keys at 60 Hz. The baseline solve matched the five source moves to within 0.31° per joint. The preview applies the change from that solve to the original tracks. I decoded the resulting library again and checked all 17,925 keys across 300 tracks for finite values, ordered times, unchanged timing and transition values, and normalized rotations. The authored handoff poses match their successors. These checks do not establish engine import or gameplay feel.

| Cut | Largest right wrist turn per 60 Hz step, original → preview | Arc | Reach | Hit window in clip seconds | Chain / movement / end |
| --- | --- | --- | --- | --- | --- |
| 1 | 22.79° → 18.34° | 143.4° | 0.78 m | 0.150–0.267 | 0.330 / 0.440 / 0.495 |
| 2 | 18.82° → 15.81° | 113.5° | 0.79 m | 0.167–0.283 | 0.330 / 0.440 / 0.495 |
| 3 | 28.43° → 24.42° | 70.3° | 0.79 m | 0.217–0.333 | 0.484 / 0.594 / 0.660 |

The 120 Hz tip-path estimate retains the measured arcs, reach and windows at game precision. Impacts stay at 0.2166667, 0.2166667 and 0.2833333 s. During hurt, minimum shield-disc to head-sphere clearance changed from **−2.37 cm to +4.87 cm** at 0.500 s. Hair, prop thickness and live blends still need visual review. Recheck the third cut’s forearm as the new pose shares more rotation with it.

## Revision phase for Claude · proposals only

**First, make a second tap reliable.** In the [hero input logic](https://github.com/Mawayer/Hakuyo/blob/2e09c1a38ac82b6fdf4ddd8bf3a814d182e54fbf/scripts/actors/hero.gd), the 0.25 s buffer can expire before the chain opens. At 1× speed, taps in roughly the first 80 ms of cuts one and two or 90 ms of the straight are at risk. This is a code-derived prediction. The recording does not establish a lost click.

- For an eligible next hit, keep one fresh attack press until the current move’s first legal chain tick. Consume it once. Keep the existing active windows, dash priority and final fist pause. A deliberate guard, a newer special, a roll, hurt, death or a gear change must not leave a stale swing queued. Keep classic mode tap-driven.
- Test second taps at 0.04, 0.12 and 0.29 s. Expect exactly two actions for two presses. Check an early finisher restart separately to avoid an unwanted fourth swing. Holding or spamming within a single link must not pre-book the following link.

**Second, shorten the wait after one punch.** The right hand is back at guard at 0.512 s, but walking can currently wait until 0.834 s and the clip entry ends at 1.11 s. Try `punch1.move_cancel = 0.512` and `punch1.end = 0.640` in the clip map as a separate A/B test. The file already has that guard key. Preserve the 0.250 impact, 0.340 chain, left jab and 0.30 s pause after the pair. Verify late presses near 0.60 s blend into the jab without snapping back to the earlier recoil. The delivered library keeps the full duration for compatibility.

**Third, make contact easy to see.** In the recording, the enemy hood overlaps the hero’s hair around frames 50–56. Damage appears near frames 62 and 86. At frame 92 the second red arc crosses the hair while the blade points down to the right. The violet threat area is still visible underneath. The roll separates the silhouettes around frames 122–152. Frame numbers are zero-based and describe the original arena.

- Try a short ribbon sampled from the moving blade during its existing active window. Start with the outer 60% of the blade, about 65 ms of history and a 50 ms fade. End it on interruption, freeze the sample clock during hit-stop and avoid connecting separate swings. Keep damage on the present swept hit test. Check all four facing directions with F2 off, then verify alignment with F2 on.
- Keep the existing 50 / 60 / 90 ms hit-stop for the first comparison. Use a small contact spark where the hit lands. Only the finisher needs the wider accent. Keep hostile ground warnings readable and avoid adding camera shake before checking the trail alone.
- If the heads still merge, first try a subtle rim on the visible hero contour while occluded. Compare at the current camera against a 3° steeper view at the same hero size. This is a camera study only. Preserve the arena framing and input mapping unless the playtest favors a change.

**Limits.** I launched the existing arena with `run_game.bat` on Godot 4.8. The manual pass ended in defeat before I could verify a full combo. The fixed-rate second pass used `--classic --autopilot`. The footage shows the existing build. The new assets have not been installed, played in Godot or run through the project tests. The HTML frame reader and drawing logic ran on all ten selections with a simulated canvas. Browser policy prevented a visual check of the local file. The preview SHA-256 is `2D16B2D9ABA5EB08910158E7D69A37D243E4DCF3B7515DE4AFFF642E3AFA8A0F`.
