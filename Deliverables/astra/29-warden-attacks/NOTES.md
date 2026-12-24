# 29 · Bell Warden attacks and Sea-Gate arena

Draft for Claude. Copies only. No gameplay, collision code in the game, live configs or original deliverables were changed. The brief fixes the model at 2.40 m and the red warning radius at 4.42 m. The move table in `Deliverables/design/boss-1/design.md` supplies the actual timings, including full recoveries. Its older model size, 12 m platform and shorter rough clip estimates are superseded here.

## Review on Lior’s PC

- [Warden.gif](Warden.gif) plays all three attacks from the Godot preview. The ruler uses source frames. The reel samples every third frame, with a short hold between shots. Use the scene to inspect individual frames.
- [Cave/Walk-Living-Cave.bat](Cave/Walk-Living-Cave.bat) runs the independent copy of 19. Press **7** for the arena. **F1** Twin Toll Reap, **F2** Sea-Gate Lunge, **F3** Echoing Toll, **B** Bell Slam. Use WASD and Shift to move, Z to zoom, Tab for waves, T to tour. Walk toward the south seal before F2 to see the entire charge.
- [Nave/Play.bat](Nave/Play.bat) runs the crowded test based on 24-spiral-pacing/Nave. **J** freezes the highest primitive count at F60. Space resumes. **F1/F2/F3/B** choose the attack, **Q/W** choose Guardian’s Roar or Blade Spiral. S toggles quarter speed, arrows step, R replays, P switches framing, Z switches zoom and H toggles the stand-in HUD. Esc closes either preview. Run one at a time. Both use the shared Godot wrapper and a 144 FPS cap.
- [Arena overview](Cave/shots/platform.png) · [Reap 1](Cave/shots/twin_reap51.png) · [Reap 2](Cave/shots/twin_reap84.png) · [Lunge](Cave/shots/lunge_charge73.png) · [First Toll](Cave/shots/bell_toll57.png) · [West Bell](Cave/shots/bell_toll135.png) · [Peak test](Nave/shots/peak.png). Close views without warnings are in Cave/shots/detail*. Nave/shots includes all eight pairings.

## Art handoff

[Bell-Warden-29.zip](Bell-Warden-29.zip) contains the importable art, manifest, these notes and measurements. Launchers, project copies, stills and GIF stay in the full 29 folder. [manifest.csv](manifest.csv) lists the five payload files, source, sizes, SHA-256 and clip lengths.

**Preferred import.** Use the four files under `assets/characters/boss_bell_warden/` including both Godot sidecars. This targets the boss-specific folder. Pack 28 called the same actor `boss_dungeon_1`. Resolve the active path in the integration branch and preserve existing resource UIDs when replacing a registered asset. Do not register two Wardens. Preserve the pack 28 facing correction for local +Z and scale 1.0. Keep the 120 Hz animation import setting for the fast foot contacts. The already embedded Pigment texture and extracted PNG represent one 512 × 512 material.

- The Godot 4.8 model report passes at 7,215 triangles, 5,793 imported vertices, one surface/material, 24 bones and ten clips. The copy’s report uses the ordinary monster category. All reported models passed.
- Same mesh, skin, rest skeleton, original binary buffer prefix, material and texture as 28. Seven retained animations have matching channel and sampler data. To stay at ten, **map hit → hurt, swipe_attack → attack and red_slam → bell_slam**. These were identical alias pairs in 28. Check direct string lookups in the stress harness too. Bind the dedicated Reap in place of swipe_alt. The new actions are nonlooping.
- **Alternative** for the same rig only. [optional/warden_attacks.res](optional/warden_attacks.res) is a Godot 4.8 AnimationLibrary containing only the three additions. Merge just those into a compatible library after consolidating duplicates. Choose one import route. Loading both adds duplicate actions. All 66 track targets resolved against the exported skeleton. Playback returned to idle after all three attacks and the old Slam still started.
- No controller, damage, VFX dependencies or root displacement are required to import the clips. The previews demonstrate visual cues and travel. Claude owns event dispatch, blocking, health, phase gating, movement stops, AI, collision and live integration checks.

## Motion and event sheet

Zero-based frames at 60 fps, seconds authoritative. Keep fractional boundaries in seconds. Detect elapsed-time crossings even at uneven frame rates. All three attacks are violet and blockable.

| Action and clip | Preparation | Contact events | Recovery and end | Cooldown |
|---|---|---|---|---|
| Twin Toll Reap · twin_reap | Raise both cuffs for 0.85 s | L→R F51 / 0.85 s, wider R→L F84 / 1.40 s | 1.15 s after beat two, end F153 / 2.55 s | 5 s |
| Sea-Gate Lunge · lunge_charge | Load low, lock lane F36 / 0.60 s, push off F54 / 0.90 s | One swept contact F54–73.2 / 0.90–1.22 s. At full travel the stop is F73.2 | 1.00 s, end F133.2 / 2.22 s | 6.5 s |
| Echoing Toll · bell_toll | Draw the right cuff in for 0.95 s | Chest strike F57 / 0.95 s, remote response F135 / 2.25 s | 0.85 s after the echo, end F186 / 3.10 s | 11 s |

**Reach measurements.** Godot sampled deformed hand vertices in the 2.40 m rig’s local frame at 120 Hz including endpoints and the exact 1.22 s stop. Forward is maximum +Z from the moving root, radial is horizontal distance. The cuffs and feet use rigid weights. The torso has separate blended weights. See [motion.csv](evidence/motion.csv) for all 949 samples, including 307 Reap, 269 Lunge and 373 Toll. Minimum shoe heights were +0.27, +0.98 and +0.73 mm respectively. The reach of the magic and the damage zones is set by design.

| Beat | Measured forward / radial | Actor movement and gameplay reach |
|---|---|---|
| Reap F51, left | 1.133 / 1.135 m | Advance 0.90 m over F42–51. Sector 2.10 m, 150°. Furthest forward cuff 2.033 m from the start. |
| Reap F84, right | 1.123 / 1.124 m | Advance another 1.10 m over F74–84. Sector 2.30 m, 190°. Cuff 3.123 m from start if unobstructed. |
| Lunge F73.2, right | 1.073 / 1.131 m | 3.80 m over 0.32 s. Left projects 1.010 m. Right projects 4.873 m from the start at full travel. Cap the gameplay lane at 4.20 × 1.40 m. |
| Toll F57, right | 0.799 / 0.800 m | Stationary. Chest drives a 2.80 m wave around the current boss position. |
| Toll F135, left | 0.684 / 0.898 m | Stationary. Release cue only. Second 2.20 m wave originates at WestBell (−4.8, 0, −1), 1.30 s after the first. |

**Integration details.** All skeletal clips stay in place horizontally. Apply travel once on the actor. The Reap movement intervals are preview choices within the design beats. Sweep against the hero and solids, clamp travel and resolve the Lunge once at first valid contact. The preview uses an initial target snapshot and 0.90 m center spacing, with the full-travel accent on F73.2. In game, move that accent to early contact when stopped. Lock the lane 0.30 s before release, use Lunge beyond 3.5 m and allow Reap at ≤75% HP. Unlock Toll at 45%. Keep the phase-change call harmless and separate Toll and Slam by at least 2.5 s. Red Slam remains F72 / 1.20 s with a 0.12 s hold and 1.20 s recovery.


## Enlarged arena

[Cave/TideCave.scn](Cave/TideCave.scn) is the rebuilt scenic and collision copy. Cave/Living.tscn hosts the walk preview. Rebuilt the floor, rim, wet rock, channels, reflections, baked shading, lights and gate around a **16 × 16 m** platform centered at (0, 0, −2). The old south approach and boss start (0, 0, −1.8) stay fixed. Expanded sideways and north. NorthTorii is at Z −9.8, exit Z −12.5. The bell frame sits outside the new west edge. The original WestBell inlay remains the nonblocking echo source. See [anchors](Cave/anchors.csv).

| From the spawn | Distance | Clear beyond 4.42 m |
|---|---:|---:|
| Previous 12 m platform, north floor edge | 4.20 m | −0.22 m |
| New south seal, counted as closed | 7.740 m | **3.320 m** |
| Nearest solid boundary, Rim_60 | 7.958 m | 3.538 m |
| Nearest sampled decorative triangle edge above 5 cm | 8.142 m | 3.722 m |

The seal is the conservative limit. The 8.84 m diameter warning leaves 0.82 m more space than requested there. This guarantee applies at spawn. A mobile Warden can approach a wall, so recheck red attack placement during gameplay integration. The walkthrough leaves the seal traversable. [Traversal](evidence/traverse.txt) covered the 164.90 m path through seven rooms at walk and run with Shiori, both wave groups and all 36 idle placements. Zero failures.

## Performance

Godot 4.8 stable, GL Compatibility, Intel UHD Graphics, 1920 × 1080. Values are **maximum draw calls / maximum primitives** for each sample set. Those maxima can occur on different frames. The 26 draw limit applies to scenery. The full view limit is 120,000 primitives. These are renderer counters, not frame-rate estimates.

| Sample | Gameplay zoom 9.400 | Closer zoom 8.272 |
|---|---:|---:|
| Sea-Gate scenery only | 16 / 41,352 | 14 / 36,954 |
| Sea-Gate with actors and Slam warning | 23 / 66,631 | 20 / 62,231 |
| Sea-Gate four attack sequences | 22 / 60,357 | 22 / 60,357 |
| Bell-Keeper’s Nave scenery only | 20 / 30,824 | 20 / 30,824 |
| Reap × Guardian’s Roar | 49 / 99,638 | 49 / 97,920 |
| Reap × Blade Spiral | 49 / 96,607 | 49 / 94,871 |
| Lunge × Guardian’s Roar | 49 / 99,332 | 49 / 97,614 |
| Lunge × Blade Spiral | 49 / 96,301 | 49 / 94,577 |
| Toll × Guardian’s Roar | 49 / 100,116 | 49 / 98,398 |
| Toll × Blade Spiral | 49 / 97,085 | 49 / 95,349 |
| Slam × Guardian’s Roar, control | 50 / 99,794 | 50 / 98,076 |
| Slam × Blade Spiral, control | 50 / 96,763 | 50 / 95,027 |

[Sea-Gate samples](Cave/results/arena.csv) cover a 17 × 17 camera grid per zoom with scenery alone and actors plus warning, then all four sequences at fixed combat framing. [Nave samples](Nave/results/pairs.csv) cover 348 positions per zoom per pairing near overlap, followed by full frame sweeps at the crowded center and highest sampled position for each pairing. Seven enemies plus Warden, hero, Shiori, effects, stand-in HUD and numbers. The stress room uses a translated echo marker. This is a visual stress scenario without combat simulation.

[Peak replay](evidence/peak.txt) independently reproduced **48 draws and 100,116 primitives** at (−2, 0, 27), zoom 9.4, Toll F60 with Roar. This is 322 primitives above Slam with Roar, with **19,884 primitives spare**. No new LOD was required.

## Reproduction files

- source/animate.py builds from the untouched pack 28 GLB. source/enlarge.py and source/wire.py record one-time copy construction and substitutions. Do not reapply them to the finished scenes.
- Cave/source contains the copied generators and the arena, traversal, measure, verify and reel checks. Nave/source/test29.gd measures the matrix. Nave/source/peak.gd checks J. Use each project's Run.ps1 wrapper for Godot.
- source/reel.py assembles the captured frames. source/package.py checks the model and alias equivalence against 28, writes the manifest and verifies the ZIP byte for byte. The game team should rerun its integration checks after binding the gameplay events.

