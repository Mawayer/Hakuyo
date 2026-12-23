# Region 1 Content Verification Checklist

Verified programmatically across `npcs.json`, `dialogue/*.json` (8 files, 80 nodes, 164 lines), `shops.json`, `quests.json`, `items.json`, `recipes.json`, live `data/{quests,dungeons,levels,monsters}.json`, `config/tide_cave.cfg`, and `Deliverables/astra/42b-region1-perf/markers.csv`.

---

## 1. Referential Integrity (Every Referenced ID Exists)

- [x] **All 8 NPC IDs** (`npc_old_haru`, `npc_shiori`, `npc_sachi`, `npc_ren`, `npc_yuzu`, `npc_issei`, `npc_fallen_knight`, `npc_fallen_swordsman`) exist in `npcs.json` and match their respective `dialogue/<npc_id>.json` file.
- [x] **All NPC & Statue map spot IDs and coordinates** (`N1`, `N2`, `N3`, `N4`, `N5`, `N6`, `TC`, `R1`, `G`, `D`, `Q2`) exist verbatim in `Deliverables/astra/42b-region1-perf/markers.csv` with identical `[x, y, z]` coordinates.
- [x] **All 13 Quest IDs** (`quest_story_a1_01`..`05`, `quest_side_a1_01`..`08`) exist in `quests.json`, match `data/quests.json` on `title`, `kind`, `order`, `rewards.exp`, and `rewards.coins`, and are referenced by their giver NPC's `opens_quests` list.
- [x] **All Quest prerequisites** (`prereqs`, `prereqs_started_or_done`), `giver_id`, `turnin_id`, and `talk_npc` targets resolve to valid quest/NPC IDs.
- [x] **All Quest map markers & combat targets** (`B0`, `L1`–`L3`, `N1`–`N6`, `Q2`, `TC`, `1A`–`1D`, `2A`–`2C`, `3A`–`3D`, `4A`–`4D`, `4B3U`, `4D1E`) exist verbatim in `markers.csv` with exact coordinates.
- [x] **All Dungeon references** (`tide_cave` in `npcs.json`, `shops.json`, `quests.json`, `recipes.json`, and `dialogue/npc_shiori.json`) exist in live `data/dungeons.json`.
- [x] **All Shop references** (`shop_old_haru` in `npcs.json` and `dialogue/npc_old_haru.json`) exist in `shops.json`, and its `owner_npc_id` (`npc_old_haru`) and `map_spot_id` (`N1`) exist.
- [x] **All 80 dialogue nodes across 8 files** are reachable from `entry_rules` (or dungeon `combat_bark`/`echo` triggers), every choice `next` target exists (or is `null`), and every choice `action` references an existing quest, shop, or dungeon ID.
- [x] **All 6 crafting recipes** in `recipes.json` reference valid `output_id` and `ingredients[].item_id` entries in `items.json`.

---

## 2. Reward & Shop Item Integrity (Every Item Exists)

- [x] **All 73 item IDs** referenced across `quests.json` (`rewards.items`, `rewards.class_items`, `steps[].step_grants`, `collect` objectives), `shops.json` (`tabs[].items`, `services.bag_upgrades`, `services.t3_reforge`), and `recipes.json` exist in `items.json`.
- [x] **All 7 Region 1 quest items** (`qitem_ferry_tag`, `qitem_cargo_crate`, `qitem_indigo_cloth`, `qitem_offering_bell`, `qitem_torn_page`, `qitem_censer_shard`, `qitem_warden_cord`) + `item_leaf_01` have `bag_slots: 0`, `sellable: false`, `discardable: false` (`D157`).
- [x] **All Region 1 shop consumables, food, gathering materials, bags, gear, and cosmetics** exist in `items.json`:
  - Potions & scrolls: `pot_hp_small` (`4` c), `pot_hp_medium` (`10` c), `pot_hp_large` (`20` c), `pot_seafoam_draught` (`12` c), `item_checkpoint_scroll` (`15` c).
  - Food: `food_dried_kelp_cake` (`5` c), `food_salted_pine_skewer` (`8` c).
  - Gathering materials: `mat_dusk_sage` (`4` c), `mat_pine_wood` (`4` c), `mat_basalt_ore` (`12` c) — matching `markers.csv` gather `item_id`s verbatim and verified arbitrage-free.
  - Bag upgrades: `bag_ferry_satchel` (`75` c), `bag_cedar_pack` (`150` c), `bag_keepers_trunk` (`300` c).
  - T3 Reforge inputs, outputs, and `mat_shrine_iron_ingot` discount (`-50` c, max 2) all resolve in `items.json`; Weapon (`600` c) + Secondary (`400` c) = `1,000` c (`D130`).
  - Cosmetics: `cos_pine_cape` (S8), `cos_woven_rain_kasa` (`180` c), `cos_dockworker_mantle` (`220` c), `cos_shrine_keepers_coat` (`300` c) — all zero-stat (`D149`).
- [x] **Exactly 2 free Region 1 armor slots (`D67`/`D146`):** Verdant Driftwood **Boots** (`quest_story_a1_02`) and Verdant Driftwood **Gloves** (`quest_story_a1_03`, replacing old Ring).

---

## 3. Weapon Progression Gate Check (No Class Weapon Before Quest 2)

| Quest | Order / Availability | Reward / Step-Grant Items | Grants Class Weapon or Shield? |
| --- | --- | --- | :-: |
| `quest_story_a1_01` (*Haru's Fine*) | Story 1 (Bare fists) | `2× pot_hp_small` | **NO** |
| `quest_side_a1_01` (*Driftwood Salvage*) | Side (Zone A1) | `1× pot_hp_small` | **NO** |
| `quest_side_a1_02` (*West Cliff Tent Raid*) | Side (Zone A1) | `1× pot_hp_small` | **NO** |
| `quest_story_a1_02` (*The Ruined Shrine*) | **Story 2 (Pine Shore Shrine)** | Step `choose_class` (`Q2`/`G`/`D`): `wpn_t1_pike` + `sec_t1_kite` (Guardian) OR `wpn_t1_twin_blades` (Duelist); Turn-in: Verdant T1 Boots | **YES — First & earliest weapon grant (at Shrine)** |
| `quest_story_a1_03`..`05` & `S3`..`S8` | Post-Quest 2 | Gloves, potions, scrolls, `cos_pine_cape`, `item_leaf_01`, T2 weapon awakening in `quest_story_a1_05` at Boss 1 `45% HP` | Allowed (post-Q2) |

- [x] **Verified:** Zero quests, zero steps, and zero shop tabs grant or sell any weapon, shield, or class armor before `quest_story_a1_02` at Pine Shore Shrine (`Q2`). Haru's `gear` tab stays locked until `quest_story_a1_02` completes (`D64`).
- [x] **Verified:** `quest_side_a1_08` (*Headland Warden*) strictly targets `4D1E` in Pack `4D` and excludes Pack `3D` (`"exclude_pack_ids": ["3D"]`).

---

## 4. Dialogue, Tone & Math Checks

- [x] **All 5 branching states present per NPC file:** `greeting`, `quest_offer`, `in_progress`, `done`, `repeat` across all 8 files.
- [x] **Line length `< 90` characters:** Verified across all 164 dialogue lines, all placeholder variants, all choice labels (max observed: **83 characters**), and all 41 NPC `greeting_lines`/`idle_barks` (max observed: **65 characters**).
- [x] **Opening story placeholders marked:** All 5 lines depending on the undecided opening premise (aunt's passage vs broken world) carry `"placeholder": true`, `"placeholder_key": "story_opening_undecided"`, `[OPENING PLACEHOLDER]` text prefix, and both short draft variants (`aunt_passage` / `broken_world`).
- [x] **Lore & canon checks (`01-story-and-lore.md`, `lore-alignment-2026-12-21.md`):**
  - Zero occurrences of `"the Unwritten"`, `"Spirit bar"`, `"Reforming"`, `"Lancer"`, or `"buckler"`.
  - Hero is never called a knight; cultists are never explained.
  - Zero blanked `— — —` text inside actionable quest step labels (`D99`).
  - Guardian statue references `Guard` and `Step Back` (never roll); Shiori's R6 warning has class-aware variants for Guardian and Duelist.
- [x] **EXP total reaches Level 5:** `1,825` (Story) + `1,275` (Side) + `975` (Tide Cave first clear) + `464` (223 normal + 3 Elite kills) = **`4,539 EXP`** (Level 5 starts at `4,160`, leaving `+379 EXP` margin; even zero-extra-kills reaches `4,269 EXP`, still Level 5).
- [x] **Coin math balanced by Level 5:** `152` (Story) + `162` (Side) + `120` (Boss 1) + `~280` (kills) + `~30` (junk) = **`~714–744` coins**, comfortably covering T1 gear (`50`/`90` c), Bag #1 (`75` c), T1 mends, supplies, and entering Level 5 with `~447–487` c toward Bag #2 (`150` c) and T2 Cedar gear.
