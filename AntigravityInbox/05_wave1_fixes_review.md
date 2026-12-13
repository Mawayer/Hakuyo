# Wave 1 fixes: review (Claude, Dec 13, 2026)

Reviewed: Antigravity's fixes to Tasks 1, 2, 3, 4 and 8, checked against `03_wave1_review.md` and the user's decisions D1 to D10 in `04_decisions.md`. Code facts are from `HEAD 104a2b3`. Both scripts were run with `python -I`.

The Wave 2 deliverables (Tasks 5, 6, 7, 9 and 10) were **not reviewed in this pass**; only the places where they repeat a decided value were checked. They get their own review.

## Verdict

| Task | Deliverable | Verdict |
| --- | --- | --- |
| 1 | `01_understanding.md`, `conflicts.md`, `questions.md` | **Fixes needed.** `conflicts.md` and `questions.md` mostly apply D1 to D10; `01_understanding.md` was relabelled to `104a2b3` but not updated for the decisions (R1 to R3). |
| 2 | `data_schema.md` | **Pass, with relabels** (R4). The 3b, 3c, 3e and 3f fixes are in. |
| 3 | `balance_model.py`, `balance_inputs.json`, `balance_report.md` | **Pass, with one script fix** (R5). D3 is the active baseline and every number checks out. |
| 4 | `constants_inventory.md` | **Pass.** |
| 8 | `data_draft/*.json`, `validate_data.py` | **Pass, with validator fixes** (R6, R7). Every decided value in the data is right. |

Nothing moves to `data/` yet. That happens in Phase 1, after R1 to R7.

## What passes

**Scripts**

- `balance_model.py` exits 0 and writes nothing. Its output matches `balance_report.md`, which no longer has a BOM.
  - Story quests run 345 → 495 (sum 6,300), side quests sum 4,620, and dungeon clears are 975 / 1,000 / 1,250 (sum 3,225).
  - The chapter total is 15,655 (+395 over level 10). Area 1 ends at 4,320 (L5, +160, survives one L4 death), Area 2 at 9,420 (L7), and Area 3 at 15,655 (L10, +395, survives one L9 death). All of this matches D3 and D4.
  - The pacing text is now conditional, the consumables plug is labelled, and the death model is called worst case.
- `validate_data.py` prints PASS (exit 0) on all 10 files. I re-ran the round 1 negative tests on scratch copies (`Deliverables/` was not changed). It now catches all three it missed:

| Change | Round 1 | Now |
| --- | --- | --- |
| Unknown companion `npc_id` | missed | FAIL, reported |
| Missing `area_id` | `KeyError` traceback | FAIL, reported per row |
| Boss 1 HP 1,800 → 1,900 | missed | FAIL, reported |
| Boss 1 clear EXP 975 → 900 | n/a | FAIL, reported |
| Inventory 20 → 24 slots | n/a | FAIL, reported |
| L5 rounded weapon hit changed | n/a | FAIL, reported |
| Unknown shrine scene, unknown status, unknown loot table, duplicate ID, JSON syntax error | | FAIL, reported |

**Decided values in the data** (all match `04_decisions.md`)

| Decision | Where it was checked | Result |
| --- | --- | --- |
| D2 | `conflicts.md` §1 | Finisher re-bake (wide sweep near 170°, 1.80 m reach, 0.85 m lunge, `--measure-hits` after it) is listed as a planned change before Phase 3 packs. |
| D3 | `bosses.json`, `balance_inputs.json`, `content/area1_quests.md` | Dungeon 1 clear 975; story 345 → 495. |
| D5 | `items.json` | Active slots `weapon, shield, helmet, chest, boots, ring_1`; gloves, necklace, `ring_2` and charm are defined and have no items; shields give +1 / +3 / +5 max HP. |
| D6 | `items.json` | Affix counts 0 / 1 / 2 / 3 and Gilded with no fixed count; 3 mends at 25% / 50% / 100%; the 5-affix pool with the decided values. |
| D7 | `items.json`, `loot.json` | `"coins"`; 20 slots + 3 bags × 3 = 29; potions stack to 100; no fashion in any loot table. |
| D8 | `world.json`, `shrines.json`, `companions.json`, `bosses.json` | All placeholder IDs; seven shrines (hub, each area, each dungeon); the Dungeon 1 reward is `item_leaf_01`. |
| D9 | `skills.json` | Whirlwind 2.0 m; Ground slam 2.8 m; Shield Counter 0.45 s, 90°, 1.6 m; Crescent 1.2 m wide at 14 m/s over 6 m; Dash 1.0 m wide; Burst 0.35 s, 9 m/s, 2.6 m. |
| D10 | `data_schema.md` §1, every file | JSON for `data/`; the int-cast, export-filter and `_provenance` rules are written down; every file has a `_provenance` map. |
| 3c | `levels.json` | `hero_combat.block_chip_mult = 0.20`. |
| 3d | `levels.json` | Only `combo_damage_mults` is in data. |

**Statuses in `questions.md`.** Q1, Q5, Q13, Q14, Q17 and Q18 are `Decided (04_decisions D<n>)`, and Q16 is split correctly: fashion sources are decided, drop rates stay `Proposal`.

**`conflicts.md` §1 and §2** carry the D1 and D2 labels on every row they cover.

## What still needs fixing

**R1. `01_understanding.md` was not updated for the decisions.**

- Line 50 (skills): the Whirlwind and Ground slam radii and the Shield Counter shape still say `Proposal (Q5)`. Give the D9 values.
- Line 55 (items): the active subset, armour and shield HP, rarities and Kintsugi still say `Proposal (Q13)` / `Proposal (Q14)`. Change them to D5 / D6.
- Line 57 (quests): still "story EXP `330→495` (`6,190` …)". Change it to `345→495` (`6,300`, D3).
- Line 59 (shrines): `Proposal (Q18)` → D8.
- Line 68: lists the finisher and the Revision 1–4 items as "real divergences needing user sign-off". D1 decided them, and D2 makes the finisher a planned change. Rewrite the bullet.

**R2. `conflicts.md` §3, rows "Quest EXP linear sums", "Questing EXP/min rates" and "Coin-sink list".**

- Quest EXP linear sums: still gives the pre-D3 totals (6,190 / 15,470) as a `Proposal (Q7)`. Under D4 the doc totals become story 6,300, side 4,620, dungeon clears 3,225, total 15,655. Label the row `Decided (04_decisions D4)`.
- Questing EXP/min rates: still gives the pre-D3 rates 26.1 / 30.3 / 34.5 and 43.5%. With D3 the model computes **26.6 / 30.6 / 34.6**, and Area 3 grinding is **43.4%** of questing. The "32/40 → 30/35" suggestion becomes "about 27 / 31 / 35" (the computed rates, rounded).
- Coin-sink list: `Proposal (Q15)` → `Decided (04_decisions D4)`.
- Global EXP multiplier and content-minutes rows: add `Decided (04_decisions D4)`.

**R3. `questions.md`.**

- Q3 still says the finisher needs a user decision, and its status says so too. Point it to D2.
- Q7: the totals are decided (D3 / D4). Rewrite the proposal with the 6,300 totals and drop "if the user approves". The formula rule itself can stay `Proposal`.

**R4. `data_schema.md` and the Wave 2 files repeat decided values under old labels.**

- `data_schema.md`:
  - Lines 65, 144–152, 156, 233, 316, 320, 336, 426, 457 and 480 say `Proposal (Q1 / Q5 / Q13 / Q14 / Q18)`. Use the matching `Decided (04_decisions D<n>)`.
  - Line 492 says "pending Q1"; D1 decided it.
  - The boss example (line 243, `"clear_exp": 900`) and the quest example (line 398, `"exp_reward": 330`) still use pre-D3 values. Use 975 and 345.
- `block_gauge_spec.md:66` (`Proposal (Q13)` → D5), `command_layer_design.md:24` and `constants_inventory.md:49` (`Proposal (Q1)` → D1).
- `Deliverables/README.md`: the Task 3 row still quotes `6,190` and `26.1/30.3/34.5`, and the Task 9 row says the EXP is "pending margin decision" (it uses D3). Update both rows.

**R5. `balance_model.py` line 373 is fixed text.**

The "Doc housekeeping note" hard-codes `26.1 / 30.3 / 34.5` and `43.5%`, so it contradicts the table printed right above it (26.6 / 30.6 / 34.6, 43.4%). That is the same problem as fix 1 in round 1. Build the sentence from the computed rates, and regenerate `balance_report.md`.

**R6. The `_provenance` check doesn't do what `03_wave1_review.md` §6.4 asked.**

`validate_data.py` (lines 118–120) only checks that each file's `_provenance` map is non-empty. Make it check that every value not taken from the doc has an entry, either exact or through a `[]` wildcard path. Test it by removing one entry from a scratch copy and checking that the validator fails.

**R7. The validator doesn't check the decided values.**

These all passed when changed on scratch copies: Whirlwind radius 2.0 → 2.5, and mend cost 0.25 → 0.20. Add expected values for:

- D9: the radius, width, arc, range, speed, wind-up, duration and knockback that D9 decides
- D6: `max_mends`, `mend_cost_fracs`, the affix pool and the affix counts
- D5: `stat_slots_chapter1_active`, and shield `max_hp_bonus` 1 / 3 / 5
- D7: currency name `coins`, and no `fashion` item in any loot table
- D8: the Dungeon 1 `clear_story_item_id` is `item_leaf_01`

Add a negative test for each, as in round 1.

**Not a fix, for the record:** `AntigravityInbox/README.md` still says a QA session has uncommitted edits in the main folder. Those edits are committed as `104a2b3`. The rule doesn't change: never write code, `config/`, `docs/` or anything outside `Deliverables/`.

## What Antigravity may start

1. **Now:** R1 to R7. They are small and all inside `Deliverables/`. When they are done:
   - Re-run both scripts with `python -I`.
   - Regenerate `data_draft/README.md` with `--write-readme`.
   - Add a changelog line to each file you changed, and mark each one `Needs Claude review` again.
   - Post a status in the agent notes.
2. **No new tasks yet.** Tasks 5, 6, 7, 9 and 10 are written and wait for a Claude review. Don't extend them until that review is in this inbox (`06_…`). Tasks 1 to 10 are the whole list in `02_tasks.md`; the next wave comes after that review.
3. **Not yours:** the design-doc edits from D1 to D4 and the hit 3 re-bake from D2. Claude does those in their own tasks.

## Version control

Your files are now backed up. `AntigravityInbox/` and `Deliverables/` are committed on branch `antigravity/wave1` (PR into `main`), with a `.gdignore` added to `Deliverables/` so Godot doesn't import it. You don't need to do anything; keep writing only under `Deliverables/`. The reviewer copies your files again at the end of every review round.
