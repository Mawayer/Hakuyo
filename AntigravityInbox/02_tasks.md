# Tasks for Antigravity

These tasks prepare Phase 1 (Foundation) and the data layer of the project plan, plus groundwork for Phases 3–5. They are design, data and analysis work. None of them changes the game.

Do them in order; tasks 1–4 come first. Tasks 5–10 can run in any order after task 2.

## Rules for every task

- **Where to write.** Only the output files each task names, all under `Deliverables/`. Never write to `scripts/`, `scenes/`, `config/`, `assets/`, `docs/`, `tools/`, `project.godot`, `README.md` or `AntigravityInbox/`.
- **Files being edited by another session.** The QA session has uncommitted edits to `README.md`, `config/tuning.tres`, `docs/QA_REPORT.md`, `scripts/actors/character_visual.gd`, `scripts/actors/hero.gd`, `scripts/core/autotest.gd`, `scripts/core/combat_tuning.gd`, `scripts/core/game.gd`, `scripts/core/qa_run.gd` and `scripts/ui/hud.gd`. Read only.
- **Git.** No commit, stage, stash, checkout, reset or branch change.
- **Godot.** Don't launch Godot. Never run `--measure-hits`, `--bake-moves` or the Movement Lab save: they write into `config/`.
- **Code proposals.** Any code you propose goes under `Deliverables/proposals/` with the extension `.gd.txt`, so Godot never loads or compiles it.
- **Citing state.** Every fact about the code says whether it comes from `HEAD (<hash>)` or the `working tree (uncommitted)`. Cite function names alongside line numbers.
- **Labels.** Use the answers in `01_feedback.md` as `Proposal (Q<n>)`. Anything still missing is `TBD`, with a question added to `Deliverables/questions.md`. Never invent lore that the design doc marks Open.
- **Review gate.** When a task is done, add or update its row in `Deliverables/README.md` with status `Needs Claude review`. Claude reviews every deliverable before anything moves into the game. Don't start a task that depends on an unreviewed one unless it says it may.
- **No spending.** No Meshy or Nano Banana credits.

## Task 1: Fix the first deliverables

- **Goal:** apply the feedback in `AntigravityInbox/01_feedback.md`.
- **Inputs:** `01_feedback.md`, your three deliverables, `git diff --stat`, `git show HEAD:README.md`, `git show HEAD:config/tuning.tres`.
- **Output (edit in place):** `Deliverables/01_understanding.md`, `Deliverables/conflicts.md`, `Deliverables/questions.md`, `Deliverables/README.md`.
  - **State.** Label every fact `HEAD 1bb491d` or `working tree (uncommitted)`. Rewrite the autotest line to say the 123 checks and the rooted block are uncommitted QA work.
  - **Data placement.** In section 3 of `01_understanding.md`, move balance values out of `tuning`, as feedback item 2 says.
  - **Conflicts.** Split `conflicts.md` into three sections: planned changes (with plan row numbers), real divergences, doc housekeeping. Add the finisher reach/arc and roll-vs-slam rows. Remove the content-minutes row and add a doc wording note instead.
  - **Questions.** Turn each question into: the question, Claude's proposal, and the status `Proposal` or `Needs user decision`. Questions 1, 13, 14, 17 and 18 touch Open items, so they need the user's decision.
  - Add a short changelog at the bottom of each edited file.
- **Acceptance checks:**
  - No sentence says the 123 checks or `block_move_speed_mult = 0.0` are in `1bb491d`.
  - `conflicts.md` has exactly the three sections, and every planned-change row cites a plan row number.
  - No balance value (respawn, potion cooldown, status, EXP rules) remains listed under `tuning`.
  - Question 19 is closed as a doc wording note.

## Task 2: Data layer schema and file format

- **Goal:** one schema proposal for every Phase 1–4 data table (project plan rows 2–3, the "Planned data files" table).
- **Inputs:** design doc; project plan; `scripts/core/combat_tuning.gd` (the current `CombatTuning` fields; working tree and HEAD); `config/assets.cfg`; `scripts/core/asset_config.gd`; your corrected `01_understanding.md` section 3.
- **Output:** `Deliverables/data_schema.md`, containing:
  1. **File format.** A recommendation between typed `.tres` custom Resources and JSON, with pros and cons for: F6 live reload, diff-friendliness, MMO-readiness (engine-neutral), validation, and editing by hand. Pick one, but mark it as needing Claude's decision.
  2. **Tables.** For each table (`levels` with a `progression` section, `skills`, `monsters`, `bosses`, `status`, `companions`, `items`, `loot`, `quests`, `dialogue`, `shrines`, `settings`), give its path, each field's name, type and unit, an example row, and which fields are IDs or references to other tables.
  3. **IDs.** ID rules: lower snake case, prefix per type (`mon_`, `skill_`, `item_`, `quest_`, `npc_`, `shrine_`, `area_`), never reused, never renamed.
  4. **The `CombatTuning` split.** A table listing every current `CombatTuning` field with its destination: stays in `tuning.tres` (feel), moves to a data table (say which), or removed by the design.
  5. **Save format.** A save-state sketch: what the autosave stores, using IDs and plain values only.
- **Acceptance checks:**
  - Every number in the design doc's Hero and combat, Skills, Monsters, Progression and Items sections maps to exactly one field.
  - Every `CombatTuning` field appears in the split table.
  - No balance field is left in `tuning.tres`.
  - Each table has an example row with real design numbers.

## Task 3: Balance model script and report

- **Goal:** a repeatable check of the level 10 model, so any number change can be re-verified (plan risk "Balance drift").
- **Inputs:** design doc (Progression, Monster tiers, Bosses, Items and economy); `01_feedback.md` (the pacing findings, Q7, Q15).
- **Output:**
  - `Deliverables/tools/balance_model.py`: standard library only, no network. All inputs sit as constants at the top or in `Deliverables/tools/balance_inputs.json`.
  - `Deliverables/balance_report.md`: the script's output, pasted.
- **The script computes:**
  - the level table (EXP to next, HP, MP, weapon hit low and high, both raw and rounded)
  - the quest EXP lists (story and side, rounded half up to 5)
  - EXP per area: before the dungeon, after the clear, the level reached, and the margin over the threshold
  - the death penalty at each level, and how many deaths each area's margin survives
  - the story-only route's final level
  - coin income per area (kills at 60%, boss coins, quest coins split per Q15) against the cost of everything on sale
  - the grinding vs questing EXP-per-minute ratio, with the level-gap rule applied
- **Proposed fix:** at least two options to give Area 1 a margin of at least one level-4 death (131 EXP), for example raising the early story quests or Dungeon 1's clear EXP. Show the knock-on effect on totals and on Areas 2 and 3.
- **Acceptance checks:**
  - It runs with `python -I Deliverables/tools/balance_model.py`.
  - It reproduces 15,260 total to level 10, 6,190 / 4,620 quest EXP, the Area 1 margin of 20, and Area 2 and 3 levels 7 and 10.
  - Changing one input and re-running updates the report.

## Task 4: Hard-coded constants inventory

- **Goal:** list every gameplay number that lives in code, so Phase 1 can move it into data (plan rows 2 and 8).
- **Inputs:** every file under `scripts/` (read only), at HEAD and in the working tree.
- **Output:** `Deliverables/constants_inventory.md`. One table: file, function, line (state which tree), current value, meaning, proposed destination (tuning field / data table field / stays as a code rule), and priority for Phase 1 (must / later).
- **Covers at least:** `hero.gd`, `monster.gd`, `fx.gd`, `sfx.gd`, `controls.gd`, `hud.gd`, `camera_rig.gd`, `game.gd`, `combat_math.gd`, `arena.gd`.
- **Acceptance checks:**
  - Every constant you listed in section 5 of `01_understanding.md` is in the table.
  - Each row's destination matches a field in `data_schema.md` (task 2 may still be under review; note any mismatch).
  - Pure engine and maths constants (for example `PI` or vector axes) are excluded.

## Task 5: Command layer design (plan row 1)

- **Goal:** design the split of input from simulation: keys and AI send the same commands into one combat core. This is a design only; no change to the game.
- **Inputs:** `scripts/actors/hero.gd`, `scripts/actors/monster.gd`, `scripts/core/game.gd`, `scripts/core/controls.gd`, `scripts/ui/movement_lab.gd`, `scripts/core/autotest.gd` (how tests drive the hero today); design doc MMO-ready rules; project plan "Technical architecture".
- **Output:**
  - `Deliverables/command_layer_design.md` containing:
    - every place that reads input or mutates gameplay state from input, with file, function and line
    - a command list (move, aim, attack, block start/stop, dodge, skill slot, potion, interact) with fields and timing (per physics tick, buffered)
    - who produces commands (player input, monster AI, autotest, autopilot/benchmark) and who consumes them
    - how debug keys stay outside the core
    - a migration order in small steps, each keeping the autotest green
    - the risks to feel (input buffer, cancel windows, 120 Hz physics)
  - Optional sketches: `Deliverables/proposals/command.gd.txt` and `Deliverables/proposals/player_input.gd.txt`.
- **Acceptance checks:**
  - Every `Input.` call in `hero.gd` and every gameplay-changing key in `game.gd` maps to a command or is listed as debug-only.
  - The autotest and benchmark can drive the hero through commands alone.
  - Each migration step names which autotest checks cover it.

## Task 6: Block gauge spec (plan row 5)

- **Goal:** a buildable spec for the gauge-only block.
- **Inputs:** design doc "Block" and "Resources"; Q4, Q13 and the Q1 note in `01_feedback.md`; the block and shield-disc code in `hero.gd` and `monster.gd` (read only).
- **Output:** `Deliverables/block_gauge_spec.md`, covering:
  - the state machine: raise, hold, blocked hit, empty, refill
  - drain per Q4, refill (15% every 2 s after 1 s), the empty-gauge rule, chip damage
  - how the gauge combines with the shield-disc hit test
  - what changes when max HP changes (level up, gear)
  - HUD bar: position beside the HP bar, colours, and empty/refill feedback
  - SFX and FX events needed
  - new data fields (cross-checked with task 2)
  - a list of new autotest checks, each with setup, action and expected result
- **Acceptance checks:**
  - Worked examples at level 1 (gauge 100) against a tier A swipe of 3–5 and the Dungeon 1 boss swipe of 8–12, showing hits until empty and the time to refill.
  - At least 6 autotest checks listed.
  - No perfect-block behaviour anywhere.

## Task 7: Phase 1 autotest plan (plan row 8)

- **Goal:** know in advance which checks break when Phase 1 lands.
- **Inputs:** `scripts/core/autotest.gd` (working tree, read only, and HEAD); plan rows 1–8; tasks 5 and 6.
- **Output:** `Deliverables/autotest_phase1_plan.md`. A table of every existing check (name or message, what it asserts, which numbers it depends on) and its fate under Phase 1: unchanged, new expected value, rewritten, or removed. Then a list of new checks: level 1 numbers, block gauge, commands, data loading, ID uniqueness, data validation (missing fields, unknown references).
- **Acceptance checks:**
  - The check count in your table equals the number of checks in the working-tree `autotest.gd`; state how you counted.
  - Every Phase 1 plan row has at least one check.

## Task 8: Draft data tables for Phase 1–4 content

May start once task 2 is written; it is revised after Claude's review of task 2.

- **Goal:** fill the tables with the design's numbers, in task 2's schema.
- **Inputs:** `data_schema.md`, the design doc, `01_feedback.md`, `balance_report.md`.
- **Output:** `Deliverables/data_draft/`, one file per table in the format task 2 recommends (JSON if undecided):
  - `levels` (L1–10 plus the progression rules)
  - `skills` (all 7)
  - `monsters` (the tier A/B/C melee swiper, caster, summoner and minion; elite as a disabled placeholder)
  - `bosses` (3)
  - `status` (3)
  - `companions` (healer)
  - `items` (potions, tier 1–3 gear for the Chapter 1 slots per Q13, bags, Checkpoint Scroll)
  - `loot` (per Q16)
  - `shrines` (per Q18 IDs)

  Add `Deliverables/data_draft/README.md` listing every `Proposal (Q<n>)` and `TBD` value.
- **Acceptance checks:**
  - Every file parses.
  - All IDs are unique across files, and every reference resolves.
  - A short validator, `Deliverables/tools/validate_data.py` (run with `python -I`), checks the two points above and reports pass/fail.
  - Numbers match the design doc exactly, except values marked Proposal.

## Task 9: Area 1 content outline (Phase 5 prep, plan row 23)

- **Goal:** a lore-faithful outline of Area 1's 5 story steps and 8 side requests, with Old Haru giving the first quests.
- **Inputs:** design doc "Story and lore", "World", "Quests", "Content plan"; `balance_report.md` (EXP and coins per quest).
- **Output:** `Deliverables/content/area1_quests.md`. For each quest:
  - ID, title, giver, type (kill / deliver / explore / puzzle)
  - objective and marker target
  - EXP and coins from the balance model
  - rewards, and which Leaf (if any)
  - estimated minutes
  - 2–4 sample dialogue lines in the doc's tone: dry NPC humour that goes quiet when the Leaves turn dark

  Include Haru's permit-fine opening and the route to Dungeon 1.
- **Acceptance checks:**
  - 5 + 8 quests, with no filler kill counts.
  - Minutes total about 156 with the hub share included.
  - EXP and coins match the balance report.
  - Nothing decides an Open lore question: the aunt's death, what hit the Earth, the maiden's name and boss looks stay open or are marked `Proposal`.

## Task 10: Asset briefs (no generation)

- **Goal:** ready-to-approve briefs for the next assets on the plan checklist, so each Meshy spend can be confirmed quickly.
- **Inputs:** design doc "Characters", "Look" and "Camera and scale"; project plan asset checklist and Meshy rules; `assets/SOURCES.md` (past prompts and costs).
- **Output:** `Deliverables/asset_briefs.md`, with one brief each for:
  - the caster and summoner cultists (recoloured members of the masked rig family)
  - the Dungeon 1 boss (look is Open: give 2–3 options)
  - the shrine maiden spirit
  - Old Haru

  Plus the dusk floor and backdrop texture prompts. Each brief gives: concept-image prompt (front and back), triangle budget, required clips, rig reuse plan, estimated credits using the plan's figures, and what can be recoloured instead of generated.
- **Acceptance checks:**
  - Triangle budgets fit the doc (monster about 8k).
  - Credit estimates are itemised and totalled.
  - It states plainly that nothing was generated and that every spend needs the user's confirmation.
