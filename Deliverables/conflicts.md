# Conflicts Log

Source of truth: `docs/Hakuyo-game-design.md`. Where code, `docs/Hakuyo-project-plan.md`, `README.md`, or `docs/QA_REPORT.md` disagree, the design doc wins unless the user rules otherwise.

All code/config facts below come from **`HEAD 104a2b3` (Revision 4, 2026-12-13)**; prior commit `1bb491d` is noted only where a value changed and the history matters.

---

## 1. Planned Changes (Already Tracked in `docs/Hakuyo-project-plan.md`)

Expected POC-to-design gaps already scheduled on the roadmap, not unresolved design disagreements.

| Topic | Design Doc Target | Current Repo State (`HEAD 104a2b3`) | Project Plan Row |
| --- | --- | --- | --- |
| Perfect block & monster stun | Removed from game (gauge-only block; Shield Counter is a skill) | Already removed in Rev 1 (`hero.gd`, `monster.gd`, `tuning.tres`) | Row 4 (done) |
| Block gauge & HUD bar | Gauge `2× max HP`, refills `15%` / `2 s` after `1 s`, empty stops block (no stun), HUD bar beside HP | Not built (`hero.gd`, `hud.gd`) | Row 5 |
| Hero L1 stats & weapon-hit scaling | `50` HP, `30` MP (`+2/s`, `+1/hit`), combo `1× / 1.2× / 2.4×` weapon hit (`3–7`) | `hero_max_hp = 100.0`, no MP, fixed sword `14/16/30` and unarmed `10/12/24` dmg (`config/tuning.tres`) | Row 6 |
| Tier A cultist stats & respawn | `25–35` HP, `3–5` swipe dmg, `60 s` pack respawn | `monster_max_hp = 160.0`, `monster_damage = 14.0`, `monster_respawn_delay = 3.0` (`config/tuning.tres`) | Row 7 |
| Skills (Q/E/R) & MP system | 7 skills unlocked by level, equipped into Q/E/R, MP pool (design doc still marks Q/E/R & MP "Built" — stale status word) | Removed in Rev 1 (no MP, no skills, no Q/E/R actions in `controls.gd` or `hero.gd`) | Row 12 |
| Shrine respawn & death penalty | Respawn at last shrine, `-10%` current-level EXP, no de-level, continuous autosave | `Enter`/`F5` reloads scene in place (`game.gd:_unhandled_input`, `restart`) | Row 17 |
| Default quality by GPU | `Low` default on integrated GPU, `Medium` on dedicated GPU | Hard-coded `quality := Quality.MEDIUM` unless `--low` is passed (`game.gd:20`) | Row 20 |
| **Finisher (Hit 3) wide sweep (`D2`)** | Hit 3 is a broad sweep (`170°`, `1.80 m` reach, `0.85 m` lunge) | `sw_cut3` is an overhead chop (`26.9°`, `0.68 m` + `0.45 m` lunge, `config/assets.cfg:43`). **Decided (`04_decisions D2`):** re-bake hit 3 as a wide sweep near `170°` / `1.80 m` (`0.85 m` lunge) and re-run `--measure-hits` before Phase 3 packs. | Before Row 10 (D2 planned change) |

---

## 2. Real Divergences (Not Covered by Any Plan Row — Need Decision)

Introduced in Revisions 1–4 (`HEAD 104a2b3`); conflict with `docs/Hakuyo-game-design.md` with no plan row resolving them.

| Topic | Game Design Doc (Source of Truth) | Current Repo State (`HEAD 104a2b3`) | Impact / Notes |
| --- | --- | --- | --- |
| **Move speed** | One run pace: **4.2 m/s** | **3.0 m/s** jog (`config/tuning.tres:move_speed`, `jog_blend = 0.6`); `[` / `]` live-adjust speed (`game.gd:_unhandled_input` L186–190). | **Decided (`04_decisions D1`):** stays `3.0` in arena; settle vs. `4.2` in Phase 5 with real area sizes. |
| **Dodge / Roll** | **3.0 m** in **0.36 s**, i-frames for first **0.30 s**, **0.55 s** cooldown; passes through monsters | **1.5 m** in **0.32 s** (+ `0.08 s` recovery), full-roll i-frames, **0.45 s** cooldown, **uninterruptible** (`dash_attack_cancel` removed at `104a2b3`). *(Pass-through matches design.)* | **Decided (`04_decisions D1`):** keep `1.5 m` full-i-frame uninterruptible roll; design doc to be updated by Claude. |
| **Roll (1.5 m) vs. Boss red slam** | Red ground-slam shockwave is a wide ring on the floor that must be dodged | `1.5 m` roll cannot out-distance a wide `3.5 m` slam ring. | Escaping the slam depends on **roll i-frames** (`dash_duration + dash_recovery = 0.40 s`), not distance (`Proposal (Q11)`). |
| **Blocking hit test** | **150°** frontal arc | Physical **buckler-disc** hit test (`config/assets.cfg:shield_radius`, `monster.gd:_sweep_hand`); `block_arc_deg = 150.0` is placeholder fallback only (`hero.gd:receive_hit` L701). | **Decided (`04_decisions D1`):** keep shield-disc hit test with block gauge layered on top. |
| **Block move speed & pushback** | **35%** move speed while blocking | **Committed at `HEAD 104a2b3`:** **0% move speed (standing still)** and **0.0 knockback** (`config/tuning.tres`: `block_move_speed_mult = 0.0`, `block_knockback = 0.0`; were `0.35` / `2.0` at `1bb491d`). | **Decided (`04_decisions D1`):** keep standing-still block (`0` speed, `0` knockback). |
| **Camera zoom** | **Fixed angle and zoom** (`9.4 m` ortho view height) | Live zoom via mouse wheel / `=` / `-` down to `4.0 m`, saved to `user://settings.cfg` (`camera_rig.gd:zoom_by`, `_unhandled_input`). | **Decided (`04_decisions D1`):** dev/review tool only; gameplay uses fixed `9.4 m` view. |
| **Unarmed punch set & `Q` key** | Sword-only Knight; `Q` is Skill Slot 1 | Unarmed punch set exists in Movement Lab (`F1`), and `KEY_Q` toggles sword/unarmed (`game.gd:_unhandled_input` L184, `_switch_attack_set` L195; committed at `104a2b3`). | Proposal (Q2): move unarmed to `F1` Lab only so `Q/E/R` return to skills in Phase 3. |
| **Combo timing & hitboxes** | Fixed lengths (`0.40 / 0.42 / 0.62 s`), reach (`1.55 / 1.55 / 1.80 m`), arcs (`130° / 130° / 170°`) | Derived per-clip from `config/assets.cfg` (`sw_cut1..3`: `0.45 / 0.45 / 0.60 s`). | **Decided (`04_decisions D1`):** keep clip-measured hitboxes/timings in `assets.cfg`; store damage multipliers (`1×/1.2×/2.4×`) in data (`03_wave1_review` §3d). *(Hit 3 wide sweep moved to §1 per D2.)* |

---

## 3. Doc Housekeeping (Stale Counts, Arithmetic & Wording Notes)

| Topic | Documented Value | Actual State / Verified Calculation (`HEAD 104a2b3`) |
| --- | --- | --- |
| **Repo snapshot & commits** | `docs/Hakuyo-project-plan.md` reflects Dec 12 (`03f7125`, 10 commits) | **`HEAD 104a2b3`** is **19 commits** (Revision 4 committed, no uncommitted edits to tracked files). |
| **Autotest check counts** | `docs/Hakuyo-project-plan.md` says **49** (design doc never cites a check count); `README.md` at `104a2b3` disagrees with itself (**123** on line 29 vs. **105** on line 297) | `docs/QA_REPORT.md` at `104a2b3` reports **123 / 123 PASS** at `1280×720` and `1600×900`, and **122 / 123** at `1920×1080` (mouse-aim check fails when window exceeds screen usable area). Update `README.md:297` and plan to 123. |
| **Meshy credits spent** | `docs/Hakuyo-project-plan.md` says **136 credits** | `assets/SOURCES.md` and `README.md` log **301 credits** (Rev 1–2 clips added 165). |
| **Placeholder SFX count** | Design doc & project plan say **17** generated placeholder WAVs | **12** WAVs in `assets/sfx/` and `Sfx.EVENTS` (`scripts/core/sfx.gd:9–13`); skill/perfect-block WAVs were removed in Rev 1. |
| **Hand-check count** | `docs/Hakuyo-project-plan.md` says **5** unticked hand checks | `README.md` lists **8** unticked hand checks. |
| **Benchmark 1% low (Low)** | Design doc & plan report **118 FPS** 1% low (Low, 1080p) | `docs/QA_REPORT.md` measured **45 FPS** 1% low on that session; flagged to re-run idle on mains power. |
| **Quest EXP linear sums** | Design doc originally printed **6,195** story, **4,640** side, **3,150** dungeons, **15,495** total | **`Decided (04_decisions D3 & D4)`:** story `345→495` = **6,300**, side `155→230` = **4,620**, dungeon clears `975 / 1,000 / 1,250` = **3,225**, total **15,655** (`+395` over L10). |
| **Questing EXP/min rates** | Design doc line 328 originally stated questing gives about **26, 32, and 40** EXP/min (grinding `20–40%`) | **`Decided (04_decisions D4)`:** computed from quest EXP ÷ `119` quest min (`5×11 + 8×8`) under D3 gives **26.6, 30.6, and 34.6** EXP/min (`Deliverables/balance_report.md`, rounded: about **27 / 31 / 35**), putting Area 3 even-level grinding at **43.4%** of questing. |
| **Coin-sink list (Ch. 1)** | Design doc line 358 listed **rune respec** and **skill reset** as coin sinks | **`Decided (04_decisions D4)`:** rune respec and skill reset are not Chapter 1 coin sinks (no runes, no skill points). |
| **Global EXP multiplier placement (wording note)** | Design doc line 33 said *"one global EXP multiplier sits in the tuning table"* | **`Decided (04_decisions D4)`:** lives in `data/levels.json` under `progression.global_exp_mult` so `F1` Movement Lab saves to `config/tuning.tres` cannot overwrite it. |
| **Content minutes (wording note)** | Design doc line 318: *"11 minutes per story step, 8 per side request, 22 per dungeon and 15 for the hub, shops and walking: 468 minutes"* | **`Decided (04_decisions D4)`:** not an arithmetic error—the `15 min` allowance is **"15 minutes per area"** (`(5×11 + 8×8 + 22 + 15) × 3 = 156 × 3 = 468 min`). |
| **Design doc "Built" tags** | Design doc marks Q/E/R skills and MP HUD as "Built" | Stale status words from pre-Rev 1 snapshot; tracked for rebuild in project plan row 12. |

---

## Changelog

- **2026-12-13 (R2 fixes from `05_wave1_fixes_review.md`):** Updated §3 rows ("Quest EXP linear sums", "Questing EXP/min rates" to D3 `26.6 / 30.6 / 34.6` & `43.4%`, "Coin-sink list", "Global EXP multiplier", "Content minutes") with `Decided (04_decisions D4)` labels and updated totals (`6,300 / 4,620 / 3,225 / 15,655`).
- **2026-12-13 (`04_decisions.md` D1–D4 applied):** Moved Finisher (`sw_cut3`) from §2 Real Divergences into §1 Planned Changes per `D2` (re-bake as wide sweep before Phase 3 packs); annotated D1 resolutions across §2.
- **2026-12-13 (Wave 1 review fixes):** Relabelled all code/config facts to `HEAD 104a2b3` (19 commits, Revision 4 committed, no uncommitted edits); rewrote Block move speed as committed `0%` / `0` pushback (no longer in flux); updated Roll row to note uninterruptibility and that monster pass-through now matches the design; added `README.md` 123 vs. 105 line discrepancy, `QA_REPORT.md` 123/123 & 122/123 at 1080p, and questing EXP/min (`30.3 / 34.5` vs `32 / 40`) to §3 Doc Housekeeping.
- **2026-12-13 (Task 1 revision):** Split into 3 sections (`Planned Changes`, `Real Divergences`, `Doc Housekeeping`); added finisher reach/arc and roll-vs-slam rows; converted content-minutes to a doc wording note.
