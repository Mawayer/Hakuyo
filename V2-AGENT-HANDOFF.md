# Hakuyō V2 agent handoff

## Start here

The playable revision lives in this folder on `codex/hakuyo-revision`. It is based on upstream `01dce2e`. The branch is pushed to Mawayer/Hakuyo. The latest change is `c85744f`. The current tree was clean when this guide was written. The existing checkpoint is The Unwritten Crossing. Start the Windows playtest at `build/Hakuyo-V2.exe`. Read `PLAYTEST.txt` for player controls and `V2-PLAN.md` for the milestone boundaries and next priorities.

The source project is Godot 4.8, GL Compatibility. The exported PCK sits beside the EXE. Run `run_game.bat` for the editor version. Pass `-- --classic` to open the existing arena. `export_presets.cfg` exports an external Windows package. It references the official release template at `build/windows_release_x86_64.exe`, which is a local build dependency, not committed.

## Project and safety boundaries

The user supplied `V2-Hakuyo` as the writable location and authorized an independent branch. Work here. Do not modify the source project at `C:\AI PROJECTS 2027\ChibiValley`. Do not check out, commit, stash, clean, or push in that project. Keep changes on `codex/hakuyo-revision` unless the user redirects the work. The user retains merge decisions. Read the repository `AGENTS.md` and live shared coordination notes in `C:\AI PROJECTS 2027\Hakuyo-wt\agent-notes\AGENT_NOTES.md` before touching files. Several coding agents work elsewhere in that repository. Avoid their worktrees. Do not upload private assets to a generation service or incur paid credits without direction.

This V2 slice uses existing project models and portraits. New crossing art is text-prompt generated and required no private upload. Synthesized music is local. Source provenance is recorded in `assets/SOURCES.md`. The presentation and the added Haru dialogue are a proposed playable interpretation. Treat the checkpoint as a creative trial, and check the current design docs and decisions before adopting trial dialogue into canon.

## Changes by sequence

1. Inspected the latest main and the design and performance constraints. Verified base commit `01dce2e` and ran the existing 250-check suite before changing code. Preserved the arena as a launchable reference via `--classic` and other legacy QA flags.
2. Created this isolated V2 branch. Recorded the scope, guardrails, and staged follow-up plan in `V2-PLAN.md` before implementation. Initial commits `c1e5adc` and `8ec261f` preserve the early plan and playable milestone history.
3. Added the single-room trial in `scripts/crossing/crossing.gd` and its hand-drawn interface in `scripts/crossing/ledger.gd`. The game starts in an authored lantern court, then faces three single-file enemy rounds, ring-out bell warnings, three return seals and a final ledger memory. The opening, HUD, failure prompt and ending remain in the same frame. The nameboard fills in between rounds.
4. Created `assets/environment/crossing.png` and `shaders/crossing.gdshader` for the painted water-side room. `shaders/seal.gdshader` renders a pulsing warning and the gold memory seal. `shaders/toon.gdshader` and `shaders/outline.gdshader` receive screen-door fade parameters. `scripts/actors/character_visual.gd` applies the fade when the enemy overlaps the Ward in the camera view. The plate is authored to this fixed camera framing. Zooming or panning out of the composition needs additional scene work.
5. Used the existing Ward and monster. Updated `config/hero_moves.cfg` with the new 11-pose Crescent and seven-pose counter animation definitions. Rebuilt `assets/characters/hero/moves.res` with the existing pose baker and verification command. `config/assets.cfg` wires the moves resource. `scripts/actors/hero.gd` handles the trial reserve, Crescent windup/cancel/release, timing, counter window, new counter motion and hit response. `scripts/actors/monster.gd` handles the fight's tells, return and stun presentation. `scripts/core/fx.gd` adds the complete flying Crescent ribbon and ends its visual at contact. `shaders/slash_arc.gdshader` renders that complete projectile while it travels.
6. Preserved regular campaign mana behavior by limiting the new reserve to `Game.crossing`. Regular arena, gear and animation testing still use the existing main scene. The first 1920x1080 autotest uncovered five initial mouse-warp misses and a legacy mana assumption. Fixed the window size and scoped the trial reserve, then reran the suite. All 250 checks passed.
7. Updated `scripts/core/controls.gd` for real scan-code bindings plus a fallback for virtual-only key input. Added `tools/crossing_checks.gd`. Invoke it with `-- --probe-trial`. Its 12 checks cover the opening state, equipment open/close with physical and virtual input, an invalid counter, physical Crescent, canceling without mana cost, loss, retry, and reset gear and health. The final verbose run passed all 12. The live Windows automation did not consistently deliver game keys, so this test keeps both event paths covered.
8. Revised `scripts/crossing/ledger.gd` with objective, HP/guard/MP, timing, warnings, counter ready and cooldown, gold seals, ledger dialogue and footer controls. Added audio pooling cleanup to `scripts/core/sfx.gd`. Local procedural score and ferry bell generation are in `tools/ferry_audio.gd`.
9. Updated `scripts/core/game.gd` so legacy QA flags select the legacy arena and added the probe launch point. `scripts/core/benchmark.gd` now supports the automated trial, release benchmark, trial validation, timing reports, and peak renderer counters. Set `--trial-check` to run a non-god-mode clear and exit with success only after all three seals, counters, rolls, Crescent contacts and bells have registered.
10. Added `export_presets.cfg`, `PLAYTEST.txt`, generated movie and captures, standalone Windows files and archive. The executable and ZIP are local ignored build outputs. Export includes `config/*.cfg` because the gameplay dynamically loads configs. Export excludes original-source references and unrelated models. Read `assets/SOURCES.md` for art provenance.

## Relevant files

| Path | Responsibility |
|---|---|
| `V2-PLAN.md` | Durable milestone plan, progress, interpretation, tests and next step |
| `PLAYTEST.txt` | Launch and in-game controls |
| `scripts/crossing/crossing.gd` | Room, stages, wave damage, warning, seals, story text and audio |
| `scripts/crossing/ledger.gd` | Fixed-grid playable HUD and environment captions |
| `scripts/actors/hero.gd` | Abilities, input, animations, trial-only mana and hit responses |
| `scripts/actors/monster.gd` | Enemy behavior and reactions |
| `scripts/actors/character_visual.gd` | Animated character presentation and overlap fade |
| `config/hero_moves.cfg` | Authored animation/event metadata |
| `assets/characters/hero/moves.res` | Baked animation resource |
| `shaders/crossing.gdshader`, `shaders/seal.gdshader`, `shaders/slash_arc.gdshader` | Court, warning and projectile visuals |
| `scripts/core/controls.gd` | Physical and virtual key action registration |
| `scripts/core/fx.gd`, `scripts/core/sfx.gd`, `tools/ferry_audio.gd` | Combat visuals, sound playback and original music |
| `scripts/core/benchmark.gd`, `tools/crossing_checks.gd` | Automated trial, performance metrics and recovery verification |
| `scripts/core/game.gd` | Project setup, quality selection and launch routing |
| `export_presets.cfg` | External Godot Windows release export |
| `assets/SOURCES.md` | Source provenance |
| `build/` | Ignored executables, captures, logs, video and measurement outputs |

## Repeatable commands

Use Godot 4.8 stable. On this workstation its console executable was `C:\Users\lioro\OneDrive\Desktop\Godot_v4.8-stable\Godot_v4.8-stable_win64_console.exe`. On other machines put Godot on PATH. This repo's original `run_game.bat` also hardcodes the user's Godot path, so update only the V2 copy if needed. `build/.gdignore` keeps release outputs from affecting the editor import. Copy the official release export template to the path above on a fresh machine.

`godot --headless --path . --import`

`godot --headless --path . --export-release Windows build/Hakuyo-V2.exe`

`godot --path . --resolution 1920x1080 --position 0,0 --borderless -- --autotest`

`godot --headless --path . --fixed-fps 60 -- --probe-trial`

`build/Hakuyo-V2.exe --resolution 1920x1080 --borderless --disable-vsync --fixed-fps 60 -- --autopilot --trial-check --album`

`build/Hakuyo-V2.exe --resolution 1920x1080 --borderless --disable-vsync -- --benchmark --low-only`

The benchmark writes `benchmark_last.txt` alongside the executable. The player-facing launch and control steps are in `PLAYTEST.txt`. The original game can be opened via `run_game.bat -- --classic`.

## Results and caveats

- The post-change classic arena passed 250 of 250 existing Godot regression checks at 1920x1080. An early 1280x720 run produced aim failures because the autotest screen-coordinate mapping assumed 1080p. Retest at 1920x1080 when validating this project.
- Twelve additional headless checks passed. The scripted loss and retry path works. The release automated clear completed in about 51 simulation seconds with 7 Crescent hits, 3 counters, 9 rolls, 75 HP. That is test-agent timing, not a human measured play duration.
- Normal-zoom screenshots `01-opening.png` through `06-ledger.png` are under `build/`. An 18-second 1600x900 / 30fps MP4 was encoded as `build/First-Light.mp4`, which decoded successfully. Forced movie-capture shutdown reported WAV playback cleanup warnings. A normal interactive release window closed without log errors.
- The last repeated 30-second native-1080p Low Compatibility release benchmark on i3-1115G4 / Intel UHD / 32.0.101.7092, 8 GB system RAM, VSync off, god-mode autopilot, 3-second warm-up averaged 82.8 FPS, with 27.6 FPS 1% low, a 68.3 ms worst frame, 126 draw calls and 23,027 triangles at peak. A preceding run gave 79.9 / 27.6 FPS. An earlier build measured 173.7 / 107.8. Performance varied with the machine's background load. Average rate meets 60. The low-percentile result shows frame pacing remains a real issue. Benchmark records in ignored `build/benchmark-final-1.txt` and `build/benchmark_last.txt`.
- Manual window checks confirmed mouse aim, opening hit, enemy approach and pursuit, damage, screen-door occlusion, and the defeat prompt. Desktop key injection was inconsistent. Physical key actions and virtual-key fallbacks passed the in-engine probe. A manual human full clear is still outstanding.

## Pick up the work

Check git status, current branch, recent commits, live agent notes and design docs. Show this checkpoint to the user. Discuss combat readability, close-range overlap, counter timing and measured stutter before expanding scope. The counter opportunity may be short. The background processor load varied during the tests, so profile frame time and compare runs before optimizing. Keep camera and plate aligned. If camera zoom becomes a priority, add a proper world surface instead of reusing the camera-baked artwork. The trial prose and end clue are proposals. Confirm them against current game decisions before moving them into the campaign. Future milestones in `V2-PLAN.md` include Haru’s Landing, Pine Shore, remaining attacks, NPCs and bosses. Networking was intentionally outside the trial.
