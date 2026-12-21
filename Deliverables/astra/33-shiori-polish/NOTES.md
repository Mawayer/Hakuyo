# Shiori · art handoff 33

Only the numbered draft folder has changed. The preview uses a separate copy of Astra 29’s crowded Nave and the shrine maiden GLB from GitHub main, blob 1e7118cbadb48ce8a189a30942dcf9454b57abf2. Its four clips and Armature/Skeleton3D paths differ from the older six-clip stand-in. The first test used the old asset and lacked room and HUD lookup data. Discard that run. The final capture uses the current rig and the copied room and font data.

## Files and playback

Copy **drop/polish/** as **res://polish/** in an integration worktree. Keep shader UID sidecars. The scenes, shaders and AnimationLibrary are reusable art resources. The preview driver, copied project, original model and measurement scripts stay outside the game. No other files need to replace existing game assets.

- [Leaves](media/Leaves.avi) shows Tide Mend followed by Emergency Mend. [GIF](media/Leaves.gif)
- [Spirit](media/Spirit.avi) shows the outward drift, fade, absence and return. The timer skips from roughly 10 s remaining to 1 s for review. [GIF](media/Spirit.gif)
- [Speech](media/Speech.avi) shows Shiori moving past the camera edge and a line appearing beneath the companion frame position. [GIF](media/Speech.gif)

The recordings use 960 × 540 Motion JPEG at 20 fps, with no sound. The close camera demonstrates the art. Draw counters use full gameplay framing. To reproduce on this PC, close any earlier preview and run `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Run.ps1 --disable-vsync --max-fps 144 --quit-after 1200 -s capture33.gd` from stage. The wrapper waits for the existing team lock. From the pack root, run `python -B encoder/encode.py` after capture. No live-game AI, healing numbers, trigger logic or control code is installed by this pack.

## Hook sheet for Claude

### Heal completion

- Pool Leaves.tscn in scripts/core/fx.gd alongside heal_number. One MultiMesh surface and one unshaded Leaves.gdshader material per active emitter. No textures. Each leaf uses six triangles. Keep the per-scene local material and MultiMesh to isolate simultaneous instances.
- From scripts/actors/shiori_companion.gd, use cast_completed(kind, amount) at the end of _finish_cast (lines 465–502). Require a positive amount and valid recipient. Attach the burst at the recipient’s floor position at completion. Tide uses five leaves, Emergency eight, self five at Shiori. Cleanse is a separate status clear with no positive heal amount. Interrupted casts produce nothing. Avoid a second dispatch in Hero.heal.
- Set multimesh.visible_instance_count, set material parameter inward to 0 and play AnimationPlayer/rise once from time zero. Show the emitter for 0.78 s, then hide and recycle it. White folded blades with pale jade undersides rise up to about 1.5 m. Keep existing rings, chime and numbers.

### Spirit reaches zero

- Add Spirit.res as the AnimationLibrary named spirit on the existing model player. It contains spirit_exit (1.20 s, 72 source frames) and spirit_reform (0.50 s, 30 frames), both non-looping, 36 tracks each at 60 Hz. They use the current idle_float, glide_follow and cast_cleanse tracks with additional spine, head, arm and leg motion. They have no arena-specific horizontal root travel.
- In _enter_dispersed (around 562), keep the immediate threat reset, untargetability, casting interruption and 12 s timer. Replace the instant visual dissolve with the exit clip and suspend locomotion/bob writes in _update_visual while this clip owns the pose. Keep the gameplay body fixed. Use a visual pivot and a clear point toward the fight edge. The preview travels 2.30 m outward. In game clamp that path against room boundaries and solid cover.
- For elapsed time t, let u be t / 1.2 clamped to 0–1. Use smoothstep(0.04, 0.92, u) for travel, with an additional 0.37 m × sin(πu) crest. Ease opacity from 1 to 0 from 0.67 to 1.20 s. Fade the blob early. At 0.53 s release six leaves from the retreating visual. Hide at 1.20 s. The preview’s SpiritFade.gdshader takes pigment and opacity. For the live toon shader route the equivalent inverse opacity through set_dissolve to preserve game shading.
- _tick_dispersed (583) remains the only countdown. _finish_reform (601) resets the visual pivot at the legal follow anchor, switches to spirit_reform, restores opacity over 0.37 s and plays six leaves with inward=1 and animation return. Restore the shadow. Immediately cancel any outgoing tween on room clear, including during the first second. Reform starts at 12.0 s or room clear and never delays healing or targeting. Yield to any new cast. Both leaf directions use the same scene.

### Off-camera speech

- Place Bark.tscn under the HUD root alongside _shiori_frame (scripts/ui/hud.gd around 102). Hide initially. Position (28, 220) is eight pixels below the 248 × 46 companion frame. Keep its jade speaker name, 14/16 px theme sizes, mouse-ignore and dedicated line slot. Resize or wrap to available viewport width on small displays.
- In _update_shiori_hud (393), bind bark_posted(line) from the current companion and disconnect stale references on room transitions. say() at 642 already picks, rate-limits and emits text. Reuse that line and timer. Never trigger a second say(). Set Line.text to the supplied line. Project the overhead label anchor using the active camera and check behind-camera before viewport containment with a 30 px safe margin. Only show the panel while the projected anchor is outside and the speaker is active. Suppress it with F3, hidden HUD or a removed companion.
- Maintain a single speech slot. On return on screen, route any remaining lifetime back to the overhead label. No timer reset. Replace older text on a new accepted line, expire at 3.2 s and fade over the last 0.28 s. The long boss warning from BARKS wraps to two lines in the tested layout. The preview demonstrates presentation with the same line and a scripted camera crossing.

## Measured costs

Godot 4.8 stable, Compatibility renderer on Intel UHD, 1920 × 1080, camera size 9.4. Reused the Bell-Keeper's Nave worst-view location (−2, 0, 27), seven monsters, updated Shiori, Warden, hero, stand-in HUD and damage numbers. Held Guardian's Roar overlapping Echoing Toll at F60. Each isolated effect and the deliberately simultaneous stress case were sampled at 31 points over one second. The stress case forces the fallback on while Shiori is visible and overlaps a heal with dispersal to bound costs. This cannot happen through her normal casting rules.

| Test | Total draws | Total primitives | Additional visible particles | Increment |
|---|---:|---:|---:|---|
| Current-model baseline | 48 | 103,060 | 0 | — |
| Largest heal | 49 | 103,108 | 8 | +1 draw, +48 primitives. Five leaves use 30 triangles |
| Exit | 48 | 103,094 | 6 | Effect alone +1 draw, +36 triangles. Hiding the shadow saves one draw and two triangles |
| Long speech | 50 | 103,506 | 0 | +2 draws, +446 primitives including text |
| Conservative overlap | 52 | 103,590 | 14 | +4 draws, +530 primitives |

The overlap leaves **16,410 primitives** below the 120,000 limit. Allow the full +1 draw and 36 triangles on return as well. Reform uses the same six leaves in reverse and was visually captured separately. These are renderer totals and a known peak reconstruction, not an all-room scan or frame-time benchmark. Compare [raw counters](qa/counters.csv) with [the crowded view](media/Nave.png).

## Checks for integration

1. On the same rig, interrupt Tide Mend before completion and verify no leaves. Then complete Tide, Emergency and self separately, with one burst each.
2. Trigger zero Spirit near an obstacle. Check immediate threat loss, no healing while absent, visible drift without crossing the wall, reform at 12 seconds and instant return when the room clears early.
3. Walk behind and back in front of the camera during a bark. Check for a single line, no timer restart and no overlay over the F3 editor.
4. Run the Shiori and gameplay checks after wiring in a worktree. Live collision, early cancellation, HUD arbitration and AI timing were outside the isolated art test.

Use the saved Leaves.tscn with its explicit identity transform buffer. An earlier headless MultiMesh export omitted that buffer even though Godot counted its submitted geometry. The restored scene was checked visually. The handoff exports are the files in drop, not the intermediate builders.
