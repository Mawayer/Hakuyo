# Pack 44 — Region 1 Content Data (The Dusk Coast & Tide Cave)

Ready-to-load JSON data tables for all Region 1 NPCs, branching dialogues, Old Haru's shop/services, and all 13 Region 1 quests, matching `scripts/core/data_db.gd` and `data/*.json` conventions (`_provenance` block, tab indentation, top-level ID-keyed dictionaries, integer whole numbers).

No live game files were modified, git was not run, and Godot was not launched.

---

## 1. Files Included

| File | Purpose | Loader Target / Compatibility |
| --- | --- | --- |
| [`npcs.json`](npcs.json) | All 8 interactive Region 1 NPCs and statues (`Old Haru`, `Shiori`, `Sachi`, `Ren`, `Yuzu`, `Issei`, `Fallen Knight`, `Fallen Swordsman`): IDs, display names, roles, exact `markers.csv` spot IDs & `[x, y, z]` positions, models, portraits, clips, greeting lines, idle barks, and opened shops/dungeons/quests. | Drop-in for `res://data/npcs.json` (`DataDB.table(&"npcs")`) |
| [`dialogue/`](dialogue/) | 8 per-NPC branching dialogue JSON files (`npc_old_haru.json`, `npc_shiori.json`, `npc_sachi.json`, `npc_ren.json`, `npc_yuzu.json`, `npc_issei.json`, `npc_fallen_knight.json`, `npc_fallen_swordsman.json`) with `entry_rules`, `greeting` / `quest_offer` / `in_progress` / `done` / `repeat` nodes, player choices, engine action hooks, Shiori's combat barks, and the fallen warriors' Tide Cave awakening echoes. | Drop-in for `res://data/dialogue/<npc_id>.json` |
| [`shops.json`](shops.json) | Old Haru's full Region 1–Chapter 1 merchant catalog (`Supplies`, `Bags`, `Gear`, `Reforge`, `Keepsakes`) plus structured `services` (`bag_upgrades` `75/150/300`, `t3_reforge` `600` weapon / `400` secondary / `250` armor, and `camp_pot_crafting`). | Drop-in for `res://data/shops.json` (`DataDB.table(&"shops")`) |
| [`quests.json`](quests.json) | All 5 Region 1 story quests (`quest_story_a1_01`..`05`) and 8 side requests (`quest_side_a1_01`..`08`) with givers, turn-ins, unlocks, ordered steps, typed objectives with counts & target IDs, exact `markers.csv` map markers, and rewards. | **100% drop-in superset** of existing `res://data/quests.json` (preserves `title`, `kind`, `order`, `rewards.exp`, `rewards.coins` for `PlayerProgress` & `SkillCatalog`) |
| [`items.json`](items.json) | Supporting 73-item Region 1 registry (potions, food, scrolls, gathering & monster materials, junk, 3 bag upgrades, T1/T2/T2+/T3 gear & weapons, cosmetics, `item_leaf_01`, and 7 quest items) so every ID referenced in `shops.json`, `quests.json`, and `recipes.json` resolves cleanly. | Reference / starter table for `res://data/items.json` (reconcile IDs with parallel `claude/inventory-gear` PR) |
| [`recipes.json`](recipes.json) | Supporting 6 light-crafting recipes (`D161`) usable at Old Haru's camp pot and lit Shrines. | Drop-in for `res://data/recipes.json` |
| [`economy_and_exp_notes.md`](economy_and_exp_notes.md) | Step-by-step Level 5 (`4,539 EXP`) pacing walkthrough, Region 1 coin earning & spending ledger, and anti-arbitrage proof for convenience shop prices. | Reference doc |
| [`checklist.md`](checklist.md) | Verified cross-reference, reward-item, pre-Quest-2 weapon gate, line-length, and lore-compliance checklist. | Verification report |

---

## 2. Data Format Notes

- **Top-level convention:** Every JSON table begins with `_provenance` (`source`, `decisions`, `notes`) and stores records in an ID-keyed dictionary (`npcs`, `shops`, `quests`, `items`, `recipes`), matching `data/dungeons.json`, `data/monsters.json`, and `data/quests.json`.
- **Whole numbers vs. floats:** All counts, EXP values, coin prices, and level requirements are integers so `DataDB.whole()` preserves them cleanly; fractional rates (`buyback_rate: 0.25`, `drop_chance: 1.0`, `crit_rate: 0.02`, coordinates) use floats.
- **Dialogue schema (`dialogue/<npc_id>.json`):**
  - `entry_rules`: ordered array of `{"if": {<conditions>}, "node": "<node_id>"}` evaluated top-to-bottom on pressing `F`.
  - `nodes.<node_id>`: `state` (`greeting` | `quest_offer` | `in_progress` | `done` | `repeat` | `echo` | `combat_bark`), optional `quest_id`, `portrait`, `lines[]`, and `choices[]`.
  - Each line object has `text` (strictly `< 90` chars; max 83) and `placeholder` (`bool`). Story-opening-dependent lines additionally carry `"placeholder_key": "story_opening_undecided"` and `"placeholder_variants": {"aunt_passage": "...", "broken_world": "..."}`.
  - Choice `action` strings use simple colon-delimited tokens (`accept_quest:<id>`, `complete_quest:<id>`, `advance_quest:<id>:<step_id>`, `open_shop:<id>`, `open_crafting:<station>`, `open_dungeon_gate:<id>`, `start_class_trial:<class>`, `lock_class:<class>`, `end_class_trial`), with `|` chaining when a turn-in also opens a shop.
- **Quest objective types (`quests.json`):** `clear_pack`, `kill_encounter`, `kill_pack_member`, `kill_boss`, `collect`, `interact_lantern`, `interact_prop`, `interact_sequence`, `talk_npc`, `class_choice`, `enter_dungeon`.

---

## 3. Choices Made Independently

1. **Old Haru is both Old Haru and the Region 1 shopkeeper (`D162`, `markers.csv`):** Canon (`01-story-and-lore.md`, `05-progression.md`, `D162`) and `markers.csv` (`N1` `role: "shop"`) define Old Haru as the sole merchant in Region 1; no 7th villager shopkeeper exists on the map or in `17-npcs/`. Accordingly, `npc_old_haru` owns `shop_old_haru` (unlocking after Q1) with all merchant stock and services in one clean shop table.
2. **Included the two Pine Shore Shrine statues in `npcs.json` and `dialogue/`:** In addition to the 6 human/spirit NPCs (`N1`–`N6`), `npc_fallen_knight` (`G`) and `npc_fallen_swordsman` (`D`) from `markers.csv` and `D163` are authored as `class_statue` NPCs so Quest 2's trial bout, permanent class choice, and Tide Cave R2/R6/R7 awakening echoes load from the exact same NPC/dialogue pipeline.
3. **Reconciled `Salted Pine Skewer` and gathering materials in `shops.json` with `D159`/`D161`:** `D159` marks `Salted Pine Skewer` as craft-only ("Not sold"), while this task brief explicitly asks for `Salted Pine Skewer`, food, and gathering items in `shops.json`. Both are stocked in Haru's `supplies` tab (`food_dried_kelp_cake` `5` c, `food_salted_pine_skewer` `8` c, `mat_dusk_sage` `4` c, `mat_pine_wood` `4` c, `mat_basalt_ore` `12` c) with `"canon_note"` annotations and anti-arbitrage pricing so gathering and camp-pot crafting always save significant coins (`4 Ore + 2 Wood = 56 c > 50 c` T3 ingot discount and `> 18 c` ingot sell value). Code can keep them or toggle them off in 1 line if Lior prefers strict `D159`.
4. **Added `items.json` and `recipes.json` alongside the requested files:** Because `data/items.json` is not yet merged on `main` (`claude/inventory-gear` is building it in parallel), including a self-contained `items.json` (73 items, with `legacy_alias` tags for `equipment.gd`'s old `item_t1_*` constants) and `recipes.json` (6 recipes) guarantees that every single referenced reward, drop, shop, and crafting ID is defined and machine-checked.
5. **Adopted `lore-alignment-2026-12-21.md` fixes in dialogue:**
   - Used **statues with rising echoes** at Pine Shore Shrine (matching `markers.csv` `G`/`D`).
   - Replaced stale `lore_update.md` terms (`Lancer`, `buckler`, Guardian `roll`) with canon `Guardian`, `Kite Shield`, and `Step Back`.
   - Removed all pre-`D112` Shiori Spirit-bar / Reforming mentions.
   - Provided class-aware R6 shrine boss warnings (`shrine_r6_warning_guardian` and `shrine_r6_warning_duelist`) alongside Shiori's canon lines from `shiori_companion.gd`.
6. **Placeholder tagging for the undecided story opening (`D116`):** Marked all 5 opening-dependent lines (3 in Old Haru's greeting, 1 in Shiori's Q4 hand-off, 1 in Ren's S1 offer) with `"placeholder": true`, `[OPENING PLACEHOLDER]` prefix, and both `< 90`-char draft variants (`aunt_passage` and `broken_world`) so the opening can be switched cleanly once Lior decides.
7. **Side-quest unlock pacing (`prereqs_started_or_done`):** Allowed `S1` (Ren) and `S2` (Yuzu) to open as soon as `quest_story_a1_01` is started (and `S5` while `quest_story_a1_03` is active) so players can clear a zone's story and side objectives in one natural loop without forced backtracking, while keeping `S3`/`S4` gated behind `quest_story_a1_02` (after acquiring steel) and `S7`/`S8` gated behind `quest_story_a1_04` (after reaching Sea-Gate).
8. **Portrait paths for newer NPCs:** `portrait_haru_dry.png`, `portrait_haru_quiet.png`, and `portrait_maiden.png` exist on `main`; placeholder paths `portrait_{sachi,ren,yuzu,issei,echo_knight,echo_swordsman}.png` follow the exact same `res://assets/portraits/` naming convention for Astra's P1 portrait batch (`plan.md §14`).
