# Robustness, Performance & Working-Style Plan — Hakuyō (`main` `5bce672`)

- **Author:** Neon (Antigravity)
- **Date:** 2026-12-16
- **Scope:** Holistic review of the codebase, asset/rendering pipeline, project plan, and multi-agent working style (`Claude` + `Neon` + `Astra` + `Lior`) — deliberately excluding the test-tier/CI speedup items already covered in [Deliverables/qa/test-audit/plan.md](../test-audit/plan.md).
- **Constraint check:** Read-only audit; zero game code, config, doc, or test files edited; no `git` commands run; no Godot launched.

---

## Executive Diagnosis: What Works Great vs. What Will Hurt Next

**What is already strong:**
- Clear single-player-first, MMO-ready pillars (`docs/Hakuyo-game-design.md`), explicit performance budgets (`docs/PERF_BUDGET.md`), clean git worktree isolation (`AGENTS.md`), and strong visual/combat feel across the 3 classes.
- Pre-coding brief reviews (e.g., Neon reviewing Astra brief 07 before Claude coded it) and independent PR reviews caught high-impact bugs early.

**What is starting to slow the team down (evidence from `5bce672` & `AGENT_NOTES.md`):**
1. **God-files & merge bottlenecks:** `scripts/actors/hero.gd` is **`2,370 lines` (85 KB)**, `character_visual.gd` is **`1,206 lines`**, and `config/hero_moves.cfg` is **`965 lines` (163.5 KB)** baking into one binary `moves.res`. Almost every gameplay or animation PR touches the same 2–3 files, forcing serial work and rebase/re-bake churn.
2. **Legacy weight still wired into every hot path:** `Role.LEGACY` (retired sword+shield), The Unwritten Crossing, Movement Lab's legacy sword pickers, 10 `sw_*` entries, and 21 unused Meshy clips inside `hero.glb` still live inside production code and assets, multiplying edge cases (`if role == Role.LEGACY:`) and maintenance overhead.
3. **Avoidable GPU & CPU bottlenecks before real levels exist:**
   - Both `shaders/toon.gdshader` (`L52, L70`) and `shaders/outline.gdshader` (`L34, L43`) include `discard` branches on every character mesh, disabling hardware Early-Z culling on Intel UHD even when `dissolve == 0` and `screen_door == 0`.
   - All **20** `.png` textures in `assets/` use `compress/mode=0` (uncompressed lossless RGBA, `4 MB` per `1024²` texture, `~78 MB` peak VRAM).
   - Inverted-hull outlines double skinned vertex work and draw calls on Medium (`40 FPS` 1% low on Intel UHD), and 12 enemies already consume `109 / 150` draw calls on Low before any Area 1 scenery is added.
   - `120 Hz` physics ticks (`project.godot:38`) update idle/chasing monsters at full combat cadence even when far away.
4. **4-way documentation & tuning drift:** Rules currently live simultaneously in GDScript constants (`hero.gd` `FLOW_DEFAULTS`, `CLASS_CLIPS`), `config/tuning.tres`, `README.md`, `docs/Hakuyo-game-design.md`, `docs/Hakuyo-project-plan.md`, and `AntigravityInbox/04_decisions.md`. Every Lior design tweak forces manual edits across 4–5 files and leaves stale lines behind.
5. **Multi-agent operational friction:** Manual "Godot is free" coordination (prone to accidental process overlap), 60-second cold `.godot/` re-imports on every new worktree, untracked `Deliverables/` cleanup churn, and missing machine-checkable clearance gates in `pose_baker.gd`.

---

## Pillar 1 — Codebase & Data Robustness (Eliminate God-Files and Drift)

### 1.1 Retire Legacy Code & Dead Assets Before Phase 1
- **Action:** Execute one focused cleanup PR removing `Role.LEGACY`, `scripts/crossing/`, legacy `I` screen / Movement Lab sword pickers, dead `sw_*` / `punch2` / `punch3` entries in `assets.cfg`, and the 21 unused Meshy clips in `hero.glb`.
- **Payoff:** Deletes ~4,500+ lines of dead/duplicate code paths, halves `hero.glb`'s clip payload, and removes every `if role == Role.LEGACY:` branch before Area 1 systems are built on top of `hero.gd`.

### 1.2 Break Up `hero.gd` (`2,370 lines`) Into Composable Modules
Right now one file owns input, locomotion, all 3 classes, guard meter, hit resolution, and UI stat hooks. Refactor into clean, single-owner scripts that also implement `Hakuyo-game-design.md`'s MMO-ready rule (*"keys and AI send the same commands into one combat core"*):

| New Module | Responsibility | Approx. Size | Why It Matters |
| --- | --- | :---: | --- |
| `scripts/combat/combat_command.gd` | Plain command struct (`move_dir`, `aim_dir`, `action`, `blocking`) produced by either Player Input or Autopilot/Companion AI | ~80 lines | Decouples input from simulation; makes autopilot, Shiori/future companions, and deterministic headless testing trivial. |
| `scripts/combat/hit_resolver.gd` | Shared area/arc/cone/sweep hit check + unified `_feel_cast` (hit-stop, shake, sparks, numbers, LOS cover raycast) | ~200 lines | One source of truth for hit rules — prevents bugs like the PR #41 first-target-dies hit-stop bug from ever repeating across 4 separate loops. |
| `scripts/classes/class_kit.gd` + `fists_kit.gd`, `lancer_kit.gd`, `swordsman_kit.gd` | Per-class combo definitions, dodge/backstep, and `Q`/`E`/`R` skills | ~150–250 lines each | Parallel Claude sessions can work on Lancer and Swordsman **without touching each other's files**. |
| `scripts/actors/hero.gd` | Physics, locomotion, state machine shell, HP/MP/guard/iframes, damage intake, delegating attacks/skills to active `ClassKit` | ~450–550 lines | Easy to reason about, review, and extend with potions, status effects, and shrines. |
| `scripts/actors/character_visual.gd` split | Extract `scripts/actors/prop_rig.gd` (weapon/shield sockets, hand curl, sheath) and `scripts/actors/anim_driver.gd` (blend tree & gait sync) | ~400 lines each | Shrinks the `1,206`-line visual monolith into focused parts. |

### 1.3 Split `config/hero_moves.cfg` (163 KB) Per Class + Harden `pose_baker.gd`
- **Problem:** All classes share one 965-line `hero_moves.cfg` and one binary `moves.res`, so any two animation PRs conflict immediately (as seen with PR #39 vs #40 and #44 vs #46).
- **Action:**
  1. Split into `config/moves/shared.cfg`, `config/moves/fists.cfg`, `config/moves/lancer.cfg`, and `config/moves/swordsman.cfg`, baking into separate `moves_fists.res`, `moves_lancer.res`, `moves_swordsman.res` libraries merged at load.
  2. Add **automated capsule clearance checks** to `tools/pose_baker.gd` for both the **forward blade** AND the **`-0.363 m` pike rear shaft** against head, torso, right sleeve, and both legs, plus a **shield-rim floor tolerance check (`0–3 mm`)** for Aegis Impact.
- **Payoff:** Zero animation merge conflicts between classes, and geometric clipping bugs (like `knight_jab2` torso clip and `knight_run` thigh clip) fail automatically at bake time instead of leaking into playtests.

### 1.4 Introduce Validated `data/*.json` Tables Now (Stop Hardcoding Stats)
- **Action:** Create `data/classes.json`, `data/monsters.json`, and `data/levels.json` (with `_provenance` per `Hakuyo-game-design.md:34`) and move hardcoded `FLOW_DEFAULTS`, `LANCER_RUSH_DAMAGE`, Swordsman `11/11/13/23`, and monster stats out of GDScript constants.
- Add a tiny headless validator (`tools/validate_data.gd`, `<1 s`) checking schema types, ID uniqueness, positive ranges, and that every referenced animation/model exists in `assets.cfg`.
- **Payoff:** Balance changes require zero code edits, `F3` / HUD / docs pull from one truth, and Phase 4–5 (EXP, loot, quests) inherit a clean data pattern from day one.

---

## Pillar 2 — Performance Architecture (Solve Medium 40 FPS & Protect Area 1 Headroom)

All items below directly target measured bottlenecks in `docs/PERF_BUDGET.md` and `shaders/`:

| # | Bottleneck (Measured) | Root Cause in `5bce672` | Concrete Fix | Expected Impact |
| :-: | --- | --- | --- | --- |
| **P1** | **Early-Z disabled on every character** (`shaders/toon.gdshader:52,70`, `outline.gdshader:34,43`) | Unconditional `discard` paths inside the fragment shader for `screen_door` and `dissolve` disable GPU Early-Z rejection even when both uniforms are `0.0`. | Split into **`toon_opaque.gdshader`** (zero `discard`, default on all living/unoccluded actors) and swap material to **`toon_fx.gdshader`** only while `dissolve > 0` or `screen_door > 0`. | Faster fragment pass on Intel UHD, especially in 6–12 enemy crowds with overlapping silhouettes. |
| **P2** | **Medium quality 1% low = 40 FPS** on Intel UHD (`PERF_BUDGET.md:67`) | `outline.gdshader` `next_pass` doubles skinned vertex transforms and draw calls for every actor (12 enemies = `~227k` tris, `128` draws on Medium). | Prototype a **single post-process screen-space outline** (depth/normal Sobel on a fullscreen quad, `1` draw call total regardless of enemy count) OR restrict inverted-hull outlines to hero + boss only while using rim-shading on normal mobs. | Eliminates triangle/skinning doubling on Medium; major 1% low FPS lift and **~45 draw calls saved**. |
| **P3** | **Uncompressed textures (~78 MB VRAM)** (`20x compress/mode=0` in `assets/**/*.png.import`) | Every `1024²` texture is stored uncompressed RGBA (`4 MB` each), wasting shared memory bandwidth on integrated Intel UHD. | Switch character/environment/prop `.png.import` to **VRAM Compressed (`compress/mode=2`, BPTC/S3TC)**, visually A/B-checking hero & cultist painted gradients first. | Cuts texture VRAM & bandwidth **~4–6×** (`~78 MB → ~15 MB`), smoothing frame-time spikes. |
| **P4** | **CPU cost scaling per enemy (`+0.13 ms/enemy`)** (`project.godot:38`, `PERF_BUDGET.md:66`) | `120 Hz` physics updates every idle/walking monster's `AnimationTree`, `move_and_slide()`, and AI checks 120 times/sec. | Skip `move_and_slide()` when `velocity == Vector3.ZERO`; run monster target/LOS/pack-token decisions at **15–20 Hz** (keeping swept attack hitboxes at full physics rate); evaluate dropping physics tick to **60 Hz** with swept substepping if combat feel stays identical (`class_check.gd` already passes 207/207 at 60 Hz!). | Cuts idle/pack CPU cost by **35–50%**, giving huge headroom for 6-enemy packs + Boss + Shiori. |
| **P5** | **Only 41 draw calls left for entire Area 1 scenery** (`109 / 150` draws at 12 enemies, `PERF_BUDGET.md:45`) | Each individual tree/rock/lantern mesh adds 1–2 draw calls if placed naively in Phase 2/5 maps. | Enforce an **Environment Asset Contract** before building Haru's Landing / Pine Shore: (1) repeated props use **`MultiMeshInstance3D`** (1 draw call per prop type), (2) static terrain/cliffs share 1 atlas/material per tier, (3) extend `model_report.gd` into **`scene_report.gd`** checking total scene draw calls (`≤ 40` for static scenery). | Guarantees Area 1 + 12 enemies stays strictly under the `150` draw-call ceiling on Low. |

---

## Pillar 3 — Multi-Agent Working Style & Quality Process

Based on friction observed across PRs #28–#46 in `AGENT_NOTES.md`:

### 3.1 Single-Responsibility Documentation (End the 4-File Sync Tax)
Stop repeating the same combat tables and rules in four places. Assign every fact **one canonical home**:

| Document | Owns Exclusively | Must NOT Duplicate |
| --- | --- | --- |
| `docs/Hakuyo-game-design.md` | Lore, systems, class fantasy, progression model, open questions | POC hardcoded numbers, debug F-keys, CLI flags |
| `docs/DECISIONS.md` *(promote from `AntigravityInbox/04_decisions.md`)* | Append-only numbered log (`D1..D106+`) of Lior's decisions with date & rationale | Prose guides (link here from design doc) |
| `docs/Hakuyo-project-plan.md` | Phases, milestones, exit gates, risks, asset checklist | Combat move tables, control bindings |
| `README.md` | Quickstart, current live controls, developer CLI flags & architecture map | Stale legacy tables, historical revision build log (move log to `docs/CHANGELOG.md`) |
| `data/*.json` | Every live numeric tuning/balance value | — |

### 3.2 Eliminate Operational Friction in Local Tooling
1. **Godot Process Mutex (`tools/run_godot.ps1` + `Hakuyo-wt/.godot.lock`):**
   - Today agents manually check `AGENT_NOTES.md` for `"Godot is free"`, which still allowed overlapping launches.
   - Wrap all tool/test Godot calls through a shared lockfile storing `{pid, agent, task, started}` with automatic stale-PID cleanup. If another Godot is running, the wrapper waits cleanly (or fails with the owner's task name) instead of colliding or skewing FPS runs.
2. **Instant Worktree Cache Seeding in `tools/new_task.ps1`:**
   - Currently every new worktree pays a ~45–60 s cold `--import` tax.
   - Update `new_task.ps1` to copy `.godot/imported/` and `.godot/uid_cache.bin` from the main repo when creating a worktree (falling back to `--import` only if stale). Cuts new-task spin-up from `~60 s` to `~2 s`.
3. **One-Command Post-Merge Cleanup (`tools/cleanup_merged.ps1`):**
   - Lists merged worktrees/branches and compares `Deliverables/` waiting-room copies against `main` (`git diff --no-index --ignore-cr-at-eol`), printing a single approval table for Lior before deleting anything. Prevents `moved-aside` clutter and manual cleanup PRs.

### 3.3 Sharper Role Boundaries & Handoff Contracts (`Claude` / `Neon` / `Astra` / `Lior`)
- **Pre-Implementation Gate ("Shift Left" with Neon):** For every non-trivial feature or Astra animation brief, have **Neon review the brief/spec BEFORE Claude writes code** (just like `brief07-review` caught 5 design/baker/clipping issues before coding started). Fixing a bug in a markdown brief costs 5 minutes; fixing it after baking + coding + playtesting costs 3 PRs.
- **Machine-Checkable Astra Brief Template (`AstraInbox/_TEMPLATE.md`):**
  - Require every brief to specify: (1) target per-class file (`config/moves/<class>.cfg`), (2) exact numeric clearance/timing constraints matching `pose_baker.gd --verify`, (3) exact join-frame keys, and (4) required visual proof angles.
  - Reject briefs missing numeric acceptance criteria before sending them to Astra.
- **Keep `AGENT_NOTES.md` High-Signal:**
  - Archive entries older than 7 days / previous milestones into `AGENT_NOTES_ARCHIVE_YYYY-MM.md` once it passes ~800 lines (it's already at 690 lines in 3 days!) so every agent session loads fast with zero token bloat.
- **Decision Batching for Lior:**
  - Batch open design questions into one crisp 5-minute decision card per milestone (e.g., settling the 5 open class questions in `Hakuyo-game-design.md:506-510` *now*, before Phase 1 starts, rather than discovering conflicts mid-PR).

---

## Actionable Execution Roadmap (4 Short Stages)

| Stage | Goal | Key Deliverables | Exit Gate |
| :---: | --- | --- | --- |
| **Stage 0** *(1–2 days)* | **Clear Legacy Debt & Lock Tooling** | Retire `Role.LEGACY`, Crossing, Movement Lab legacy pickers, dead clips; add `tools/run_godot.ps1` lock + worktree cache seeding + `docs/DECISIONS.md` + `AGENT_NOTES` archive; settle Lior's 5 open class questions. | Zero `Role.LEGACY` branches; new worktree boots in `<5 s`; 5 class questions marked `Decided`. |
| **Stage 1** *(2–3 days)* | **Modularize Hero & Moves** | Split `hero.gd` (`CombatCommand`, `HitResolver`, `FistsKit`/`LancerKit`/`SwordsmanKit`, lean `hero.gd`); split `config/moves/*.cfg` per class; add rear-butt & shield-rim clearance checks to `pose_baker.gd`. | `hero.gd < 600` lines; 2 parallel class animation PRs merge with 0 conflicts; baker catches clipping automatically. |
| **Stage 2** *(2–3 days)* | **Lock Performance Headroom** | Split `toon_opaque.gdshader` vs `toon_fx.gdshader` (restore Early-Z); A/B VRAM texture compression (`78 MB → ~15 MB`); prototype screen-space Medium outline; optimize idle/pack monster CPU ticks; rewrite `stress_test.gd` for Swordsman/Lancer; add `scene_report.gd`. | Medium 1% low rises toward `60 FPS` on Intel UHD (or documented ceiling); 12-enemy Low stays well below `150` draws & `150k` tris with `≥ 40` scenery draw-call margin. |
| **Stage 3** *(3–4 days)* | **Data-Driven Phase 1 Foundation** | Create `data/classes.json`, `data/monsters.json`, `data/levels.json` + `tools/validate_data.gd`; rescale to Level 1 numbers (`50 HP`, Tier A `25–35 HP`) behind a toggle/arena preset; establish `MultiMeshInstance3D` environment template for Haru's Landing & Pine Shore. | Zero hardcoded combat numbers in `hero.gd`/`monster.gd`; data validator passes in `<1 s`; ready to build Area 1 vertical slice cleanly. |
