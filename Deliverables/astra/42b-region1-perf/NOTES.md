# Pack 42b   /   Dusk Coast performance pass

**All average targets passed. One of 2,592 timed walk frames and three of 6,900 additional road-scan frames missed the minimum targets.** Peak visibility fell from 111,665 at metre 376 to 90,073 at Haru's Landing, yaw index 7, a 19.3% reduction. All 32 traversal checks passed on the unchanged collision geometry.

## How to run

Open Walk.bat on the test PC. It checks for a running Godot, waits, then uses the isolated copy of tools/godot.ps1 and the shared lock. User data and logs stay in qa. The launch window is 1920 × 1080, vsync disabled, 144 FPS cap. WASD moves, mouse looks, V switches the camera, T follows the road, P cycles Low / Medium / High. Use P instead of the base game's F4. H hides the helper text. Esc quits.

The integration archive is Region1.zip. Extract under the project root in a worktree. Use region1/overland_region_1.tscn, bind coast.walker to the player, call coast.fit_actor(instance) once on each non-player actor with imported LODs, and port profile() and filter_edges() from the optional playable trail.tscn / trail.gd example. Keep the resolve layer behind HUD layers. The sample harness replaces arena movement for walking only. The zip contains scenery, the original marker contract and the movement example. The staged test project also includes the animated residents. The game still owns production spawning and combat.

## Comparable measurements

Godot 4.8 GL Compatibility on Intel UHD, same offscreen 1920 × 1080 window and 144 cap throughout. Each row below uses the original nine walking segments, 48 consecutive measured frames per segment, both camera modes independently. Real elapsed microseconds between frame-post-draw callbacks, no fixed time step or image capture. The original six-frame settle after moving between locations and 28-frame settle on the first stop remain. Average is frame count / elapsed time. Minimum is the reciprocal of the single longest frame. P99 is a frame time in milliseconds. Misses count individual frames slower than 60, 45 and 30 FPS respectively. Location offsets start at zero within each segment.

The frames rows are archived Pack 42 samples. Before rows are a fresh baseline with Medium added. After rows use the revised profiles. The old combined averages and minima were 129.39 / 22.40 Low and 40.27 / 9.13 High. The spread between old and fresh baseline shows why the paired rerun matters.

| Test | Setting | Camera | Mean FPS | Minimum | P99 ms | Misses | Longest frame at |
|---|---|---|---:|---:|---:|---:|---|
| frames | Low | ISO | 127.00 | 22.40 | 19.32 | 15 | 05-forest +24 |
| frames | Low | OTS | 131.87 | 26.67 | 17.23 | 5 | 05-forest +1 |
| frames | High | ISO | 37.64 | 9.13 | 65.24 | 86 | 03-meadow +18 |
| frames | High | OTS | 43.29 | 12.88 | 57.25 | 39 | 08-sea-gate +26 |
| before | Low | ISO | 143.27 | 52.38 | 10.20 | 1 | 06-stones +30 |
| before | Low | OTS | 143.62 | 105.47 | 8.40 | 0 | 05-forest +32 |
| before | Medium | ISO | 71.38 | 21.41 | 39.51 | 12 | 08-sea-gate +34 |
| before | Medium | OTS | 91.57 | 20.82 | 29.74 | 5 | 01-shipwreck +4 |
| before | High | ISO | 50.74 | 12.41 | 59.87 | 14 | 03-meadow +3 |
| before | High | OTS | 63.21 | 19.29 | 44.10 | 10 | 07-terraces +6 |
| after | Low | ISO | 143.62 | 99.26 | 8.52 | 0 | 06-stones +35 |
| after | Low | OTS | 143.39 | 57.30 | 10.04 | 1 | 16-summoner +3 |
| after | Medium | ISO | 138.40 | 45.65 | 10.87 | 0 | 08-sea-gate +40 |
| after | Medium | OTS | 142.99 | 45.36 | 8.59 | 0 | 07-terraces +34 |
| after | High | ISO | 143.59 | 83.79 | 9.16 | 0 | 06-stones +9 |
| after | High | OTS | 140.60 | 43.34 | 9.76 | 0 | 07-terraces +42 |

## What changed and why

- The expensive repeatable drops followed rendered frame count. With the original MSAA on the revised map the High trace repeatedly spikes at ISO sample 378 (Sea-Gate) and shoulder sample 324 (terraces). Medium shifts to 370 and 316 respectively. The same slowdown also appears in quiet areas. In pass1 High ISO the stalls often recur every 50 measured frames, with extra unmeasured settle frames between sections. This pattern and the controlled noaa run point to the multisampled rendering path and frame pacing. They do not identify a specific driver operation. The total primitive count alone did not predict stalls. Disabling MSAA with outlines and full resolution retained raised both preset means above 143 FPS in the diagnostic run. Force-sync did not remove the stalls.
- Low remains 1440 × 810 internal, no outlines or MSAA. Both upper presets keep 1920 × 1080 internal and the original character outlines. Medium now blends two samples along contrast edges. High adds two longer taps and a luminance guard. This preserves scene design and colour but changes subpixel edge coverage. The native GL renderer rejected engine FXAA. Higher internal resolution plus bilinear downsampling missed the minimum targets. See the equal-settings fixed rows for the cost of keeping 2× and 4× MSAA.
- Specialised the shared ground and prop shader at bake time. Ground and sea no longer include the foreground discard, allowing early depth rejection. The art still cuts away between hero and camera. Geometry, baked sunlight, pines, wood textures, flags, animated water and sky fog remain. No live shadow lights were involved. Actor resources were already preloaded. There was no evidence of repeated first-use compilation on the hitches.
- Imported mesh LOD bias 0.27 on preview NPCs and monsters reduces the high submitted geometry around the lower stairs. Hero stays at original fidelity. An aggressive 0.14 trial reached 83,223 but saved detail was worth retaining. No changes to spawn counts, terrain heights, visible range or collision.
- Remaining isolated missed frames are labelled by location and duration in qa/misses.csv. Their exact OS, driver or GPU origin cannot be inferred from wall time. The measurements include them all.

## Where frame time is still lost

- In the nine-stop test only frame 387 of Low shoulder missed. At 4B, three frames into the summoner segment, 17.453 ms versus a local median of 6.672 ms. It had 55,317 primitives and 62 draws. Low shoulder was faster on the fresh baseline at its worst frame, even though it substantially improved on the archived Pack 42 minimum.
- The separate road sweep lost Medium shoulder at 317.45 m (25.296 ms) and 340.20 m (36.298 ms), and High shoulder at 338.80 m (34.298 ms). The last two near the first downhill flight had 52 draws and under 58k primitives. The heavier run of frames at grazing view angles persisted at 336–340 m in the initial sweep. The exact outlier moved. Treat this as a view-sensitive rendering hotspot with intermittent stalls. It does not coincide with the maximum geometry load. No per-draw GPU trace was available to attribute those frames to one mesh.
- The staged loader primes ten views in both cameras under a loading card before handing control to the player. Compare unprimed and primed. This reduced outliers during the final stop test, but shared-machine timing remains variable. Skipping texture work beyond full fog and moving discard earlier did not reliably improve the stairs and hurt other locations, so that variant (haze) was rejected. The shipped surface uses the original fog formula.
- The 900-view high sweep used the same 100 positions × eight shoulder angles and one wide ISO view. See qa/sweep.csv, qa/original_scan.csv and qa/paths.txt. The 32 cases comprise 16 routes forward in ISO and backward in shoulder mode. The separate static game screenshots in shots/ check composition. Across six matched images of the beach, village and shrine, mean absolute RGB errors range from 0.32 to 1.06 on an 8-bit scale per channel. This does not rule out small differences in moving edges or thin silhouettes. Sea-Gate was excluded because Pack 42 used a retake angle.

## Whole-road inspection

| Test | Setting | Camera | Mean FPS | Minimum | P99 ms | Misses | Longest frame at |
|---|---|---|---:|---:|---:|---:|---|
| before_route | Low | ISO | 143.88 | 68.76 | 8.29 | 0 | Upper terraces 309.05 m |
| before_route | Low | OTS | 143.74 | 39.32 | 9.62 | 3 | Shipwreck 26.25 m |
| before_route | Medium | ISO | 74.44 | 22.66 | 38.55 | 26 | Upper terraces 337.40 m |
| before_route | Medium | OTS | 97.48 | 22.26 | 27.69 | 24 | Upper terraces 338.10 m |
| before_route | High | ISO | 53.01 | 15.20 | 55.92 | 30 | Plateau 280.70 m |
| before_route | High | OTS | 64.82 | 14.34 | 42.12 | 27 | Upper terraces 336.70 m |
| after_route | Low | ISO | 143.99 | 73.60 | 8.21 | 0 | Meadow 90.30 m |
| after_route | Low | OTS | 144.00 | 117.97 | 8.12 | 0 | Upper terraces 335.65 m |
| after_route | Medium | ISO | 143.87 | 53.36 | 8.98 | 0 | Sea-Gate 398.30 m |
| after_route | Medium | OTS | 140.76 | 27.55 | 11.95 | 2 | Upper terraces 340.20 m |
| after_route | High | ISO | 143.98 | 71.43 | 9.46 | 0 | Upper terraces 322.00 m |
| after_route | High | OTS | 142.10 | 29.16 | 11.60 | 1 | Upper terraces 338.80 m |

This additional spatial sweep advances 0.35 m per rendered frame along the continuous baked centreline, with the animated hero posed on the road and yaw taken from the tangent. There are 1,150 frames per camera per preset, including the endpoint. This accelerated pass maps the entire road without sampling fewer positions on slower presets. It is separate from the original real-time walking test and the physical traversal checks. qa/before_route.csv and qa/after_route.csv include XYZ, metres, draws, visible primitives and wall time per frame. The last baseline Low shoulder leg ran in a separate invocation after the frame-count guard interrupted the first sweep. The Godot process and physics monitors in those files are periodic statistics. They are not per-frame GPU timers.

## Diagnostic runs on revised terrain

| Test | Setting | Camera | Mean FPS | Minimum | P99 ms | Misses | Longest frame at |
|---|---|---|---:|---:|---:|---:|---|
| pass1 | Low | ISO | 142.38 | 38.77 | 9.12 | 1 | 03-meadow +10 |
| pass1 | Low | OTS | 143.49 | 99.76 | 8.97 | 0 | 05-forest +31 |
| pass1 | Medium | ISO | 93.23 | 29.68 | 15.54 | 1 | 08-sea-gate +34 |
| pass1 | Medium | OTS | 96.40 | 30.86 | 14.25 | 1 | 07-terraces +28 |
| pass1 | High | ISO | 68.49 | 20.12 | 38.95 | 9 | 08-sea-gate +42 |
| pass1 | High | OTS | 69.61 | 19.88 | 37.44 | 8 | 07-terraces +36 |
| fixed | Low | ISO | 143.39 | 96.52 | 8.27 | 0 | 05-forest +22 |
| fixed | Low | OTS | 143.65 | 111.59 | 8.27 | 0 | 01-shipwreck +45 |
| fixed | Medium | ISO | 94.56 | 28.06 | 16.52 | 1 | 08-sea-gate +34 |
| fixed | Medium | OTS | 96.08 | 30.30 | 16.43 | 2 | 07-terraces +28 |
| fixed | High | ISO | 69.75 | 20.29 | 39.51 | 7 | 08-sea-gate +42 |
| fixed | High | OTS | 69.12 | 20.08 | 39.48 | 9 | 07-terraces +36 |
| sync | Low | ISO | 143.63 | 113.88 | 8.22 | 0 | 08-sea-gate +11 |
| sync | Low | OTS | 143.39 | 92.15 | 8.02 | 0 | 02-haru +47 |
| sync | Medium | ISO | 94.70 | 39.01 | 15.97 | 1 | 08-sea-gate +34 |
| sync | Medium | OTS | 99.15 | 31.80 | 13.07 | 1 | 07-terraces +28 |
| sync | High | ISO | 67.59 | 19.50 | 40.84 | 9 | 08-sea-gate +42 |
| sync | High | OTS | 69.71 | 20.00 | 38.92 | 6 | 07-terraces +36 |
| noaa | Low | ISO | 143.70 | 110.98 | 8.28 | 0 | 16-summoner +15 |
| noaa | Low | OTS | 143.71 | 119.36 | 8.11 | 0 | 08-sea-gate +38 |
| noaa | Medium | ISO | 143.95 | 81.26 | 8.41 | 0 | 08-sea-gate +31 |
| noaa | Medium | OTS | 143.62 | 111.64 | 8.26 | 0 | 02-haru +20 |
| noaa | High | ISO | 143.90 | 116.99 | 8.22 | 0 | 16-summoner +36 |
| noaa | High | OTS | 143.74 | 113.39 | 8.21 | 0 | 01-shipwreck +40 |
| ss | Low | ISO | 143.44 | 76.93 | 9.26 | 0 | 02-haru +3 |
| ss | Low | OTS | 143.58 | 109.76 | 8.38 | 0 | 07-terraces +8 |
| ss | Medium | ISO | 115.37 | 31.45 | 23.85 | 8 | 08-sea-gate +34 |
| ss | Medium | OTS | 128.10 | 30.93 | 19.91 | 3 | 07-terraces +28 |
| ss | High | ISO | 94.19 | 22.02 | 28.86 | 2 | 07-terraces +37 |
| ss | High | OTS | 106.06 | 27.05 | 25.01 | 1 | 07-terraces +36 |
| edge | Low | ISO | 143.73 | 120.35 | 8.18 | 0 | 02-haru +0 |
| edge | Low | OTS | 143.62 | 120.19 | 7.99 | 0 | 07-terraces +0 |
| edge | Medium | ISO | 141.53 | 44.89 | 10.43 | 1 | 08-sea-gate +34 |
| edge | Medium | OTS | 141.98 | 43.82 | 8.84 | 1 | 07-terraces +28 |
| edge | High | ISO | 108.53 | 20.75 | 25.91 | 1 | 08-sea-gate +36 |
| edge | High | OTS | 117.17 | 32.17 | 22.59 | 0 | 07-terraces +36 |
| unprimed | Low | ISO | 141.16 | 14.19 | 10.89 | 1 | 07-terraces +42 |
| unprimed | Low | OTS | 143.54 | 76.78 | 8.59 | 0 | 06-stones +38 |
| unprimed | Medium | ISO | 140.57 | 44.14 | 16.26 | 1 | 16-summoner +11 |
| unprimed | Medium | OTS | 138.82 | 26.66 | 13.29 | 1 | 07-terraces +28 |
| unprimed | High | ISO | 140.16 | 16.39 | 9.27 | 1 | 08-sea-gate +22 |
| unprimed | High | OTS | 138.26 | 41.42 | 13.14 | 0 | 07-terraces +36 |
| primed | Low | ISO | 143.62 | 99.26 | 8.52 | 0 | 06-stones +35 |
| primed | Low | OTS | 143.39 | 57.30 | 10.04 | 1 | 16-summoner +3 |
| primed | Medium | ISO | 138.40 | 45.65 | 10.87 | 0 | 08-sea-gate +40 |
| primed | Medium | OTS | 142.99 | 45.36 | 8.59 | 0 | 07-terraces +34 |
| primed | High | ISO | 143.59 | 83.79 | 9.16 | 0 | 06-stones +9 |
| primed | High | OTS | 140.60 | 43.34 | 9.76 | 0 | 07-terraces +42 |
| haze | Low | ISO | 143.53 | 104.46 | 8.32 | 0 | 07-terraces +16 |
| haze | Low | OTS | 136.86 | 19.44 | 15.42 | 4 | 04-pine-shore +10 |
| haze | Medium | ISO | 140.72 | 43.01 | 12.10 | 2 | 01-shipwreck +8 |
| haze | Medium | OTS | 141.81 | 43.73 | 10.35 | 1 | 07-terraces +34 |
| haze | High | ISO | 139.92 | 42.34 | 10.34 | 0 | 16-summoner +42 |
| haze | High | OTS | 138.22 | 22.59 | 11.97 | 1 | 07-terraces +13 |

pass1 uses aggressive actor LOD. fixed uses 0.27 and original AA. sync adds a forced render sync. noaa removes MSAA for attribution only. ss uses 1.25× / 1.5× linear resolution. edge uses native / 1.125× with the four-tap filter. Each experiment has a raw CSV. The fx trial produced a compatibility warning and was excluded from the comparisons.



