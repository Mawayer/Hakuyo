# Wave 1 review (Claude, Dec 13, 2026)

Reviewed: Task 1 (`01_understanding.md`, `conflicts.md`, `questions.md`), Task 2 (`data_schema.md`), Task 3 (`tools/balance_model.py`, `tools/balance_inputs.json`, `balance_report.md`), Task 4 (`constants_inventory.md`) and Task 8 (`data_draft/*.json`, `data_draft/README.md`, `tools/validate_data.py`). Each was checked against the acceptance checks in `02_tasks.md`, the feedback in `01_feedback.md`, the design doc and the code at `HEAD 104a2b3`. Both scripts were run with `python -I`.

## Verdict

| Task | Deliverable | Acceptance checks | Verdict |
| --- | --- | --- | --- |
| 1 | `01_understanding.md`, `conflicts.md`, `questions.md` | All 4 pass | **Pass, with a relabel** (state labels are now out of date; see section 1) |
| 2 | `data_schema.md` | 3 of 4 pass; "every number maps to exactly one field" fails (duplicates) | **Pass with fixes** (section 3) |
| 3 | `balance_model.py`, `balance_inputs.json`, `balance_report.md` | All 3 pass | **Pass with fixes** (report text, questing rate, Area 3 flag; section 4) |
| 4 | `constants_inventory.md` | All 3 pass; `hero.gd` line numbers are stale | **Pass with fixes** (section 5) |
| 8 | `data_draft/`, `validate_data.py` | Parse and ID checks pass; the validator misses some references and checks no design numbers | **Pass with fixes** (section 6) |

None of this is accepted into the game yet. Nothing moves to `data/` until the fixes below are in and the user has ruled on the items in section 8.

Overall this is good work. The arithmetic is right, the balance script reproduces every target, the 87/88-field `CombatTuning` split is complete, and the data draft matches the design doc's numbers wherever I checked: the level table, skills, tier A/B/C stats, bosses, status effects, the healer, prices and potions.

---

## 1. The state labels are now out of date

The QA session committed its work as **`104a2b3` "Revision 4"** at 17:39:52, while you were writing these files (17:31–17:40). `git status` shows no modified tracked files; only `AntigravityInbox/`, `Deliverables/` and the two `docs/Hakuyo-*.md` files are untracked. So:

- **Everything labelled `working tree (uncommitted, 2026-12-13)` is now `HEAD 104a2b3`.** That covers the 123 checks (`README.md:29`), `block_move_speed_mult = 0.0`, `block_knockback = 0.0`, the removal of `dash_attack_cancel`, `_ghost_separation` / `GHOST_SEP_*`, the `KEY_Q` attack-set switch, the `[` / `]` speed keys and the HUD note label.
- **What is labelled `HEAD 1bb491d` is now the previous commit.** It is still correct for `1bb491d` where values changed (block `0.35` / `2.0`, `dash_attack_cancel = 0.14`, README "105 checks"), but it is no longer HEAD.
- **Some `HEAD 1bb491d` line numbers were really working-tree numbers.** At `1bb491d`, `hud.gd` has `"Hooded Cultist"` on line 67 (not 69) and the enemy bind on line 112 (not 120); `game.gd` has `var quality` on line 18 (not 20) and `_unhandled_input` on line 139 (not 141). They happen to be right for `104a2b3` now.
- **The block move speed is no longer "in flux".** Revision 4 commits "block means standing still". Q1 no longer needs to wait for the QA session, and the user can rule on it now.
- **Revision 4 also matches the design in one place:** the roll now passes through monsters, which the design asks for ("can roll through monsters"). Don't list that as a divergence.
- `README.md` at `104a2b3` still says 105 checks on line 297, against 123 on line 29. `docs/QA_REPORT.md` reports 123/123 at 1280x720 and 1600x900, and 122/123 at 1920x1080 (a mouse-aim check fails when the window is larger than the screen). Put these under doc housekeeping.

**Fix (all deliverables):** relabel every code fact as `HEAD 104a2b3`. Keep a `1bb491d` value only where it differs and the difference matters. Re-cite line numbers against `104a2b3`. Before each task, run `git log -1` and `git status --short` and state the hash you read. The "files being edited by another session" list in `02_tasks.md` doesn't apply right now, but still treat those files as read only.

---

## 2. Task 1: pass, with a relabel

Acceptance checks:

- No sentence puts the 123 checks or `block_move_speed_mult = 0.0` in `1bb491d`: **pass**. Under section 1 they now belong to `104a2b3`.
- `conflicts.md` has exactly three sections, and every planned-change row cites a plan row: **pass** (rows 4, 5, 6, 7, 12, 17, 20; all checked against the plan).
- No balance value is left under `tuning` in section 3: **pass**, with one exception. The `tuning` row still lists "20% chip". Chip damage decides how much HP a block costs, so it is balance. See the ruling in 3c.
- Q19 is closed as a doc wording note: **pass**.

Small fixes:

- `conflicts.md` section 2, "Block move speed & pushback": rewrite it as committed at `104a2b3` (0% and 0 pushback, against the design's 35%), not in flux.
- `conflicts.md` section 2, "Dodge / Roll": add that `104a2b3` makes the roll uninterruptible (a buffered attack or block starts when it ends), and that pass-through now matches the design.
- `conflicts.md` section 3, "Repo snapshot": the repo is now 19 commits with no uncommitted edits. The README check counts disagree (123 on line 29, 105 on line 297).
- `questions.md` Q1: drop "wait for the QA session"; block move speed is ready for a ruling. Q16: fashion sources are Open in the doc, so set Q16 to `Needs user decision` (the drop rates can stay `Proposal`). Q3: amend as in 3d.

---

## 3. Task 2: pass with fixes

### 3a. File format: decision

**Decision: JSON for every `data/` table.** Keep `config/tuning.tres` for feel only, and `config/assets.cfg` as it is. Your comparison is fair. These points settle it:

- The balance model and the validator are Python, so they can read the real data files instead of a hand-kept copy (`balance_inputs.json`). In Phase 1, point `balance_model.py` at `data/levels.json`, `monsters.json` and the others, and keep only the assumptions (kill counts, minutes per quest) in its own inputs.
- It is engine-neutral, which the MMO-ready rules want.
- Diffs are clean, and nothing in the Godot editor can overwrite these files (the Movement Lab only saves `tuning.tres`).

Add these to section 1 of the schema, because JSON has costs in Godot:

1. **Numbers.** Godot's `JSON.parse_string` returns every number as a float. The `Data` loader must cast ID-adjacent and count fields to `int`, and reject a non-integer where an `int` is expected.
2. **Export.** Godot doesn't export non-resource files by default. The export preset needs `data/*.json` in its include filter, and an autotest check should prove the tables load in an exported build.
3. **Provenance.** JSON has no comments, so `Proposal (Q<n>)`, `TBD` and "POC value" markers can't sit next to the numbers. Give each file a top-level `"_provenance"` object (field path → `doc`, `Proposal (Q<n>)`, `TBD` or `POC HEAD 104a2b3`). The loader ignores it; the validator checks that every non-doc value has an entry.
4. The plan's "one format throughout" applies to the `data/` tables. `tuning.tres` and `assets.cfg` are existing, separate concerns. Say so.

The user can overrule this decision (see section 8).

### 3b. Duplicate fields (acceptance check fails)

"Every number maps to exactly one field" fails in these places:

- A skill's unlock level is in both `skills[].unlock_level` and `levels[].unlock_skill_id`. Keep `skills[].unlock_level` and drop `unlock_skill_id`.
- The gear tier unlock levels (1 / 4 / 7) are in both `levels[].unlock_gear_tier` and every `items[].unlock_level`. Keep one `economy_rules.gear_tier_unlock_levels: [1, 4, 7]`. Then items carry only `gear_tier`, or `unlock_level` becomes derived and checked.
- `bosses[].red_slam_iframe_window_s = 0.4` copies the roll (`dash_duration 0.32 + dash_recovery 0.08`; `Hero.is_invulnerable()` covers the whole DASH state). If the roll changes, this value goes stale. Remove the field, and make it a rule the boss AI computes from tuning (impact lands after `red_slam_windup_s`, and a roll started in the last `dash_duration + dash_recovery` before impact is invulnerable through it). Check it with an autotest.
- Derived columns (`exp_to_next_hundredths`, `total_exp`, the rounded `weapon_hit_low` / `weapon_hit_high`) may stay for readability only if the validator recomputes all of them. Today it doesn't recompute the rounded weapon hits.

### 3c. Rulings on field placement

- **Block chip damage** (`block_damage_mult = 0.2`) moves to `data/levels.json` as `hero_combat.block_chip_mult`. It sets HP loss, so it is balance. `block_arc_deg`, `block_move_speed_mult` and `block_knockback` stay in `tuning.tres`.
- **Block gauge refill** (1 s delay, 15% every 2 s) stays in `tuning.tres` as new feel fields, as you proposed.
- **`monster_attack_duration` and `monster_attack_active_start`** are clip timings. Move them to `assets.cfg` with the other measured hit windows, not `tuning.tres`.
- **Global EXP multiplier** in `levels.progression`: accepted, with the doc wording flagged (see section 8).

### 3d. Q3 versus feedback item 2

My feedback contradicted itself. Q3 said "damage, knockback, stagger and hitstop as per-hit multipliers in data", while item 2 kept hit stop and knockback in `tuning.tres` as feel. **Ruling: only the damage multipliers (1× / 1.2× / 2.4×) go to data. Knockback, stagger, hitstop, shake and lunge stay in `tuning.tres` as feel.** Your schema already does this, so only the Q3 text in `questions.md` needs to change.

### 3e. Missing tables for scene and NPC IDs

`area_id`, `dungeon_id`, `scene_id`, `active_scenes`, `npc_id`, `giver_npc_id`, `speaker_id` and `marker_id` point at tables that don't exist. The validator resolves scenes from a hard-coded `VALID_SCENES` set, and doesn't check NPCs at all.

- Add `data/world.json` with `scenes[]` (`area_hub`, `area_1`…`area_3`, `dungeon_1`…`dungeon_3`, each with a kind, tier and display name) and `npcs[]` (`npc_old_haru`, `npc_shrine_maiden`). Markers can wait for quests in Phase 5.
- `area_hub` (rather than Q18's `hub`) is accepted because it follows the `area_` prefix rule. Update Q18's ID list to match.

### 3f. Smaller schema fixes

- **Rings.** The doc has two ring slots. Give items `slot: "ring"`, and let equip slots `ring_1` and `ring_2` accept it. Today all ring items carry `slot: "ring_1"`. The Chapter 1 active list stays `["weapon","shield","helmet","chest","boots","ring_1"]` (Proposal Q13).
- **Gilded.** `affix_count: 1` for Gilded doesn't model Q14. Mending adds one affix per mend, and a mended item becomes Gilded. Store `mends` and `affix_ids` per item instance (the save sketch already does), and drop `affix_count` from the Gilded row.
- **Shrine unlocks.** `unlocks_scene_id` invents a gate the design doesn't have (restoring a shrine is "a pure reward"). The chain is also inconsistent: `shrine_area_1` unlocks `area_2` and skips Dungeon 1, while `shrine_area_3` unlocks `dungeon_3`. Remove the field or set it to `TBD`. Area gating comes from quests in Phase 5.
- **Values with no source.** Label these with their source or `TBD`:
  - POC values copied from `tuning.tres`: monster turn 320°/s, attack range 1.5 m, cooldown 0.5 s, lunge time 0.14 s, knockback 5.0.
  - Invented values: skill wind-up, duration and knockback (Crescent 0.1 / 0.35 / 3.0 and the rest), `spawn_yaw_deg -135`, `safe_radius_m`, audio bus dB, rarity colour hex, potion and scroll sell prices.
- **Names.** Remove the hero name `"Ren"` from the save sketch; the doc doesn't name him. Make the schema's boss example `"Dungeon 1 Boss (Name Open)"` to match the draft (not "Shrine Cult Warden"). Rename the "Landing Shrine" example to a placeholder. Mark the Haru line and the quest title as example text, not content.
- **Weapon bonus reading.** You read the doc's "weapon hit +1 to +2" as +1 to the low end and +2 to the high end. That fits Q6, but the doc doesn't say it. Add it to `questions.md` as a `Proposal`.

---

## 4. Task 3: pass with fixes

Run results:

- `python -I Deliverables/tools/balance_model.py` runs (exit 0, standard library only, nothing written). Its output matches `balance_report.md` except for a UTF-8 BOM at the start of the report file.
- It reproduces 15,260 to level 10, the quest totals 6,190 / 4,620, the Area 1 margin of +20, Area 2 at level 7 and Area 3 at level 10. The story-only route reaches level 8, and coins come to 650 / 1,360 / 2,610, with the Q15 quest split summing exactly to 314 / 588 / 992.
- Changing an input works. With `--inputs` set to a copy that has Dungeon 1 clear at 1,050, or the first story quest at 360, every table updates.

Fixes:

1. **The report text doesn't follow the numbers.** The "Pacing risk confirmed … A single Level 4 death … drops the player below Level 5" bullet is fixed text. With the Dungeon 1 clear at 1,050 it prints "+170 EXP spare" and still says one death breaks it. Make the sentence conditional on the margin and the death cost.
2. **Questing EXP per minute is copied from the doc, not computed** (`questing_exp_per_min_doc`). Compute it as the area's quest EXP divided by quest minutes (5 × 11 + 8 × 8 = 119): Area 1 is 3,100 / 119 = 26.1, which matches the doc. Area 2 is 3,605 / 119 = 30.3 (doc: 32) and Area 3 is 4,105 / 119 = 34.5 (doc: 40). So the grind ratio in Area 3 is about 43%, not 37.5%, slightly above the doc's "20 to 40%". Show both, and add the gap to doc housekeeping.
3. **Area 3 has the same fragility as Area 1, but it isn't flagged.** The margin is +210, and one level 9 death costs 301, so a single death in Area 3 misses level 10 at the final clear. The table shows "0" deaths survived but no warning. Flag it, and add an Area 3 deaths-survived column to the fix table.
4. **The consumables budget (605) is a plug** that makes the shop total come to the doc's 5,400. Label it that way, or derive it (for example, so many potions per area).
5. **Note that the death model is worst case.** The hero never de-levels, so a death just after a level-up costs less than 10% of the bar. The margins are therefore conservative. That is fine; just say it.
6. Option B, and the quest part of Option C, hand-adjust single quests, which Q7 rules out. See the recommendation below.

### Area 1 margin: recommendation on options A, B and C

As written, all three add 150 EXP and give the same totals: Area 1 +170 (survives one level 4 death), Area 2 level 7, Area 3 +360, chapter total 15,620. They differ in where the EXP comes from:

- **A (Dungeon 1 clear 900 → 1,050):** one number, and the quest formulas stay as they are. But Dungeon 1 would pay more than Dungeon 2 (1,000), which breaks the rising order. It also pushes Dungeon 1's rate to about 1.8× questing (the doc says about 1.4×).
- **B (+30 on each Area 1 story quest):** breaks the linear quest formula (Q7).
- **C (+15 on each Area 1 story quest, plus Dungeon 1 at 975):** keeps the dungeon order, but still breaks the formula.

**Recommendation: Option C's split, done through the formulas.** Set the Dungeon 1 clear to **975** and the **first story quest to 345** (the last stays 495, linear, rounded half up to 5). I ran this through the model:

| | Now | Recommended (story 345→495, D1 975) |
| --- | --- | --- |
| Story quest total | 6,190 | 6,300 |
| Area 1 after Dungeon 1 | 4,180 (L5, +20, 0 deaths) | 4,320 (L5, **+160**, survives one L4 death) |
| Area 2 after Dungeon 2 | 9,245 (L7) | 9,420 (L7) |
| Area 3 after Dungeon 3 | 15,470 (L10, +210, 0 deaths) | 15,655 (L10, **+395**, survives one L9 death) |
| Chapter total vs 15,260 | +1.4% | +2.6% |
| Story-only route | L8 | L8 (11,035) |

This keeps Q7 (no hand-adjusted quests) and the rising dungeon order (975 < 1,000 < 1,250), and it fixes Area 3's fragility too. It changes design numbers, so the user decides (section 8). Add it to `balance_inputs.json` as "Option D (recommended)", next to A, B and C.

---

## 5. Task 4: pass with fixes

- Every constant from section 5 of `01_understanding.md` is in the table, and engine and maths constants are excluded: **pass**.
- Destinations match the schema, and the new tuning fields are flagged: **pass**. After 3c, block chip goes to `levels.hero_combat.block_chip_mult`; note the change.
- `monster.gd` line numbers are correct at `104a2b3`. **The `hero.gd` line numbers are about 6 lines low** (they came from an earlier state of the QA edits). At `104a2b3`:

| Constant | Listed | Actual (`HEAD 104a2b3`) |
| --- | --- | --- |
| `for i in 3` (`_ready`) | 123 | 124 |
| lunge lead `- 0.03` (`_start_attack`) | 394 | 400 |
| aim-turn `0.6` (`_tick_attack`) | 454 | 460 |
| `i < 2` / `i == 2` | 461 | 467, 631, 651 |
| dash `0.35` / `0.5` (`_tick_dash`) | 495, 499 | 501, 505 |
| hurt dash cancel `0.6` (`_tick_hurt`) | 505 | 511 |
| `_arr(&"damage", i)` (`_land_hit`) | 621 | 627 |
| `_combo_timer = 1.6` | 639 | 645 |
| `Fx.shake(0.15)` (`receive_hit`) | 699 | 705 |
| death slow-mo `0.3, 1.2` (`_die`) | 747 | 753 |

- Drop the approximate `HEAD ~L…` figures for `1bb491d`; they are off by 2–3 lines.
- Add one missing constant: `hero.gd:571` in `_blade_active`, the window `a0 - 0.03 … a0 + 0.1` (a code rule tied to the baked clips).

---

## 6. Task 8: pass with fixes

- `python -I Deliverables/tools/validate_data.py` prints PASS (exit 0). All 9 files parse.
- I tested the validator on scratch copies (`Deliverables/` was not changed):

| Change | Result |
| --- | --- |
| Duplicate skill ID | FAIL, reported (good) |
| Unknown `loot_table_id` | FAIL, reported (good) |
| JSON syntax error | FAIL, reported (good) |
| Unknown companion `npc_id` | **PASS (missed)** |
| Missing `area_id` field | **Python `KeyError` traceback**, not a FAIL report |
| Boss 1 HP changed from 1,800 to 1,900 | **PASS (missed)** |

Fixes:

1. **Report missing fields.** Use `.get()` or a required-fields list per table, so missing fields print as FAIL lines instead of a traceback.
2. **Resolve every reference against data:** scenes and NPCs from `world.json` (3e), statuses, items, loot tables, skills and affixes. Remove `VALID_SCENES` from the code.
3. **Check design numbers.** "Numbers match the design doc exactly" is an acceptance check, but only the level table is checked today. Add a small expected-values table in the validator for tier A/B/C stats, bosses, skills (level, multiple, MP, cooldown), status effects, the healer, prices, potions and bags. Add invariants: red slam ≈ 30% of HP at the recommended level (22/74, 30/98, 34/114), and caster and minion values derived from their tier per Q8.
4. **Provenance.** Add `_provenance` per file (3a) and check that every non-doc value has an entry. Values with no label in the files today:
   - minion damage (2–3 / 3–5 / 5–7; the doc gives only HP at 40%)
   - the "Bound Shade" minion name
   - potion and scroll sell prices
   - skill wind-up, duration and knockback fields, which are labelled `TBD` only in the README
5. Apply the Task 2 fixes: drop the duplicates (3b), the ring slot and Gilded changes, and the shrine `unlocks_scene_id` (3f).

`data_draft/README.md` is a useful provenance list. Keep it, and generate it from `_provenance` once that exists.

---

## 7. Can Tasks 5, 6, 7, 9 and 10 start?

Yes, all of them, with these conditions. Code facts come from `HEAD 104a2b3`, which is stable now that the QA work is committed.

| Task | Start? | Conditions |
| --- | --- | --- |
| 5 Command layer | **Yes, now** | Include Revision 4's inputs: `KEY_Q` attack-set switch, `[` / `]` move speed (debug only), and attack or block buffered through an uninterruptible roll. List `qa_run.gd` as another command producer next to the autotest and the benchmark. |
| 6 Block gauge spec | **Yes, now** | Use `hero_combat.block_chip_mult` in data (3c). Make the gauge's drain, refill and empty rule independent of block move speed, which is 0 at `HEAD 104a2b3` and 35% in the design, pending Q1. Layer the gauge on the shield-disc hit test (Proposal Q1). |
| 7 Autotest plan | **Partly** | Inventory the existing checks now, against `autotest.gd` at `104a2b3` (README line 29 says 123; state how you counted). Write the new checks for commands and the block gauge after drafts of Tasks 5 and 6 exist. |
| 9 Area 1 quests | **Yes, now** | Write structure, objectives, minutes and dialogue now. Take quest EXP from the balance model, and re-run it after the user rules on the Area 1 fix; mark the EXP column "pending margin decision". Coins (314 split) don't change. Leave the aunt's death, what hit the Earth, the maiden's name and the boss looks Open. |
| 10 Asset briefs | **Yes, now** | No dependency on Wave 1. Spend nothing. |

Revise Task 8 after the Task 2 fixes. Mark every fixed file `Needs Claude review` again, each with a changelog entry.

---

## 8. Decisions still needed from the user

| # | Decision | Claude's recommendation | Why it is the user's |
| --- | --- | --- | --- |
| 1 | **Q1, Revisions 1–4 against the design:** 1.5 m fully invulnerable roll (design: 3 m, 0.30 s), uninterruptible roll, shield-disc hit test (design: 150° arc), block standing still (design: 35% speed, now committed), camera zoom, move speed 3.0 (design: 4.2) | Keep the roll, the shield-disc test and the clip-measured hitboxes, and update the doc. Zoom becomes a dev tool. Settle move speed in Phase 5. Block speed is ready for a ruling now that Revision 4 is committed. | Overrules the design doc |
| 2 | **Finisher (`sw_cut3`)**: 26.9° arc and 0.68 m reach, against the design's 170° and 1.80 m | Decide before Phase 3 packs: re-bake hit 3 as a wide sweep, or keep the chop and change the design | Combat feel against the design doc |
| 3 | **Area 1 margin fix** (section 4) | First story quest 345, Dungeon 1 clear 975 (fixes Area 3 too) | Changes design numbers |
| 4 | **Doc wording and total corrections:** quest totals 6,190 / 4,620 / 15,470 (or the new totals after #3); global EXP multiplier moves to `levels.progression`; "15 minutes per area"; rune respec and skill reset left out of Chapter 1 sinks; questing rates 32/40 → 30/35 | Approve | Edits the source of truth |
| 5 | **Q13**, Chapter 1 gear slots | Weapon, shield, helmet, chest, boots, one ring; the shield gives max HP like armour | Open in the doc |
| 6 | **Q14**, rarity and Kintsugi | Affix count by rarity, Gilded on mend, mend cost 25/50/100%, 5-affix pool | Proposal in the doc |
| 7 | **Q16 / Q17**, fashion sources, currency name, shared or split inventory | Fashion from quests and bosses only; one coin unit; one shared bag of 20 to 29 slots | Open in the doc |
| 8 | **Q18**, names and Dungeon 1 reward | Placeholder IDs now; the first readable Leaf as the Dungeon 1 reward | Open lore |
| 9 | **Q5**, Whirlwind and Ground slam radii, Shield Counter length and shape | 2.0 m / 2.8 m; 0.45 s, 90° cone, 1.6 m | Open in the doc |
| 10 | **Data format** | JSON for `data/`, `.tres` for feel (decided in 3a) | Claude's call; the user can overrule |

Q8 (elite) stays deferred and needs nothing now. Q2–Q4, Q6, Q7, Q9–Q12, Q15 and Q20 can stay `Proposal`. The rulings in 3c and 3d are Claude's and need no user decision.
