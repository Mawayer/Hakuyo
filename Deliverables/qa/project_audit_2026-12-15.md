# Hakuyō Project Audit — 2026-12-15

**Scope:** Read-only full audit of `C:\AI PROJECTS 2027\ChibiValley` (461 non-`.git`/`.godot` files, 220.47 MB; `.godot/` adds 67.36 MB). No git commands were run; no files outside `Deliverables/` were edited.

**Autotest result (`run_game.bat -- --autotest`, 1600×900):** **288 / 288 PASS, exit code `0`**, **but with 43 Godot `ERROR` / `SCRIPT ERROR` lines** (detailed in #1 below).

---

## Priority 1 — Broken Runtime & Test Blind Spots

1. **Stale `.godot/imported/` breaks `run_crossing.bat` and `T` spawner models** — `.godot/imported/` (plus `tools/run_autotest.ps1:36`, `scripts/core/autotest.gd`)
   - *Finding:* Pulling PR #29 (`--crossing`) and PR #13 models without re-importing left 6 assets uncached (`crossing.png`, `ferry_bell.wav`, `ferry_dusk.wav`, `boss_dungeon_1.glb`, `cultist_caster.glb`, `cultist_summoner.glb`). `scripts/crossing/crossing.gd` failed to load (`SCRIPT ERROR: Parse Error` on lines 4, 337, 342), and the `T` spawner fell back to placeholder capsules. `autotest.gd` still exited `0` (288/288) because it does not fail on `ERROR`/`SCRIPT ERROR` or placeholder fallbacks, and `run_autotest.ps1` only runs `--import` when `.godot/` is absent.
   - *Fix:* Run `godot --headless --path . --import` in `ChibiValley`, have `run_autotest.ps1` also run `--probe-trial` or check for missing `.godot/imported/` entries, and fail `--autotest` if spawned models fall back to placeholders.

2. **`--crossing --album` fails to save screenshots because `build/` does not exist** — `scripts/core/game.gd:403-412`, `scripts/crossing/crossing.gd:148-149`
   - *Finding:* `crossing.gd` writes `--album` shots to `res://build/<id>.png`, but `Game.save_screenshot(path)` only calls `make_dir_recursive_absolute` when `path == ""`, so `img.save_png()` fails on a clean checkout (`README.md:33`, `docs/V2-HANDOFF.md:46`).
   - *Fix:* Call `DirAccess.make_dir_recursive_absolute(path.get_base_dir())` inside `Game.save_screenshot()` whenever `path != ""`.

3. **In-game `H` controls panel lies about classic arena controls** — `scripts/ui/controls_panel.gd:31, 44`
   - *Finding:* In the classic arena (`Game.crossing == false`), `H` lists `R` as `"Restart (after death)"` (actual binding in `scripts/core/controls.gd:16` and `hud.gd:108` is `Enter / F5`; `R` only works in Crossing) and lists `LMB (hold)` for combos (`scripts/actors/hero.gd:473` gates hold-LMB to `Game.crossing`).
   - *Fix:* Change line 44 to `["Enter / F5", "Restart (after death)"]` and show `"LMB (hold)"` only when `trial` is true (or enable hold-LMB in the arena too).

---

## Priority 2 — Repo Hygiene, `.gitignore` Gaps & Disk Bloat (No-Git Inspection)

4. **`.gitignore` gap exposes 20 QA PNGs (`2.08 MB`)** — `.gitignore:22`, `Deliverables/qa/screenshots_recheck/`
   - *Finding:* `.gitignore` ignores `screenshots/` (which covers `Deliverables/qa/screenshots/`, `2.81 MB`), but does **not** match `Deliverables/qa/screenshots_recheck/` (20 PNGs, `2.08 MB`), risking accidental commits of screenshots forbidden by `AGENTS.md`.
   - *Fix:* Add `Deliverables/qa/screenshots_recheck/` (or `screenshots*/`) to `.gitignore` and move or delete local QA captures once reviewed.

5. **Large non-runtime binaries inflate repo footprint (`~57 MB`)** — `assets/**/source/*.glb` (`11.63 MB`), `docs/qa/*.gif` (`16.80 MB`), `references/` (`28.79 MB`)
   - *Finding:* 4 raw Meshy GLBs under `assets/**/source/` (`11.63 MB`) are byte-for-byte duplicates of files in `assets/_scratch/`; 11 revision GIFs in `docs/qa/` (`16.80 MB`) and 35 concept/preview images in `references/` (`28.79 MB`) sit directly in the code tree.
   - *Fix:* Move raw `*/source/` GLBs and historical QA GIFs to external asset archive (`Hakuyo-assets`) or Git LFS, and keep only compact reference thumbnails in-repo.

6. **Missing `.gdignore` causes Godot to import non-game JPEGs and old screenshots** — `references/` (6 `.jpeg.import`), `screenshots/revision1/` (4 `.png.import`), `docs/qa/`
   - *Finding:* `references/concepts/` and `references/previews/` have `.gdignore`, but root `references/` and `screenshots/` do not — Godot generated `.import` files and `.ctex` cache entries for concept art and old screenshots.
   - *Fix:* Add empty `.gdignore` files in `references/`, `screenshots/`, `docs/`, and `AstraInbox/`, then delete the 10 stale `.import` files under `references/` and `screenshots/revision1/`.

7. **Ignored scratch/stray clutter takes `124+ MB` locally** — `assets/_scratch/` (`71 files, 122.16 MB`), `combat_screenshot.png` (+ `.import`), `benchmark_last.txt`, `qa_last.txt`, `screenshots/revision1/` (`1.25 MB`)
   - *Finding:* `assets/_scratch/` holds 7 identical copies of a `2.94 MB` hero texture, 6 identical copies of a `2.40 MB` monster texture, and 26 stale `.import` files from before `.gdignore` was added; root also has an old `combat_screenshot.png` + `.import` and run logs.
   - *Fix:* Archive or purge `assets/_scratch/` (already backed up outside the repo) and remove root `combat_screenshot.png*`, `qa_last.txt`, `benchmark_last.txt`, and `screenshots/revision1/`.

8. **Unwired assets in `assets/` (`2.78 MB`)** — `assets/environment/floor_dusk.png`, `backdrop_dusk.png`, `assets/portraits/portrait_maiden.png`
   - *Finding:* Imported into Godot but referenced by no script or scene (`config/assets.cfg:156,159` `[environment]` paths are empty; `old_haru.glb` and `shrine_maiden.glb` are also unwired until Area 1).
   - *Fix:* Keep only if scheduled for immediate Area 1 wiring; otherwise note them as parked in `assets/SOURCES.md` so future audits don't flag them as orphans.

---

## Priority 3 — Out-of-Date & Contradictory Docs / Config Comments

9. **Six self-contradictions in `README.md`** — `README.md:83, 87, 157, 270, 286, 342, 349`
   - *Finding:* L83 says `"There is no inventory screen yet (plan row 18)"` right after L76 documents the `I` screen; L87 & L342 still call punches `0.09 s` / `"quick"` (Dec 15 changed them to `0.23–0.39 s`); L87 & L157 call `sw_cut3` an `"overhead chop"` (it is a `188°` leaping cleave); L270 omits `fist_guard`, `crescent`, and `counter` from `moves.res`; L286 says the fade `"makes the Ward see-through ... in front of her"` (`crossing.gd:134` fades the *enemy*, not the Ward); L349 says `"no skills on Q/E/R"` without specifying classic arena only.
   - *Fix:* Update those 7 lines in `README.md` to match the post-PR #29 code and `config/assets.cfg`.

10. **Contradictory comments in `config/assets.cfg`** — `config/assets.cfg:11-12, 61, 149-150`
    - *Finding:* L149–150 says `"only a swipe that touches [the buckler disc] is blocked"` (false — blocking uses the `120°` frontal arc; the disc only places sparks); L11–12 references a removed `active_start` tuning field; L61 defaults `dash` to `dash_a` while `config/tuning.tres:24` overrides it with `roll`.
    - *Fix:* Correct both comments and align line 61 with `roll` (or note it is overridden by `tuning.tres`).

11. **Broken worktree link & stale index in `AntigravityInbox/README.md`** — `AntigravityInbox/README.md:3-6, 11, 40`
    - *Finding:* Line 40 points to deleted worktree `C:\AI PROJECTS 2027\Hakuyo-wt\multi-agent-setup\AGENTS.md`; line 11 warns about an old QA session's uncommitted edits; lines 5–6 list only `01`–`02` out of 9 inbox files (`01`–`09`).
    - *Fix:* Remove the pre-PR #1 note and old QA warning, and index `04_decisions.md` through `09_open_questions_settled.md`.

12. **`Deliverables/README.md` is frozen at `2026-12-13` (`HEAD 104a2b3`)** — `Deliverables/README.md`
    - *Finding:* Every row still says `"Needs Claude review"`, and 10 newer deliverables are missing (`story_consistency_check.md`, `area1_plan_v2.md`, `fresh_eyes_review.md`, `playtest_fixes_spec.md`, `quest_rework.md`, `creative_review_assessment.md`, `boss_differentiation.md`, `sword_combat_qa.md`, `sword_combat_recheck.md`, and `Deliverables/astra/`).
    - *Fix:* Update the table and status column to reflect merged docs and current deliverables.

13. **Minor staleness across remaining workflow/plan docs** — `AGENTS.md:10-11, 27, 45`, `AstraInbox/README.md:44`, `docs/V2-PLAN.md:1-45`, `docs/Hakuyo-project-plan.md:13, 30`
    - *Finding:* `AGENTS.md` still describes merged design docs and `Deliverables/` as untracked; `AstraInbox/README.md` marks brief `01` `"Ready to run"` even though `Deliverables/astra/01-sword-and-special-anims/` already exists; `docs/V2-PLAN.md` still directs readers to the deleted `V2-Hakuyo` checkout and missing `build\Hakuyo-V2.exe`; `docs/Hakuyo-project-plan.md` still cites `49 automatic checks`.
    - *Fix:* Update statuses in `AGENTS.md`, `AstraInbox/README.md`, and `Hakuyo-project-plan.md`, and prepend a one-line `[ARCHIVED — merged in PR #29; see docs/V2-HANDOFF.md]` banner to `docs/V2-PLAN.md`.

---

## Verified Clean
No merge conflict markers (`<<<<<<<`), no `.orig`/`.rej` leftovers, no unresolved `TODO`/`FIXME`/`HACK` comments in game code/configs, no missing or orphaned `.uid`/`.import` pairs, and `config/tuning.tres` matches `scripts/core/combat_tuning.gd` defaults cleanly.
