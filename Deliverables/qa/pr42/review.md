# QA Review — Hakuyō PR #42 (`fix/qa-e402c2a-gaps`)

- **Reviewer:** Neon (Antigravity)
- **Date:** 2026-12-16
- **Worktree tested:** `C:\AI PROJECTS 2027\Hakuyo-wt\qa-e402c2a-gaps` (branch `fix/qa-e402c2a-gaps`)
- **Method:** Live interactive playtest (`run_game.bat` equivalent in PR #42 worktree, `1600×900`, keys `1`/`2`/`3`, `F3`, `H`), 120 Hz verification probe (`qa_probe_pr42.gd`), full `tools/run_autotest.ps1` (`--autotest` + `--class-check`), and line-by-line audit of `README.md`, `docs/Hakuyo-game-design.md`, and `docs/Hakuyo-project-plan.md`. One Godot window at a time; all closed (`0` running). No `git` commands run.
- **Verdict:** **READY TO MERGE (0 merge blockers; minor non-blocking text/tooling nits noted below).**

---

## Summary Scorecard

| Area | Item | Result | Short Evidence |
| --- | --- | :---: | --- |
| **Live Play** | Arena boot + `1` Fists, `2` Lancer, `3` Swordsman | **PASS** | Played live (`01_pr42_fists_start.png`–`09_pr42_controls_H.png`). All 3 classes, combos, `Q`/`E`/`R`, `F3`, and `H` ran smoothly with **0 errors** in the Godot log. |
| **Hit-stop after kill** | Swordsman Rush (`E`), Spin Sweep (`R`), Aegis Impact (`Q`), Crosscut (`Q`) | **PASS** | When enemy #1 dies (`HP=10`) and enemy #2 survives (`HP=160`), **all 4 skills** trigger hit-stop (`min_ts = 0.03`) for the survivor; when all hit targets die, **all 4** stay `min_ts = 1.00` (no kill pause). |
| **Crosscut feel & log** | Independent hit-stop & shake per cut (2nd heavier) + zero errors | **PASS** | Cut 1: `~24 ms` hit-stop (`3` ticks), `trauma_delta +0.058` (`raw 0.11`). Cut 2: `~58 ms` (`7` ticks), `trauma_delta +0.250` (`raw 0.29`). Crisp two-beat "snick-CRUNCH" feel; **0** `No vertices were added` errors on hit or empty air (`1.0×` and `0.7×`). |
| **Monster idle** | Look-around (~7 s) + breathing/sway between looks | **PASS** | Look intervals `7.76 s` / `7.08 s`. Between looks, `scale.y = 0.982–1.018` (`±1.8%`) and `rotation.z = ±1.26°` sway (`2.4 s / 4.8 s`, staggered per monster). **No longer looks frozen** ([11_monster_breath_sway_left.png](screenshots/11_monster_breath_sway_left.png), [12_monster_breath_sway_right.png](screenshots/12_monster_breath_sway_right.png)). |
| **Stress test fix** | No longer starts on class Fists (`stress_test.gd`) | **PASS** *(minor caveat)* | `tools/perf/stress_test.gd:45` sets `game.legacy = true`, starting on the legacy sword-and-buckler hero (matching `--benchmark`), not Fists. *(Minor caveat: `game.mouse_facing` stays `false`, see Non-blocking notes.)* |
| **UI & text** | `F3` panel, Crossing HUD/help, `README.md` | **PARTIAL** *(non-blocking)* | `F3` panel **PASS** ([02_pr42_f3_panel.png](screenshots/02_pr42_f3_panel.png)). `ledger.gd` **PASS**. Minor leftovers: Crossing `H` panel (`controls_panel.gd:38`) still says `Q = Spin Sweep` (Crossing `Q` is Crescent); a few lower `README.md` reference lines still say `"two punches"` / `"Shield Counter"`. |
| **Docs: Classes** | `Hakuyo-game-design.md` & `Hakuyo-project-plan.md` match fists → quest 2 choice & class kits | **PASS** *(minor stale lines)* | Both docs describe fists first → Lancer or Swordsman at quest 2 (Pine Shore Shrine), and every skill/combo number matches `hero.gd`. *(Minor stale lines on mouse-aim / `F10` / `"death slow motion"`, non-blocking.)* |
| **Docs: Death EXP** | Both docs say death costs `5%` of level's EXP | **PASS** | `Hakuyo-game-design.md:140,369` (`5%`, D86) and `Hakuyo-project-plan.md:58` (row 17, `5%`). |
| **Docs: Open Qs** | Both docs list the same open questions, left undecided | **PASS** | All 5 class open questions match verbatim (`Hakuyo-project-plan.md:169-173` ↔ `Hakuyo-game-design.md:506-510`), all unchecked `- [ ]`; remaining checklists live in `Hakuyo-game-design.md:492-517` (all unchecked). |
| **Automated Suite** | `--autotest` + `--class-check` (`tools/run_autotest.ps1`) | **PASS** | **`--autotest`: 364 PASS / 0 FAIL**; **`--class-check`: 183 PASS / 0 FAIL** (exit code `0`, 0 logged errors). |

---

## Detailed Evidence

### 1. Live Arena Playtest (`run_game.bat`, keys `1` / `2` / `3`)
- Launched Godot 4.8 against `C:\AI PROJECTS 2027\Hakuyo-wt\qa-e402c2a-gaps` (`1600×900`).
- Verified Fists (`1`, [01_pr42_fists_start.png](screenshots/01_pr42_fists_start.png), [03_pr42_fists_combo.png](screenshots/03_pr42_fists_combo.png)), Lancer (`2`, Aegis Impact [04_pr42_lancer_aegis.png](screenshots/04_pr42_lancer_aegis.png), Rush [05_pr42_lancer_rush.png](screenshots/05_pr42_lancer_rush.png)), Swordsman (`3`, Crosscut [06_pr42_swordsman_crosscut.png](screenshots/06_pr42_swordsman_crosscut.png), Rush [07_pr42_swordsman_rush.png](screenshots/07_pr42_swordsman_rush.png), Spin Sweep [08_pr42_swordsman_spin.png](screenshots/08_pr42_swordsman_spin.png)), `F3` stats panel ([02_pr42_f3_panel.png](screenshots/02_pr42_f3_panel.png)), and `H` controls panel ([09_pr42_controls_H.png](screenshots/09_pr42_controls_H.png)).
- **Log check:** Zero `SCRIPT ERROR`, `Parse Error`, or `No vertices were added` lines across the entire live session.

### 2. In-Game Checks

#### 2a. Hit-Stop When First Enemy Dies (`hero.gd:_feel_cast`, `fx.gd:hit_stop`) — **PASS**
Tested with enemy #1 (`HP = 10`, dies) and enemy #2 (`HP = 160`, survives) inside the hit area, plus a control pass where both enemies die (`HP = 10` each):

| Skill | 1st Dies + 2nd Survives | Both Die (No Kill Pause) |
| --- | --- | --- |
| **Swordsman `E` Rush** | `m1_dead = true`, `m2_hp = 137.0`, **`min_ts = 0.03`** (`6` ticks), `trauma = 0.095` | `m1/m2_dead = true`, **`min_ts = 1.00`** |
| **Swordsman `R` Spin Sweep** | `m1_dead = true`, `m2_hp = 136.8`, **`min_ts = 0.03`** (`7` ticks), `trauma = 0.139` | `m1/m2_dead = true`, **`min_ts = 1.00`** |
| **Lancer `Q` Aegis Impact** | `m1_dead = true`, `m2_hp = 133.0`, **`min_ts = 0.03`** (`13` ticks), `trauma = 0.402` | `m1/m2_dead = true`, **`min_ts = 1.00`** |
| **Swordsman `Q` Crosscut** | `m1_dead = true` (cut 1), `m2_hp = 134.0` (both cuts), **2 hit-stops** at ticks `35` (`trauma 0.075`) & `55` (`trauma 0.290`) | Verified in `--class-check` (`min_ts = 1.00`) |

#### 2b. Crosscut Two-Cut Feel & Error Log — **PASS**
- Measured on a single surviving cultist (`fast 1.0×` Crosscut):
  - **Cut 1 (`tick 24`):** `min_ts = 0.03`, `3` hit-stop ticks (~`24 ms`), `trauma` `0.000 → 0.058` (`raw shake = 0.11`, `13` dmg).
  - **Cut 2 (`tick 39`):** `min_ts = 0.03`, `7` hit-stop ticks (~`58 ms`), `trauma` `0.000 → 0.250` (`raw shake = 0.29`, `13` dmg, `2.6 m/s` knockback).
- **Feel:** Distinct light-then-heavy cadence — the first diagonal slash bites quickly without stalling the rhythm, and the second cut lands with over twice the freeze and four times the camera punch, making the X-slash finisher feel genuinely weighty.
- **Errors:** Tested hit casts and empty-air casts at both `1.0×` and `0.7×` speed — **zero** `No vertices were added, surface can't be created.` errors (`special_arcs.gd:358-360` `_drawing` guard works cleanly, and `tools/run_autotest.ps1:84` now also fails on that error string).

#### 2c. Monsters Idle Look-Around (~7 s) & Breathing Sway Between Looks — **PASS**
- 22 s measurement (`MONSTER_IDLE_BREATH_22S`): look-arounds started at `3.76 s`, `11.52 s`, `18.60 s` → intervals **`7.76 s` and `7.08 s`** (`LOOK_EVERY = 7.0 ± 1.0 s`).
- Between looks (`572` settled samples at `_breath > 0.95`): `visual.scale.y` oscillated cleanly across **`[0.982, 1.018]`** (`±1.8%` vertical breath with `−0.4×` X/Z squash) and `visual.rotation.z` swayed across **`[-1.26°, +1.26°]`** (`BREATH_PERIOD = 2.4 s`, phase-staggered per monster via `get_instance_id() * 0.618`).
- **Visual judgement:** **No, they no longer look frozen.** Comparing [11_monster_breath_sway_left.png](screenshots/11_monster_breath_sway_left.png) and [12_monster_breath_sway_right.png](screenshots/12_monster_breath_sway_right.png) (plus [10_monster_looking_pr42.png](screenshots/10_monster_looking_pr42.png)), the gentle body tilt and vertical breath read naturally at gameplay zoom (`8.272 m`) and remove the stiff statue pause between looks. Because it's a whole-node sway rather than a skeletal clip, the hood/arms stay in neutral pose during the short `~1–2 s` wait, which is completely fine for now.

#### 2d. Stress Test (`tools/perf/stress_test.gd`) — **PASS** *(minor caveat)*
- `tools/perf/stress_test.gd:45` sets `game.legacy = true`, so `Game.class_mode()` returns `false` (`scripts/core/game.gd:40-41`), keeping the hero on the **legacy sword-and-buckler loadout** (matching `--benchmark`), **not** class Fists. Also verified by `--class-check` (`PASS a tool can ask for the sword-and-buckler hero (stress_test.gd)`).
- *Minor caveat (non-blocking):* `stress_test.gd` does not set `game.mouse_facing = true`, so `benchmark.gd`'s `aim_override_on` is bypassed by `hero.gd:580` when standing still to block/attack (WASD steering still points the hero toward enemies during movement, so the benchmark still fights normally, but adding `game.mouse_facing = true` in `stress_test.gd` would match `--benchmark` 1:1).

#### 2e. F3 Panel, Crossing & README Text Match — **PARTIAL** *(non-blocking nits)*
- **`F3` Stats Panel (`scripts/ui/arena_stats_panel.gd`):** **PASS.** Verified live ([02_pr42_f3_panel.png](screenshots/02_pr42_f3_panel.png)) and via probe: `Blade end pause` replaces `Sword end pause` (`line 12`), `counter_window` and `slam_evade` are hidden in class mode (`lines 295-296`), and `Voices` is unchecked by default.
- **Crossing (`scripts/crossing/ledger.gd` & `scripts/ui/controls_panel.gd`):** **PARTIAL.** `ledger.gd:234` (`"Move with WASD..."`) and `ledger.gd:248` (`"E Jump Counter"`) match the build cleanly. **Leftover mismatch:** `scripts/ui/controls_panel.gd:38` unconditionally adds `["Q", "Spin Sweep · all targets around you (sword, MP)"]` for both `--legacy` and `--crossing`, even though Crossing `Q` is **Crescent** (`hero.gd:1040`, `ledger.gd:254`).
- **`README.md`:** **PARTIAL.** Main `Arena classes` and `Controls` sections (`lines 54-82, 100, 106, 108, 152`) were accurately updated (3 punches, Spin Sweep in `--legacy` / Crescent in Crossing, Jump Counter, monster breathing, no death slow-mo). A few lower reference lines still carry old wording:
  - `README.md:177, 181` (Hitboxes table & paragraph): still says `"the fists' two punches"` (omits `punch_rise`).
  - `README.md:223-224` (Tuning table): still says `"After the fists' second punch"` and `"Shield Counter"`.
  - `README.md:307` (The Unwritten Crossing section): still describes old `Shield Counter` (`1.5 s`, `4 s` CD, `0.35 m` step, `105°`) instead of `Jump Counter`.
  - `README.md:372` (Acceptance checklist): still says arena has `Crescent on Q and Shield Counter on E`.

### 3. Documentation Audit (`docs/Hakuyo-game-design.md` & `docs/Hakuyo-project-plan.md`)
- **Fists first → Lancer or Swordsman at quest 2, matching class kits:** **PASS.**
  - `Hakuyo-game-design.md:98, 118, 151, 160-163, 173-220, 251-265` and `Hakuyo-project-plan.md:3, 25, 47, 53, 64` all align: fists first (`3 punches`, `10/12/24`, `1.5 m` roll, `4.5 s` CD, no block/skills), then quest 2 at Pine Shore Shrine chooses **Lancer** (`pike & buckler`, `3 thrusts`, `1.05 m` reach, `14/16/30`, block + guard meter, `1.4 m` backstep `0.22 s` invuln / `1.5 s` CD, `Q Aegis Impact 28 / 5 s`, `E Rush 9/10/13 / 5 s`) or **Swordsman** (`two swords`, `4 cuts`, `11/11/13/23`, `2` roll charges `2.25 s` each, `Q Crosscut 14+14 / 4 s`, `E Rush 24 / 3 s`, `R Spin Sweep 24 / 9 MP / 3 s`), plus `Q` combo speed (`1.0×` vs `0.70×` for `1.6 s`) and hyper-armor on Aegis Impact and both Rushes. Every figure matches `scripts/actors/hero.gd`.
  - *Minor stale lines outside the updated sections (non-blocking):* `Hakuyo-game-design.md:158, 169, 235` still describe full mouse aim + old `F10` gear cycle (rather than hybrid aim default + `F10` aim cycle), `line 145` still states `3.0 m/s` arena speed (`2.1 m/s` in POC), and `Hakuyo-game-design.md:249` + `Hakuyo-project-plan.md:27` still mention `"death slow motion"`.
- **Death costs 5% of the level's EXP:** **PASS.** `Hakuyo-game-design.md:140, 369` (`5%`, D86) and `Hakuyo-project-plan.md:58` (row 17, `5%`). Zero occurrences of `10%` death loss remain.
- **Same open questions, left undecided:** **PASS.** The 5 class open questions in `Hakuyo-project-plan.md:169-173` match `Hakuyo-game-design.md:506-510` verbatim and are all left unchecked (`- [ ]`), with `Hakuyo-project-plan.md:175` pointing to `Hakuyo-game-design.md:492-517` for the full story/items/production checklists (all unchecked).

### 4. Autotest & Class Checks (`tools/run_autotest.ps1`)
Ran once cleanly inside `C:\AI PROJECTS 2027\Hakuyo-wt\qa-e402c2a-gaps`:
- **`--autotest`:** **364 PASS, 0 FAIL** (`[autotest] done: 0 failure(s)`)
- **`--class-check`:** **183 PASS, 0 FAIL** (`[06] checks 183 failed 0`)
- **Result:** `[autotest] PASS: all checks passed.` (exit code `0`, zero logged script/resource/`No vertices were added` errors).

---

## Merge Blockers & Non-Blocking Follow-Ups

### Merge Blockers
- **None.** Every gameplay fix, Crosscut two-cut feel change, monster breathing sway, stress-test legacy fix, doc alignment requirement, and automated test (`364 + 183` checks, `0` failures) passes cleanly.

### Minor Non-Blocking Follow-Ups (Nice-to-Have, Either Before Merge or Next Cleanup)
1. **`scripts/ui/controls_panel.gd:38`:** When `Game.crossing` is true, show `Q = Crescent · ranged gold wave (sword, MP)` instead of `Spin Sweep`.
2. **`tools/perf/stress_test.gd:45`:** Add `game.mouse_facing = true` alongside `game.legacy = true` so `benchmark.gd`'s `aim_override` also steers standing attacks/blocks identically to `--benchmark`.
3. **Stale lower-doc lines:** Update `"death slow motion"` in `docs/Hakuyo-game-design.md:249` and `docs/Hakuyo-project-plan.md:27`, hybrid aim / `F10` in `docs/Hakuyo-game-design.md:158,169,235`, and the four legacy `README.md` lines (`177/181`, `223-224`, `307`, `372`).
