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
- Iterate on Dash, Whirlwind, Shield Counter, Ground Slam, Aggro Call and Burst as distinct skills. Gate packs, NPCs and boss work on model budget tests. Follow with Shiori, Tide Cave and the Bell Warden. Keep simulation decisions separate from presentation for future multiplayer. No networking in this milestone.
- Review in small steps and preserve the ability to launch the old build. Never treat ideas below the first milestone as implemented.

## Progress log
- Plan recorded before work. Check the latest commits and working tree on resume. The most recent status below supersedes this entry.
- First working encounter on codex/hakuyo-revision. Base 01dce2e passed 250 tests before revisions. Godot 4.8 imports the plate, score, rig and new 11-key Crescent clip. Initial automated hero reached HOME collecting 3 seals in 38.2 simulation seconds at fixed 60 FPS. First captures in build/ are local only. Next up: response after blocking, final pacing, tests and exported release. Check the latest status below.
