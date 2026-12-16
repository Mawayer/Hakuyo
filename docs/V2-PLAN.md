> [ARCHIVED: merged in PR #29; the current notes are in `docs/V2-HANDOFF.md`. The V2-Hakuyo checkout and `build\Hakuyo-V2.exe` named below no longer exist.]

> Historical record. The Crossing and `--autotest` described here were removed in December 2026 (DECISIONS.md D108).

# Hakuyō V2 • First Light
## Resume here
Work in the separate V2-Hakuyo checkout on codex/hakuyo-revision, based on Mawayer/Hakuyo main. Leave ChibiValley, master and the original settings alone. Lior authorized a fresh branch, independent creative revisions and a first playtest when ready. Only Lior merges. No paid generation, private uploads to asset services or work on other agents’ files. Preserve the old arena as a test lab and make V2 reversible.

## First playable milestone — The Unwritten Crossing
Prove the revision at gameplay distance in one repeatable combat encounter before building the island. Use the actual Ward, masked cultist, rig, melee controller, camera and lore. The trial takes place outside story progression so testing abilities early cannot grant a premature story Leaf. Aim for a 1–2 minute loop with a memorable ending.

1. Inspect fresh main, run baseline tests, check sword poses, input, animation events, enemy windup and performance. Record discrepancies with the design instead of silently replacing decided values.
2. Give the player an authored dusk scene with a legible floor, atmospheric edges, warm lanterns and a visual change when memory returns. Separate the debug HUD from a compact playable interface. Isolate saves.
3. Make movement and strikes read from the fixed camera. Revise a specific attack animation, synchronize contact and recovery, and bring one skill to life. Start with Crescent as a deliberate answer to an enemy opening. Give the enemy distinct cues and a reason to move. Check remaining skills against the actual implementation.
4. Connect a short playable challenge to Haru’s ledger. Show erased writing becoming readable in the world. Keep controls, objectives and warnings readable throughout. Include restart and a clean way to compare the existing arena.
5. Test the playable loop, failure and retry, skills, and existing regression suite. Capture normal zoom. Check 1080p Godot 4.8 Compatibility on Intel UHD, 60 FPS target, 150 calls and 150k triangles ceiling. Deliver a local Windows playtest with honest measurements and remaining risks. Commit and back up work to the dedicated branch. No merge.

## After the first playtest
- Compare the opening, input response, timing, readability and GPU cost to the baseline with Lior. Revisit footwork, fists, blocking, dodge, counter, enemy reactions and camera on that evidence.
- Build a small Haru’s Landing and Pine Shore sequence. Keep the aunt’s embroidery, the ledger, the fine, the Ward’s fists-first progression, the sword at quest two and the first readable Leaf after Tide Cave. Check docs/Hakuyo-game-design.md and the latest decisions before changing canon.
- Iterate on Dash, Whirlwind, Ground Slam, Aggro Call and Burst as distinct skills. Gate packs, NPCs and boss work on model budget tests. Follow with Shiori, Tide Cave and the Bell Warden. Keep simulation decisions separate from presentation for future multiplayer. No networking in this milestone.
- Review in small steps and preserve the ability to launch the old build. Never treat ideas below the first milestone as implemented.

## Progress log
- Plan recorded before work. Check the latest commits and working tree on resume. The most recent status below supersedes this entry.
- First working encounter on codex/hakuyo-revision. Base 01dce2e passed 250 tests before revisions. Godot 4.8 imports the plate, score, rig and new 11-key Crescent clip. Initial automated hero reached HOME collecting 3 seals in 38.2 simulation seconds at fixed 60 FPS. First captures in build/ are local only. Next up: response after blocking, final pacing, tests and exported release. Check the latest status below.

## Checkpoint 1 • ready for Lior's playtest
The Unwritten Crossing is now the default. This is an isolated, speculative Ward trial with three echoes, one at a time. Haru’s dialogue and the closing ledger clue are proposals. The broader story, MMO networking, new maps, and the remaining skills are still future work. Preserve the gameplay camera and review the duel with Lior before committing to more scenes.

- Q launches Crescent after a new 11-pose windup. A pre-release roll cancels it at no mana cost. E uses a new seven-pose Shield Counter after a guard. The shield response, stagger, unblockable toll, three-seal recovery, nameboard, animated water, warmer dawn, portraits and synthesized music now work together. The existing three-cut chain and roll supply the basic moves.
- Local Windows launch and controls are in PLAYTEST.txt. Double-click build/Hakuyo-V2.exe. The EXE and PCK must stay together. Use run_game.bat for current source or run_game.bat -- --classic to compare the arena. First Light uses an independent Godot user directory. Nothing needs to be installed to play the Windows package.
- On a fresh checkout, use the Godot 4.8 stable console binary for the commands below. Create build/ with an empty .gdignore file. Put the official 4.8 x86_64 release template at build/windows_release_x86_64.exe. Binaries, captures and logs stay local. Regenerate assets/characters/hero/moves.res only after pose edits, using run_game.bat -- --bake-moves --verify.

```text
godot --headless --path . --import
godot --headless --path . --export-release Windows build/Hakuyo-V2.exe
godot --path . --resolution 1920x1080 --position 0,0 --borderless -- --autotest
godot --headless --path . --fixed-fps 60 -- --probe-trial
build\Hakuyo-V2.exe --resolution 1920x1080 --borderless --disable-vsync --fixed-fps 60 -- --autopilot --trial-check --album
build\Hakuyo-V2.exe --resolution 1920x1080 --borderless --disable-vsync -- --benchmark --low-only
```

### Validation and handoff
- The base and revised classic arena passed 250 checks. A first windowed run had five mouse-warp misses and a legacy mana check failure. The 1080p borderless run passed after isolating the trial reserve. The twelve new input and restart checks include virtual and physical equipment, physical Q, E, Space and R, no-cost cancel, loss and recovery.
- Normal-zoom album captured during automated release play. No god mode in --trial-check. A representative fixed-step clear took 50.7 simulation seconds with seven Crescent hits, three counters, nine rolls and 75 HP at the end. Wall time for a new human player is unmeasured. The album and 18-second Godot movie are under build/. The movie capture logged WAV playback cleanup warnings at forced exit. The encoded H.264/AAC clip decoded successfully.
- Live Windows check via desktop controls confirmed mouse aim, attack, enemy pursuit, damage, occlusion fade and the defeat prompt. Keyboard injection through the Windows tool proved unreliable. Confirm physical play on Lior's keyboard, especially counter timing and diagonal rolls. The full win and restart were automated. Judge text, timing and the readability of close hits during the next playtest. The drawn floor depends on this fixed camera. Avoid opening zoom until the geometry and plate can stay registered.
- The last 30-second 1920×1080 native Low release run on i3-1115G4, 8 GB system RAM, Intel UHD 32.0.101.7092, Compatibility, VSync off, 3 s warmup, autopilot with god mode averaged 82.8 FPS, 1% low 27.6 FPS, worst frame 68.3 ms, 126 calls and 23,027 reported primitives peak. The previous run averaged 79.9 with 27.6 FPS lows. A prior build gave 173.7 and 107.8. The slowest one percent uses the reciprocal of the mean slow frame duration. Performance varies markedly. Check background load, frame pacing and CPU time before adding any scene complexity. The average clears 60 but sustained smoothness is unresolved.
- Next session starts here. Inspect git status and the agent notes. Use the playtest feedback before spending time on more abilities or story locations. Rerun the performance test and plan a frame-time profile if the 1% low remains under 60. Keep main and ChibiValley untouched.
