# Wave 2 review: Tasks 5, 6, 7, 9 and 10 (Claude, Dec 13, 2026)

## Re-review after the fixes (Claude, Dec 13, 2026)

**Verdict: all five tasks pass.** This replaces the verdict table further down, which is kept as the record of what was asked.

| Task | Deliverable | Fixes | Verdict |
| --- | --- | --- | --- |
| 5 | Command layer design | C1 to C4 done | **Pass**, with two wording slips below |
| 6 | Block gauge spec | B1 to B4 done | **Pass** |
| 7 | Phase 1 autotest plan | A1 to A5 done | **Pass** |
| 9 | Area 1 quests | Q1 to Q6 done | **Pass** |
| 10 | Asset briefs | S1 to S5 done | **Pass** |

The three questions are decided and now recorded as D11 to D13 in `04_decisions.md`. The deliverables apply all three.

**Checked**
- `balance_model.py` exits 0 and matches `balance_report.md` apart from a final blank line. `validate_data.py` exits 0: PASS on all 10 files.
- The moved `CombatTuning` fields were searched again in `scripts/` against the plan's section 2b: no reader is missing. The new totals (20 new checks, 143 in all; 110 + 4 + 9 = 123) add up.
- Quest item and NPC IDs all exist in `data_draft/`. The credit and image totals add up.
- Antigravity's changes are seven files under `Deliverables/` plus three appended entries of its own in the agent notes. No game code changed. Godot was not launched for this re-review.

**Still wrong in Task 5 (not blocking; correct them when the code is written)**
1. Step 3 cites "Movement Lab checks #90–#93". The Lab checks are #68 to #72; #90 to #93 are hitbox checks.
2. Step 2 calls the bridge `PlayerInput.bind_hero(hero)`; the sketch names it `bind_hero_legacy_bridge(hero)`.

**Next:** no new fixes for Antigravity. Question numbers above and in the changelogs that say "07_wave2_review Q1/Q2/Q3" now correspond to D11/D12/D13.

---

## First review

Reviewed: `command_layer_design.md` with `proposals/*.gd.txt` (Task 5), `block_gauge_spec.md` (6), `autotest_phase1_plan.md` (7), `content/area1_quests.md` (9) and `asset_briefs.md` (10), against `02_tasks.md`, `04_decisions.md` (D1 to D10), the design doc, the project plan and the game code at `origin/main` `86bca35`. The only game code change since `104a2b3` is `Hero.solid_body` (autotest only), so your `104a2b3` citations still hold.

## Verdict (first round, superseded)

| Task | Deliverable | Verdict |
| --- | --- | --- |
| 5 | Command layer design | **Fixes needed (C1 to C4).** The migration order breaks the autotest at step 3. |
| 6 | Block gauge spec | **Fixes needed (B1 to B4).** Sound; one new check fails as written. |
| 7 | Phase 1 autotest plan | **Fixes needed (A1 to A5).** Missed breakage and wrong totals. |
| 9 | Area 1 quests | **Fixes needed (Q1 to Q6).** Contradicts D6, D7 and D8 in places. |
| 10 | Asset briefs | **Fixes needed (S1 to S5).** |

## What passes

- `python -B -I Deliverables/tools/balance_model.py` exits 0 and reproduces `balance_report.md` (the only difference is a final blank line).
- `python -B -I Deliverables/tools/validate_data.py` exits 0: PASS on all 10 files.
- **Task 5:** the command list is complete, and every `Input.` call in `hero.gd` and every gameplay key in `game.gd` is mapped or listed as debug.
- **Task 6:** all the worked examples check out, there are more than six checks, and there is no perfect block.
- **Task 7:** the count of 123 is right. I re-added it by group from `autotest.gd`, and the five game logs on this PC each show 123 PASS and 0 FAIL. Every Phase 1 plan row has a check.
- **Task 9:** 5 + 8 quests, 156 minutes, EXP (1,830 story, 1,335 side, 975 clear, 4,320 total) and coins (314 quest, 650 area) match the report. No Open question about the aunt, the impact, the maiden's name or boss looks is decided.
- **Task 10:** the Meshy sums add up, and it says plainly that nothing was generated.

## Task 5: fixes

**C1. Migration steps 2 and 3 break the autotest, benchmark and QA run.**
- Step 3 removes `hero.aim_override_on`, `hero.aim_override` and `hero.mouse_locked`. `autotest.gd`, `benchmark.gd`, `qa_run.gd` and `measure_hits.gd` still use them; `benchmark.gd` and `qa_run.gd` only move in step 4, `autotest.gd` in step 5.
- Step 2 already breaks them: the `PlayerInput` sketch builds `aim_point` from the mouse only, so the override has no effect.
- Keep the override (and say where it is applied) until the last driver has moved, then remove it in its own step.

**C2. `scripts/core/measure_hits.gd` is missing** from the audit table, the producer list and the migration order. It sets `aim_override`, presses `block` and calls `hero._enter_block()` (about lines 305 to 330). The D2 finisher re-bake needs `--measure-hits` to keep working.

**C3. Movement Lab clicks.** `movement_lab.gd` `_process` sets `hero.mouse_locked = _mouse_on_panel()` every frame, so today clicks outside the panel still reach the hero. Step 3 ("ignores mouse buttons while Lab is open") would change that. Add `_process` to the audit row and keep the behaviour.

**C4. Small inconsistencies.**
- The new file is `command.gd` in step 1 and `actor_command.gd` in the sketch.
- The consumer is `apply_command` in section 2, `step_command` in section 3, and the sketch has `Hero` pull `sample_command()`.
- Step 5's "8-check smoke block (WASD + mouse warp + zoom)" is 18 checks today (#1 to #18).

## Task 6: fixes

**B1. Check 7 fails as written.** Hit (a) puts the hero in `HURT` with 0.8 s of i-frames, so hit (b) returns `evaded`. Clear `_iframes`, raise block again between them, and set `on_shield = true` on (b) so it proves that `is_blockable = false` is what bypasses the shield.

**B2. Mark the spec's own choices `Proposal`.** The design doc doesn't say any of these: the first refill tick at 3.0 s (not 1.0 s), blocking again as soon as the gauge is above 0, keeping the fill ratio when max HP changes, a full gauge on respawn, and the HUD position and colours. The first two are question 1 below.

**B3. Kintsugi refill bonus.** `items.json` has `block_refill_mult: 0.10`. Write the tick as `max × 0.15 × (1 + 0.10 × n)`, where `n` is the number of that affix, so nobody reads it as +10% of max.

**B4. Held button after an empty gauge.** Say whether holding RMB raises the block again by itself at the first refill tick (the current `_try_block` would), and that the "empty" shake fires on the press, not every tick.

## Task 7: fixes

**A1. Missed breakage.** `data_schema.md` moves `monster_move_speed` and `monster_lunge_distance` out of `CombatTuning`. `autotest.gd` reads them (lines 522 and 823). `t` is typed, so the script would fail to load, not just fail a check. Check #114 is listed `unchanged`; it needs `rewritten`. `benchmark.gd` (`monster_windup`), `qa_run.gd` (lines 394 to 396 and 786) and `measure_hits.gd` read moved fields too: list them. Grep every moved field and cover each hit.

**A2. New-check total.** The table has 21 rows, and Row 8 is the suite run itself, not a check: 20 new checks, **143** in all, not 22 and 145. Fix `Deliverables/README.md` too.

**A3. Fates don't match the summary.** Row "105–108" says `new expected value`, so there are 7 such checks in the table, not 4. #105 to #107 assert no number: mark them `unchanged`, and keep #108 as the changed one.

**A4. Decided items still say "pending Q1".** Rows 14–18 (zoom), 38–44 (roll) and 119–120 (block speed). Use `Decided (04_decisions D1)` and drop the "if the user rules" branches.

**A5. Two claims to tighten.**
- "Dynamically" counted from a 1600×900 run: you don't launch Godot, so name the log or report you read.
- `data: exported build filter includes data/*.json` can't be proved by an editor run, where `res://data/` always loads, and the repo has no `export_presets.cfg` yet. Make it a check of the preset's include filter once the preset exists, or a manual release gate.

## Task 9: fixes

**Q1. D7: one currency.** `quest_side_a1_01` dialogue says "two copper" and "Three copper?". Say coins.

**Q2. D6: no free mend.** `quest_side_a1_05` offers a "Free first Kintsugi demonstration". Use the potion reward.

**Q3. D8: the first readable Leaf is the Dungeon 1 clear reward.** Story 4 gives a readable "dull ferry schedule", side 01 a "tax-record Leaf snippet", and side 07 has the Knight reading the beams. Make everything before `item_leaf_01` unreadable or not a Leaf (side quests can be done in any order before the clear). The extra Leaves (`#0a` and the side rewards) also have no item IDs: add them as `TBD` or drop them.

**Q4. Mark as `Proposal`:** the fashion cape (which quest gives which fashion item is Open), the coin split (Q15), and the maiden's "their borrowed trick … Red is older", which says where the evil's magic comes from (Open).

**Q5. Givers and rewards the data can't hold.** "Shrine plaque" and "Driftwood mooring post" are not in `world.json` `npcs[]`, and `giver_npc_id` must be. Use an NPC or propose a schema change. Drop side 02's "merchant discount unlock (flavour, no price change)": it promises a discount that doesn't exist.

**Q6. Healer appearance.** Story 5 has the Knight awaken `shrine_dungeon_1` before she binds to him. The doc says she appears when the hero enters the dungeon.

## Task 10: fixes

**S1. One rig family.** The doc says casters, summoners and bosses share one masked rig family. The brief gives the boss its own new mesh and rig without saying how that fits. Add the two routes (a new mesh on the same 24-bone Meshy skeleton, or a scaled and re-dressed `monster.glb`) with costs, marked `Proposal`; see question 2.

**S2. Images are not costed.** The brief calls them "0 Meshy credits", but Nano Banana images cost credits, and `AGENTS.md` needs approval for them too. Itemise every image (concept front and back per character, portraits, floor, backdrop) with its cost or `TBD`, and total it.

**S3. Summoner prompt.** There is a concept prompt for the caster only. Add one for the summoner.

**S4. Old Haru as merchant** ("runs the first shop") is a `Proposal`, and Open in the doc.

**S5. Mark as `Proposal`:** the 3.5 m red-slam radius (Q11) and the boss and maiden triangle budgets (10k to 12k, 8k to 10k), which the doc doesn't set.

## Questions only Lior can decide

| # | Question | Recommended answer |
| --- | --- | --- |
| 1 | Block gauge: "refills 15% every 2 s, starting 1 s after the last blocked hit". Does the first 15% arrive 1 s or 3 s after the hit, and can an empty gauge block again at 15% or only when full? | 3 s, and block again at 15%. This is the spec's reading: emptying the gauge costs 3 s without block, with no 15 s lockout. |
| 2 | Does the Dungeon 1 boss count as part of the "one shared rig family" if it gets its own mesh on a new Meshy rig with the same skeleton? | Yes. A larger silhouette reads as a boss; reuse clips where they transfer, and confirm the credits before spending. |
| 3 | Dungeon 1 boss look: A (Tall Bell-Cloak Warden), B (Lantern-Bearer Abbot) or C (Stacked-Mask Vessel)? | A. It is closest to the cultist family and the easiest to recolour for bosses 2 and 3. Not needed until the boss asset is made. |

## Next (first round, done)

1. **Antigravity:** do C1 to C4, B1 to B4, A1 to A5, Q1 to Q6 and S1 to S5, all inside `Deliverables/`. Where a fix depends on a question above, keep the recommendation and mark it `Proposal`. Add a changelog line to each file you change, mark it `Needs Claude review`, post a status, and start no new tasks.
2. **Nothing** moves into the game or `data/` from this wave until these are in.
