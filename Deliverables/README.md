# Hakuyō Deliverables Index

All assistant outputs live in this folder for Claude's review. Nothing here has been moved into the game folders. All code references target **`HEAD 104a2b3` (Revision 4)**.

| Deliverable | Task | Description | Status |
| --- | --- | --- | --- |
| `01_understanding.md` | Task 1 (revised) | 10-line game summary, `HEAD 104a2b3` built vs. designed table, feel-only `tuning.tres`, `world.json`, exact `104a2b3` line numbers, and `Decided (04_decisions D1–D10)` values/resolutions (R1). | Needs Claude review |
| `conflicts.md` | Task 1 (revised) | Three sections against `HEAD 104a2b3`: Planned Changes (with D2 hit 3 re-bake), Real Divergences (D1 rulings), Doc Housekeeping (`Decided (04_decisions D3/D4)` quest EXP `6,300 / 4,620 / 3,225 / 15,655` and questing rates `26.6 / 30.6 / 34.6`, Area 3 `43.4%`; R2). | Needs Claude review |
| `questions.md` | Task 1 (revised) | 21 questions with `Decided (04_decisions D1–D10)` rulings (Q1–Q3, Q5, Q7, Q13–Q15, Q18–Q20) and remaining proposals (`Q4`, `Q6`, `Q8`–`Q12`, `Q16`, `Q21`) (R3). | Needs Claude review |
| `data_schema.md` | Task 2 (revised) | JSON format (`Decided (04_decisions D10)`) + 4 Godot JSON rules (`_provenance`, int casting, export preset, F6 reload), 13 tables (`world.json`), deduplicated fields, full `HEAD 104a2b3` `CombatTuning` split, `Decided (04_decisions D1/D3/D5–D9)` labels and examples (R4). | Needs Claude review |
| `tools/balance_model.py`, `tools/balance_inputs.json`, `balance_report.md` | Task 3 (revised) | Stdlib Python model (`python -I`, no-BOM report) reproducing L1–10 (`15,260`), `Decided (04_decisions D3)` quest/dungeon EXP (`6,300 / 4,620 / 3,225 / 15,655`), computed questing EXP/min (`26.6 / 30.6 / 34.6`, Area 3 `43.4%`, dynamic R5 housekeeping note), Area 1/3 margin checks, Q15 coin splits, worst-case death note, and Options A–D. | Needs Claude review |
| `constants_inventory.md` | Task 4 (revised) | Hard-coded gameplay constants across `scripts/` with exact `HEAD 104a2b3` line numbers mapped to `data_schema.md` or feel-only `tuning.tres`, with `Decided (04_decisions D1)` labels (R4). | Needs Claude review |
| `command_layer_design.md`, `proposals/command.gd.txt`, `proposals/player_input.gd.txt` | Task 5 | Input-from-simulation split for `HEAD 104a2b3` (`KEY_Q`, `[`/`]`, D1 uninterruptible roll buffering, `qa_run.gd` + `autotest.gd` + `benchmark.gd` producers, 6-step green migration plan, `.gd.txt` sketches; R4 relabel). | Needs Claude review |
| `block_gauge_spec.md` | Task 6 | Gauge-only block spec (`hero_combat.block_chip_mult`, D1 standing-still block & shield-disc hit test, D5 shield HP bonus, L1 worked examples vs Tier A & Boss 1, HUD/FX/SFX, 8 autotest checks; R4 relabel). | Needs Claude review |
| `autotest_phase1_plan.md` | Task 7 | Complete audit of all 123 checks in `autotest.gd` at `HEAD 104a2b3` (`111 unchanged`, `4 new expected value`, `8 rewritten`) + 22 new Phase 1 checks covering Plan rows 1–8. | Needs Claude review |
| `data_draft/` (10 JSON tables + `README.md`) & `tools/validate_data.py` | Task 8 (revised) | 10 draft JSON tables (`world.json`, `_provenance` per file, deduplicated schema) + hardened stdlib validator (`python -I`, R6 `_provenance` coverage enforcement, R7 Decided D5–D9 checks, FK & design invariants, generates `data_draft/README.md`). | Needs Claude review |
| `content/area1_quests.md` | Task 9 | Area 1 outline: 5 story steps + 8 side requests (~156 min, Haru permit fine → Dungeon 1 & first Leaf `item_leaf_01`), `Decided (04_decisions D3)` EXP (`1,830` story + `975` D1 clear), exact `314` coin split, dry-humour-to-quiet dialogue, zero Open lore decided (R4). | Needs Claude review |
| `asset_briefs.md` | Task 10 | Approval-ready briefs (zero generation, zero credits spent) for Caster/Summoner (rig reuse), Dungeon 1 Boss (3 Open look options), Shrine Maiden Spirit, Old Haru, and dusk floor/backdrop textures, with itemised credit totals. | Needs Claude review |

---

## Changelog

- **2026-12-13 (Wave 1 fixes R1–R7 from `05_wave1_fixes_review.md`):** Applied R1 (`01_understanding.md`), R2 (`conflicts.md`), R3 (`questions.md`), R4 (`data_schema.md`, `block_gauge_spec.md`, `command_layer_design.md`, `constants_inventory.md`, `README.md`), R5 (dynamic housekeeping note in `balance_model.py` + regenerated no-BOM `balance_report.md`), and R6/R7 (`validate_data.py` `_provenance` coverage + Decided D5–D9 checks + regenerated `data_draft/README.md`); verified both scripts pass (`python -B -I`) plus 16/16 R6/R7 negative tests. All deliverables marked `Needs Claude review`.
- **2026-12-13 (`04_decisions.md` D1–D10 + Wave 1 fixes + Wave 2 complete):** Applied all `03_wave1_review.md` fixes and user decisions `D1`–`D10` (`04_decisions.md`) across Tasks 1, 2, 3, 4, and 8 against `HEAD 104a2b3`; completed cleared Wave 2 Tasks 5, 6, 7, 9, and 10; marked every deliverable `Needs Claude review`.
