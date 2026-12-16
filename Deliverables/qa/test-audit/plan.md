# Test Suite Audit & Leaner Testing Plan — Hakuyō (`main` `5bce672`)

- **Author:** Neon (Antigravity)
- **Date:** 2026-12-16
- **Audited commit:** `main` at `5bce672` (`C:\AI PROJECTS 2027\ChibiValley`)
- **Design baseline:** Current game = **Fists**, **Lancer (pike + shield)**, **Swordsman (twin swords)**. The old sword + shield hero (`Role.LEGACY`) and The Unwritten Crossing are legacy and slated for retirement.
- **Measured on:** Windows 11, Intel UHD Graphics, Godot 4.8.stable (`Godot_v4.8-stable_win64_console.exe`). Zero code or test files were edited; no `git` commands were run.

---

## Executive Summary Table

| Test / Tool | What It Covers | Time (Measured) | Verdict | Why |
| --- | --- | --- | :---: | --- |
| `tools/run_autotest.ps1` | Import-cache check + windowed `--autotest` (364) + windowed `--class-check` (207) + log error scan | **~4m 10s** *(+~60s cold import)* | **REWRITE** | Runs `--class-check` windowed at VSync (`100.5 s`) when headless takes `15.3 s`, and forces 2.5 min of legacy `--autotest` on every run; split into `-Quick` and `-Full` modes. |
| `tools/class_check.gd` (`--class-check`, 207 checks) | Real 3-class game: Fists, Lancer (pike+shield), Swordsman (twin swords), hybrid aim, `F10`, `F3`, `H`, voices, monster look/breath, kill hit-stop, Crosscut, cover, guard break | **`15.3 s` headless** / `100.5 s` windowed | **KEEP** | Directly tests the current game with 207 assertions and passes identically **6.6× faster** under `--headless --fixed-fps 60` with zero mouse/window use; drop its 1 legacy `stress_test` check when legacy retires. |
| `scripts/core/autotest.gd` (`--autotest`, 364 checks) | Legacy sword+shield combat/poses/skills/gear/I-screen **mixed with** core engine tests (WASD, zoom, damage/crit/DEF, guard meter, monster AI/hitbox, F3, T spawner, Lancer pike poses, asset load) | **~2m 25s** (windowed, real-time) | **REWRITE** *(split: cut ~55%, extract ~45%)* | Over half tests the retired sword+shield hero and sleeps in real wall-clock time while warping the mouse; cut all legacy sword/I-screen/Crescent/Shield-Counter checks and extract the core engine/monster/UI/pike checks into a ~15–20 s headless `--core-check` + ~10 s viewport smoke. |
| Movement Lab checks (`autotest.gd:1260-1277`, 6 checks) | `F1` Lab open/close, `values_text()` containing legacy `sword_combo` / `attack_set` / `hero_block_clip`, `combat_idle` picker | Included in `--autotest` (~1 s) | **CUT** | Movement Lab's Combat tab only tunes retired `sw_*` sword clips and legacy roll sliders; keep the 5 locomotion/gait assertions above it, cut the Lab picker assertions. |
| `tools/perf/stress_test.gd` | Crowd FPS / 1% low / draws / tris (`Low` + `Medium`, VSync off) with autopilot fighting configurable enemy mix | **~70 s** (30 s Low + 30 s Med + warmup) | **REWRITE** | Valuable budget gate (`PERF_BUDGET.md`), but line 45 forces `game.legacy = true` (old sword+shield) and leaves `mouse_facing = false`; switch autopilot to Lancer/Swordsman so perf matches real twin-sword/pike VFX. |
| `scripts/core/measure_hits.gd` (`--measure-hits`) | Steps attack clips at 120 Hz and writes `hit_start/end/reach/arc` into `config/assets.cfg`; prints Lancer pike reach | **`1.7 s` headless** | **REWRITE** | Measures 10 legacy `sw_*` + 2 dead Meshy punches, skips Swordsman `twin_cut1-4`, and mutates `assets.cfg` on run; keep as an animation build tool updated for Fists/Lancer/Swordsman + monster, with a read-only `--check` flag. |
| `measure_hits.gd --gait-check` & `tools/foot_phase.gd` | Walk/run jog stride-blend ratio (`13.6 s`) and per-clip left-foot phase (`0.5 s`) | **`13.6 s`** / **`0.5 s`** headless | **CUT** *(from regular runs)* | One-off gait calibration tools, not regression tests; keep only on-demand if a new walk/run GLB is imported, never in Quick/Full/CI. |
| `scripts/core/qa_run.gd` (`--qa`, 12 scenarios + 8 debug submodes) | 15-min scripted + autopilot soak + random monkey + 8 Rev 1–4 debug/film probes (`film`, `gaitprobe`, `jogprobe`, `moveprobe`, `probe`, `sinkprobe`, `rollthrough`, `gaitcal`) | **~15 min** default (`600 s` soak + `300 s` monkey + scripted) | **CUT** *(replace with optional class monkey)* | Runs exclusively on `Role.LEGACY` (`game.gd:43`) and duplicates/lags behind `class_check.gd`; delete the 2,231-line legacy harness and, if desired later, add a small optional 60 s class-mode monkey soak. |
| **GitHub PR CI check** (`.github/workflows/`) | Automated check on pull requests | **Does not exist** (`0 s`) | **REWRITE (BUILD NEW)** | No `.github/workflows/` exists yet (only `pull_request_template.md` + manual reviewer gate); add a headless Godot 4.8 workflow running `model_report` + `--class-check` + future `--core-check` in `< 1 min`. |
| `tools/perf/model_report.gd` | Checks all character/prop `.glb` tris, verts, texture px, materials, bones, file MB, clips vs `PERF_BUDGET.md` | **`1.0 s` headless** | **KEEP** | Ultra-fast, headless, catches over-budget assets before they hit `main`; include in Quick, Full, and CI. |
| `tools/pose_baker.gd` (`--bake-moves --verify`) | Bakes `hero_moves.cfg` → `moves.res`, checks IK error, blade-turn spikes, shield/head/floor clearance | **~2–3 s** headless | **REWRITE** | Essential build step; add a `--check-only` dry-run (no write) + pike rear-butt hip/leg/torso clearance check so pre-merge/CI catches stale `moves.res` or clipping regressions. |
| `tools/crossing_checks.gd` (`--probe-trial`, 21 checks) & `--trial-check` | Non-canon Unwritten Crossing trial (legacy sword+buckler, `I` gear, Crescent, Jump Counter, red toll, `R` restart) | **`3.5 s` headless** / `~50 s` trial-check | **CUT** | Crossing is set aside and built entirely on the retired sword+shield hero; remove when legacy retires and keep out of Quick/Full/CI immediately. |
| `scripts/core/benchmark.gd` / `run_benchmark.bat` (`--benchmark`) | 1-enemy autopilot FPS benchmark (`Low` + `Medium`, fullscreen 1080p, writes `benchmark_last.txt`) | **~70 s** fullscreen | **CUT** *(merge into `stress_test.gd`)* | Runs 1-enemy legacy sword+buckler autopilot; completely redundant once `stress_test.gd --enemies=monster:1` runs on current classes. |
| `tools/class_film.gd` (`--class-film`) | Captures close-up PNG frame sequences of Fists/Lancer/Swordsman for human/Astra visual review | **~30–60 s** windowed | **KEEP** *(manual tool only)* | Not a pass/fail test, but matches the current 3 classes; keep strictly on-demand for animation review, outside Quick/Full/CI. |

---

## Key Finding: Why Today's Suite Is 4+ Minutes (and How to Cut It to ~35 s)

Measuring the current `main` (`5bce672`) suite exposed three root causes of slowness and fragility:

1. **`--class-check` (207 checks) is throttled 6.6× by running windowed:**
   - Windowed (`run_autotest.ps1:96`): `--fixed-fps 60 -- --class-check` → **`100.53 s`** (207/207 PASS).
   - Headless: `--headless --fixed-fps 60 -- --class-check` → **`15.29 s`** (207/207 PASS).
   - `tools/class_check.gd` has **zero** `warp_mouse`, **zero** viewport screenshot reads, and **zero** window calls. Switching that single line in `run_autotest.ps1` to `--headless` immediately saves **85 seconds**, stops opening a window, and eliminates mouse interference.
2. **`--autotest` (364 checks, ~2m 25s) is half-legacy and wall-clock bound:**
   - Every run boots `Role.LEGACY` (`game.gd:43`), executes ~190+ assertions for the retired sword+shield hero (3-hit sword combo, `I` inventory screen, Crescent/Spin Sweep legacy Q, Shield Counter/Jump Counter legacy E, old `sw_*` hitboxes, Movement Lab sword pickers), sleeps >60 seconds in wall-clock `await _seconds(...)`, and calls `Input.warp_mouse()` 9 times (breaking if the user bumps the mouse and preventing headless CI).
3. **Zero automated GitHub CI exists today:**
   - `.github/` contains only `pull_request_template.md`. Every check runs manually on Lior's PC, one Godot window at a time, blocking desktop use. Because `model_report.gd` (`1.0 s`), `--class-check` (`15.3 s`), and the extracted core checks (`~15–20 s`) all run **100% `--headless`**, GitHub Actions can now enforce real gameplay and asset checks on every PR with zero GPU.

---

## Detailed Audit by Test & Internal Group

### 1. `scripts/core/autotest.gd` (`--autotest`, 364 checks, ~2m 25s) — **REWRITE (Decompose)**

`autotest.gd` should **not** be kept as a monolith, nor deleted blindly — it holds real engine coverage that `class_check.gd` does not yet duplicate. Here is the exact group-by-group disposition:

| Internal Group (`autotest.gd`) | Covers | Matches Current Game? | Verdict | Destination |
| --- | --- | --- | :---: | --- |
| `_run` WASD screen-relative (`L28-48`, 8 checks) | Screen-up/down/left/right movement & facing alignment | Yes | **KEEP → move** | Windowed viewport smoke (needs real camera projection) |
| `_run` mouse aim + `_zoom_tests` (`L49-185`, 17 checks) | `screen_to_ground` raycast at 5+6 points, Balanced start `8.272`, zoom limits `4.0–9.4`, corner framing | Partially (hybrid aim is default, mouse aim via `F10`) | **REWRITE → move** | Keep `start_zoom` config checks headless; keep 1 compact windowed viewport/raycast smoke (test hybrid skill cursor + `F10` mouse aim) |
| `_damage_tests` (`L186-260`, 13 checks) | Crit `1.25×`, Defense subtraction, minimum-1 rule, live hero↔monster damage | Yes (core formula) | **KEEP → move** | Headless `--core-check` (deterministic ticks, ~0.5 s) |
| `_guard_tests` (`L263-442`, 23 checks) | Guard meter drain, break stagger `0.5 s`, `2 s` delay + `4 s` refill, `30%` re-block, unblockable hit, crit number colors | Yes (Lancer uses the exact guard meter) | **REWRITE → move** | Headless `--core-check` on **Lancer** (`Role.LANCER`) with `--fixed-fps 60` (~2 s instead of 15 s real-time!) |
| `_stats_panel_tests` + `_playtest_tool_tests` (`L451-574`, `L2020-2122`, 51 checks) | `F3` live stat edits, session persistence across `F6`/restart, Reset Defaults, mouse blocker; `T` monster spawner single/mix/12-cap/clear | Mostly (some legacy rows like `counter_window` hidden in class mode) | **REWRITE → move** | Headless `--core-check` in **class mode** (drop `warp_mouse` blocker check or put in windowed smoke; keep `F3` & `T` logic headless, ~2 s) |
| `_ai_tests` + monster half of `_hitbox_tests` (`L1370-1465`, `L1766-1815`, ~16 checks) | Monster notice/chase/telegraph/swipe hit, miss past reach, dodge i-frame, `120°` block arc (`0°/45°/100°/180°` + `±1°` edges), death/respawn | Yes (monster AI & Lancer block arc) | **REWRITE → move** | Headless `--core-check` using **Lancer** for block-arc checks and **Fists/Swordsman** for dodge i-frame (~3 s) |
| `_lancer_pike_pose_checks` inside `_sword_pose_tests` (`L1616-1646`, ~26 checks) | Pike tip/butt floor clearance, butt-vs-head clearance, pike-vs-shield gap across 8 `knight_*` clips | Yes (Lancer!) | **REWRITE → move** | Headless `--core-check` — **expand** to include `knight_aegis` and rear-butt vs torso/hip/leg capsule clearance (which caught the PR #41 `knight_jab2`/`knight_run` clipping) |
| `_move_tests` locomotion half (`L1231-1258`, 5 checks) | `2.1 m/s` top speed, gait step rate, blend tree animating feet, calm idle clip | Yes | **KEEP → move** | Headless `--core-check` (~1 s) |
| `_asset_tests` (`L2214-2232`, 8 checks) | Every character/prop `.glb` loads real meshes (no capsule fallback), key scripts compile | Yes | **KEEP → move** | Headless `--core-check` (~0.5 s) |
| `_move_tests` Movement Lab half (`L1260-1277`, 6 checks) | `F1` Lab open/close, legacy `sword_combo`/`hero_block_clip`/`combat_idle` pickers | **No** (legacy Lab) | **CUT** | Remove with legacy sword+shield |
| `_weapon_tests` & `_inventory_tests` (`L577-853`, 39 checks) | Legacy `I` equipment screen, sword/buckler grant/unequip, Dec 15 sword-after-fists fix | **No** (`I` screen disabled in class mode; story gear will be rebuilt for 3 classes) | **CUT** | Retire with legacy; write fresh class-unlock/equipment tests when Quest 2 + new inventory land |
| `_combat_tests` (`L868-1229`, 46 checks) | Legacy 3-hit sword combo, legacy roll, legacy block, legacy 5 s stance, monster death/respawn | **No** (duplicated for classes in `class_check.gd`) | **CUT** | Keep only 2-check monster death/respawn in `--core-check`; cut legacy sword combo/roll/block |
| `_sword_pose_tests` sword half (`L1467-1612`, ~16 checks) | Legacy `sw_cut1-3` / `combat_idle` pose joins & floor/shield clearance | **No** (legacy sword+shield) | **CUT** | Replaced by `_lancer_pike_pose_checks` + Swordsman twin-blade pose checks |
| `_hitbox_tests` hero half (`L1283-1369`, ~20 checks) | Legacy `sw_cut1-3` + old 2-punch hitboxes | **No** (legacy sword + old 2-punch) | **CUT** | Covered by `class_check.gd` area-hit checks for Fists/Lancer/Swordsman |
| `_feel_tests` & `_gait_tests` (`L1817-2018`, 14 checks) | Legacy roll-through/push, Q=Crescent check, `[`/`]` speed keys, legacy sword combat-jog hand height, foot-skate ratio | Mostly legacy (`class_check.gd` already tests class roll-through & `twin_run` arms) | **CUT** *(move 2 gait/speed checks)* | Keep 1 foot-skate sanity check in `--core-check`; cut legacy Q=Crescent & sword combat-jog |
| `_arena_skill_tests` (`L2125-2210`, 11 checks) | Legacy arena Q (Spin/Crescent) & E (Shield/Jump Counter) + `F3` Counter window | **No** (legacy only) | **CUT** | Retire with legacy sword+shield |

### 2. `tools/class_check.gd` (`--class-check`, 207 checks) — **KEEP (Run Headless)**
- **Coverage:** Fists (`1`), Lancer (`2`, pike + shield), Swordsman (`3`, twin swords); area basic attacks; class rolls & Lancer backstep; Lancer guard/block/guard-break/cursor-turn & Q Aegis Impact (from idle/run/guard, combo/block speed-up); Swordsman Q Crosscut (2-cut feel, combo cooldown halve, empty-arc safety), E Rush, R Spin Sweep; Lancer E Rush (contact stop, endpoint thrusts, hyper-armor); hybrid aim + `F10` cycle; `H` panel & `F3` panel; Voices mute default; monster 7 s look-around & breathing sway; no kill pause + survivor hit-stop; cover/LOS; class switching.
- **Measured runtime:** **`15.29 s`** headless (`--headless --fixed-fps 60 -- --class-check`) vs **`100.53 s`** windowed. Both exit `0` with `207 passed, 0 failed`.
- **Minor cleanup:** When `Role.LEGACY` is retired, remove `_tool_checks()` (`L798`, legacy `stress_test` check) and `_crossing_panel_check()` (`L810`).

### 3. `tools/perf/stress_test.gd` — **REWRITE**
- **Coverage:** Spawns configurable enemy crowds (`--enemies=monster:4,caster:1,summoner:1,boss:1 --extras=maiden`) with real AI, hitboxes, and toon/outline shaders; measures avg FPS, 1% low, worst frame, draws, tris, CPU/GPU render ms, and texture MB at `Low` and `Medium`.
- **Gap vs current game:** Line 45 hardcodes `game.legacy = true` (old sword+shield) and does not set `game.mouse_facing = true` (so `benchmark.gd`'s `aim_override` is ignored for standing attacks/blocks).
- **Rewrite:** Run the autopilot on **Swordsman** (worst-case 2-weapon + dual-trail + ice/silver VFX) or accept `--class=lancer|swordsman|fists`, fix `aim_override_on` under hybrid aim, and retire `run_benchmark.bat` / `scripts/core/benchmark.gd` as a separate 1-enemy legacy runner (use `stress_test.gd --enemies=monster:1` instead).

### 4. `scripts/core/measure_hits.gd` (`--measure-hits` & submodes) — **REWRITE**
- **Coverage:** `--measure-hits` (`1.71 s` headless) sweeps 10 legacy `sw_*` clips, 2 dead Meshy punches (`punch2`, `punch3`), 3 live Fists punches (`punch1`, `punch_left`, `punch_rise`), and the monster swipe, then overwrites `config/assets.cfg`. Prints Lancer `knight_jab1-3` pike reach (`1.04–1.06 m`) without writing or asserting. Never measures Swordsman `twin_cut1-4`.
- **Submodes:** `--gait-check` (`13.6 s` headless), `--pose-shots`, `--review-clips`, `--block-shots`, `--idle-shots`, `--hand-shots` are diagnostic/calibration utilities, not pass/fail tests.
- **Rewrite:** Drop the 12 legacy/dead clips, measure Fists (`punch1/left/rise`) + Lancer (`knight_jab1-3`) + Swordsman (`twin_cut1-4`) + Monster (`attack`), and add a read-only `--check` flag that exits non-zero if `assets.cfg` is out of date after an animation edit.

### 5. `scripts/core/qa_run.gd` (`--qa` and all `--qa-only=` modes) — **CUT**
- **Coverage:** 2,231 lines extending `autotest.gd`. Default `--qa` (~15 min) runs 12 scenarios (`moves`, `transitions`, `inputs`, `block_matrix`, `roll`, `hits`, `telegraph`, `ai`, `death`, `fps`, `600 s` `soak`, `300 s` `monkey`) plus 8 ad-hoc debug/capture submodes (`film`, `gaitprobe`, `jogprobe`, `rollthrough`, `sinkprobe`, `gaitcal`, `moveprobe`, `probe`).
- **Why CUT:** Every single scenario boots `Role.LEGACY` (`game.gd:43`) and validates the retired sword+shield cancel table, old `sw_*` clips, and old 1-enemy autopilot. Its bone-pop/clipping/sliding checks were built during Revisions 1–4 and never updated for Fists/Lancer/Swordsman. Keeping 2,231 lines of legacy QA code invites rot and false confidence.
- **What to salvage (optional, later):** Only `gaitcal` (move into `tools/foot_phase.gd` if new walk/run GLBs arrive) and, before Chapter 1 vertical slice, a fresh ~60–120 s **class-mode random-input monkey soak** testing Fists, Lancer, and Swordsman against multi-enemy packs for stuck states or memory leaks.

### 6. CI Check on Pull Requests (`.github/`) — **BUILD NEW**
- **Current state:** **None exists.** `.github/` only contains `pull_request_template.md`. PR quality relies entirely on manual local `run_autotest.ps1` runs and a Claude reviewer comment.
- **Why build it now:** Now that we proved `--headless --fixed-fps 60 -- --class-check` passes 207/207 in **`15.3 s`** and `model_report.gd` runs in **`1.0 s`**, GitHub Actions (`ubuntu-latest` with cached Godot 4.8 Linux headless binary + cached `.godot/imported/`) can gate every PR automatically in **under 1 minute** without touching Lior's PC or needing a GPU.

---

## Proposed Two-Tier Test Architecture

### Level 1 — Quick Check (`< 2 min`, run after every change)

**Goal:** Fast, 100% headless, zero window popups, never touches the mouse. Run after every commit or tuning/code edit.

| Step | Command (headless) | Time | Covers |
| :---: | --- | :---: | --- |
| 1 | `Test-ImportCurrent` (in `run_autotest.ps1 -Quick`) | ~1 s *(~45 s cold worktree)* | Missing `.import` or stale `.godot/` cache |
| 2 | `godot --headless --path . -s tools/perf/model_report.gd` | **1.0 s** | All `.glb` tris, verts, textures, materials, bones, file size vs `PERF_BUDGET.md` |
| 3 | `godot --headless --path . --fixed-fps 60 -- --class-check` | **15.3 s** | All 207 class-combat, aim, UI, monster look/breath, hit-stop, cover, and switch checks |
| 4 | `godot --headless --path . --fixed-fps 60 -- --core-check` *(new, extracted from `autotest.gd`)* | **~15–20 s** | Asset/script compile, damage/crit/DEF, Lancer guard meter, monster AI/telegraph/swipe/block-arc, F3/T panels, locomotion speed/gait, Lancer pike + Swordsman pose clearance |
| 5 | `godot --headless --path . -- --bake-moves --check-only` *(only if `hero_moves.cfg` or `moves.res` changed)* | **~3 s** | Verifies `moves.res` matches `hero_moves.cfg` with 0 bake/clipping warnings |
| — | **Total Quick Check** | **~18 s today / ~35–40 s target** | Well under the 2-minute cap; strict log scan fails on any `SCRIPT ERROR` / `Parse Error` / `Failed to load` / `No vertices were added` |

---

### Level 2 — Full Check (run before every merge) & CI Split

#### A. Automated GitHub Actions CI (runs on every PR push, 100% headless, **~45–90 s**)
Run on `ubuntu-latest` with Godot 4.8 headless binary cached:
1. Import freshness & headless `--import` (verifies every `.glb`/`.png`/`.wav` has its `.import` and `.uid` committed).
2. `tools/perf/model_report.gd` (`1 s`) — blocks over-budget models/textures automatically.
3. `--headless --fixed-fps 60 -- --class-check` (`15 s`, 207 checks).
4. `--headless --fixed-fps 60 -- --core-check` (`~15–20 s`, once extracted from `autotest.gd`).
5. `--bake-moves --check-only` (`~3 s`) + `--measure-hits --check` (`~2 s`) — blocks stale `moves.res` or stale `assets.cfg` measurements.
6. Strict stdout/stderr scanner (fails on `SCRIPT ERROR`, `Parse Error`, `Failed to load`, `Failed loading resource`, `Cannot open file`, `No vertices were added`, `FAIL`).

*What CI must **NOT** run:* windowed viewport/mouse smoke, `stress_test.gd` FPS benchmarks (cloud VM software rendering has meaningless FPS), `--class-film`, or manual playtests.

#### B. Local Pre-Merge Full Check (run on Lior's PC before merging into `main`, **~1–2 min** or **~2.5–3 min** with perf)
1. **Run Quick Check (`run_autotest.ps1 -Quick`) first** (`~35–40 s` headless) — fails fast without touching your desktop.
2. **Windowed Viewport & Input Smoke (`~10–15 s`):** Minimal windowed pass (replaces the 2m 25s legacy `--autotest` once `--core-check` lands) checking only what requires a real OS window + GPU renderer:
   - 1600×900 window opens cleanly with zero GL/shader compile errors.
   - Balanced start camera (`8.272`), all 4 floor corners visible, zoom in/out limits (`4.0–9.4`), corner framing.
   - Screen-relative WASD projection & `screen_to_ground` raycast accuracy (hybrid skill cursor + `F10` mouse aim).
   - *(Transition period before refactor: run legacy `--autotest` here at pre-merge only — NOT in Quick Check — until `--core-check` + viewport smoke replace it.)*
3. **Conditional Crowd Perf Check (`~70 s`, only when PR adds/edits models, shaders, VFX, AI, or enemy caps):**
   - Rewritten class-mode `stress_test.gd` (`Low` + `Medium`, 1920×1080, VSync off) confirming `Low ≥ 60 FPS`, `< 150` draws, `< 150k` tris per `docs/PERF_BUDGET.md`.
4. **Manual 2-minute sanity playtest (human / Neon):** Whenever a PR changes combat feel, animations, camera, or UI layout.

---

## Execution Order & Desktop / Window Rules

Always run from **fastest + headless** to **slowest + windowed/GPU** so broken code fails in seconds without hijacking the screen or mouse, and **never run more than one Godot process at a time** (even headless processes contend on `.godot/` and skew CPU/GPU timings).

| Order | Step | Needs Game Window Closed? | Needs Mouse & Keyboard Untouched? | Can Run in Headless CI? |
| :---: | --- | :---: | :---: | :---: |
| **1** | Import check (`--headless --import` if stale) | **Yes** (no other Godot open on same worktree) | No (headless) | **Yes** |
| **2** | `model_report.gd` (`1 s`) | **Yes** (1 Godot at a time) | No (headless) | **Yes** |
| **3** | `--bake-moves --check-only` / `--measure-hits --check` (`~2–3 s`) | **Yes** | No (headless) | **Yes** |
| **4** | `--headless --fixed-fps 60 -- --class-check` (`15.3 s`) | **Yes** | No (headless) | **Yes** |
| **5** | `--headless --fixed-fps 60 -- --core-check` (`~15–20 s`, after refactor) | **Yes** | No (headless) | **Yes** |
| **6** | Windowed viewport & raycast smoke (`~10–15 s`) *(or legacy `--autotest` `~2m 25s` until refactored)* | **Yes** (opens its own window; close any game/editor first) | **YES — DO NOT TOUCH** (uses `Input.warp_mouse()`, focus pause, and real window projection) | No |
| **7** | `stress_test.gd` (`~70 s`, conditional on perf/art PRs) | **Yes** (close game, editor, and heavy GPU apps for valid FPS) | **YES — DO NOT TOUCH** (VSync-off fullscreen/1080p timing + autopilot input) | No |
| **8** | `--class-film` *(manual animation review only)* | **Yes** | **YES — DO NOT TOUCH** (captures live viewport frames) | No |

---

## Recommended Implementation Sequence (For Claude Implementor)

1. **Immediate 1-line win (today):** In `tools/run_autotest.ps1`, add `--headless` to the `--class-check` pass (`100.5 s → 15.3 s`) and add a `-Quick` switch that runs `Test-ImportCurrent` + `model_report.gd` + headless `--class-check` (**~18 s total**).
2. **Add `.github/workflows/ci.yml`:** Run `model_report.gd` + `--headless --fixed-fps 60 -- --class-check` + log error scan on every PR.
3. **Extract `--core-check` + tiny viewport smoke, then retire legacy tests:** Port the 8 kept groups out of `autotest.gd` (damage, Lancer guard meter, monster AI/hitbox, F3/T panels, locomotion, Lancer/Swordsman pose clearance, assets) into a headless `--fixed-fps 60` script, move the 4 camera/WASD/raycast checks into a ~10 s windowed smoke, and delete legacy `autotest.gd`, `qa_run.gd`, `crossing_checks.gd`, and Movement Lab checks together when `Role.LEGACY` is retired.
4. **Update calibration & perf tools:** Rewrite `stress_test.gd` for Swordsman/Lancer (retiring `run_benchmark.bat`) and update `measure_hits.gd` + `pose_baker.gd` to drop legacy `sw_*` clips, cover `twin_cut1-4` + `knight_*` rear-butt clearance, and support read-only `--check` validation.
