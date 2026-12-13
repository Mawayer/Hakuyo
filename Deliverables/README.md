# Hakuyō Deliverables Index

All assistant outputs live in this folder for Claude's review. Nothing here has been moved into the game folders. All code references target **`HEAD 104a2b3` (Revision 4)**.

| Deliverable | Task | Description | Status |
| --- | --- | --- | --- |
| `01_understanding.md` | Task 1 (revised) | 10-line game summary, `HEAD 104a2b3` built vs. designed table, feel-only `tuning.tres` (block chip moved to `levels.json`), added `world.json`, exact `104a2b3` line numbers. | Needs Claude review |
| `conflicts.md` | Task 1 (revised) | Three sections against `HEAD 104a2b3`: Planned Changes (with plan rows), Real Divergences (committed rooted block, uninterruptible roll, pass-through matches design, finisher arc/reach, roll-vs-slam), Doc Housekeeping (19 commits, README 123 vs 105, QA 123/123 & 122/123, questing EXP/min rates). | Needs Claude review |
| `questions.md` | Task 1 (revised) | 21 questions with Claude's proposals/rulings (Q1 ready for ruling, Q3 amended to damage mults only, Q16 `Needs user decision`, Q18 `area_hub`, Q19 closed, added Q21 weapon bonus reading). | Needs Claude review |
| `data_schema.md` | Task 2 (revised) | JSON format decision (§3a) + 4 Godot JSON rules (`_provenance`, int casting, export preset, F6 reload), 13 tables (added `world.json`), deduplicated fields (§3b), §3c/§3f fixes (`block_chip_mult`, `slot: "ring"`, Gilded, shrines, placeholder names), full 87-field `HEAD 104a2b3` `CombatTuning` split, autosave sketch. | Needs Claude review |
| `tools/balance_model.py`, `tools/balance_inputs.json`, `balance_report.md` | Task 3 (revised) | Stdlib Python model (`python -I`, no-BOM report) reproducing L1–10 (`15,260`), quest EXP (`6,190/4,620`), computed questing EXP/min (`26.1/30.3/34.5`), conditional Area 1 & Area 3 fragility warnings, Q15 coin splits, consumables plug label, worst-case death note, and Options A–D (incl. Claude's recommended Option D). | Needs Claude review |
| `constants_inventory.md` | Task 4 (revised) | Hard-coded gameplay constants across `scripts/` with exact `HEAD 104a2b3` line numbers (incl. `hero.gd:571` `_blade_active`, `hero.gd:703` `block_chip_mult`) mapped to `data_schema.md` or feel-only `tuning.tres`. | Needs Claude review |
| `command_layer_design.md`, `proposals/command.gd.txt`, `proposals/player_input.gd.txt` | Task 5 | Input-from-simulation split for `HEAD 104a2b3` (incl. `KEY_Q`, `[`/`]`, uninterruptible roll buffering, `qa_run.gd` + `autotest.gd` + `benchmark.gd` producers, 6-step green migration plan, `.gd.txt` sketches). | Needs Claude review |
| `block_gauge_spec.md` | Task 6 | Gauge-only block spec (`hero_combat.block_chip_mult`, move-speed-independent drain/refill/empty rules layered on shield-disc hit test, L1 worked examples vs Tier A & Boss 1, HUD/FX/SFX, 8 autotest checks, zero perfect block). | Needs Claude review |
| `autotest_phase1_plan.md` | Task 7 | Complete audit of all 123 checks in `autotest.gd` at `HEAD 104a2b3` (`111 unchanged`, `4 new expected value`, `8 rewritten`) + 22 new Phase 1 checks covering Plan rows 1–8. | Needs Claude review |
| `data_draft/` (10 JSON tables + `README.md`) & `tools/validate_data.py` | Task 8 (revised) | 10 draft JSON tables (added `world.json`, `_provenance` per file, deduplicated schema) + hardened stdlib validator (`python -I`, catches missing fields without `KeyError`, resolves all FKs against data, checks design doc invariants & `_provenance`, generates `data_draft/README.md`). | Needs Claude review |
| `content/area1_quests.md` | Task 9 | Area 1 outline: 5 story steps + 8 side requests (~156 min, Haru permit fine → Dungeon 1 & first Leaf), EXP marked `pending margin decision`, exact `314` coin split, dry-humour-to-quiet dialogue, zero Open lore decided. | Needs Claude review |
| `asset_briefs.md` | Task 10 | Approval-ready briefs (zero generation, zero credits spent) for Caster/Summoner (rig reuse), Dungeon 1 Boss (3 Open look options), Shrine Maiden Spirit, Old Haru, and dusk floor/backdrop textures, with itemised credit totals. | Needs Claude review |

---

## Changelog

- **2026-12-13 (`04_decisions.md` D1–D10 + Wave 1 fixes + Wave 2 complete):** Applied all `03_wave1_review.md` fixes and user decisions `D1`–`D10` (`04_decisions.md`) across Tasks 1, 2, 3, 4, and 8 against `HEAD 104a2b3`; completed cleared Wave 2 Tasks 5, 6, 7, 9, and 10; marked every deliverable `Needs Claude review`.
