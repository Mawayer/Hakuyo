# Hakuyō — World & Item Systems Design Plan (Region 1 POC)

**Status:** Plan only (no code edits, no git). Targets `main` (`ff74c21`, PR #83 merged) assuming pending `docs/armor-decisions` (`PENDING.md` D146–D152) and open PRs #85–#87 (Pack 38 HUD, `K` Skill Window, `Shift` Quickening) land first. Respects every Decided entry in `Deliverables/design/game-bible/` and `docs/DECISIONS.md`; disagreements and new POC additions are marked **`Proposal`** and summarized in **§15**.

**Codebase baseline today:** Combat arena (`scenes/main.tscn`), hero (`hero.gd`), monsters/archetypes (`monster.gd`), Boss 1 (`boss_bell_warden.gd`), Shiori (`shiori_companion.gd`), Tide Cave tuning (`config/tide_cave.cfg`, `tide_cave_config.gd`), 2-slot `Equipment` stub (`scripts/core/equipment.gd`), `SkillBar` + Pack 37 icons (`scripts/ui/skill_bar.gd`), and draft open-world prototype code (`Deliverables/code/open-world/`, unmerged). **Not built on `main` yet:** playable island/dungeon scenes, inventory, loot drops, potions, shop, NPCs, quests, EXP/levels, saves, gathering, or crafting.

---

## 1. Quest Items (Region 1: The Dusk Coast)

All 5 story quests and 8 side requests follow `02-world-and-map.md:78–105` and `Deliverables/design/ch1-quests/design.md`. Quest items live in a dedicated **Quest Bag tab (`0` normal bag slots)**, stack automatically, cannot be sold/discarded, and only drop/activate while their quest is active (`100%` drop rate — zero RNG grind).

| Quest | Giver | Quest Item / Interactable Needed | Source (Drop / World Pickup) | Qty |
| --- | --- | --- | --- | :-: |
| **Q1** *Haru's Fine* | Old Haru | `qitem_ferry_tag` (Wooden Ferry Tag) | `100%` drop from Pack `1B` (`2M + 1K`) after clearing `1A` | 3 |
| **Q2** *The Ruined Shrine* | Old Haru | *(None — courtyard wave + statue inspect + relight shrine)* | Pine Shore Shrine `(92, 12.5, -148)` | — |
| **Q3** *Lantern Circuits* | Old Haru | *(None — interact `F` on 3 trail lanterns at `3A, 3B, 3D`)* | Standing Stones Plateau | 3 |
| **Q4** *The Sea-Gate Watch* | Old Haru → Issei/Shiori | *(None — clear `4A/4B/4C`, light Sea-Gate warp lantern)* | Volcanic Terraces → Sea-Gate | — |
| **Q5** *Tide Cave* | Shiori | `item_leaf_01` (First Readable Leaf — goes to Leaf Archive) | Pickup behind north torii after Bell Warden (`R7`) | 1 |
| **S1** *Driftwood Salvage* | Ren | `qitem_cargo_crate` (Watermarked Cargo Crate) | World pickup (`F`): Shipwreck Beach (`1`) + south cove (`2`) | 3 |
| **S2** *West Cliff Tent Raid* | Yuzu | `qitem_indigo_cloth` (Indigo Wave Cloth) + burn banner (`F`) | `100%` drop from Pack `1C` leader (`4M`) | 1 |
| **S3** *Fallen Offerings* | Sachi | `qitem_offering_bell` (Brass Offering Bell) | `100%` drop: `2` from Pack `2A`, `1` from Pack `2B` | 3 |
| **S4** *Haru's Torn Page* | Old Haru | `qitem_torn_page` (Torn Ledger Page) | World pickup (`F`) in pine brush north of Pack `2B` | 1 |
| **S5** *The Bowed Circuit* | Old Haru | *(None — clear `3B` + clockwise `F` inspect on 3 menhirs)* | Standing Stones central circle | 3 |
| **S6** *Cove-Rim Watch* | Sachi | *(None — clear `3C` + douse violet brazier `F`)* | South Cove Rim | 1 |
| **S7** *Cinder Circle* | Issei | `qitem_censer_shard` (Spent Censer Shard) + scatter ash (`F`) | `100%` drop from Pack `4B` Tide Summoner | 1 |
| **S8** *Headland Warden* | Issei | `qitem_warden_cord` (Braided Warden Cord) | `100%` drop strictly from Pack `4D` Tide Elite (`3D` excluded) | 1 |

- **Exists today:** None on `main` (quest plan in `Deliverables/design/ch1-quests/design.md`). **Missing:** `QuestItem` pickup node, conditional drop hook in `monster.gd`, Quest Bag tab.
- **Data format:** `res://data/items.json` entries with `"category": "quest"`, `"quest_id": "quest_side_a1_03"`, `"sellable": false`.
- **Size:** `Small` (bundled into the Quest System PR) · **Build order:** PR 5 (Quests & NPCs).

---

## 2. Drops & Loot Tables (Monsters, Chests & Bosses)

Follows `05-progression.md:36–41, 71–89, 133–143`, `D7`, `D50`, `D58`, `D124`, `D126`, `D142`, `D143`, and `PENDING.md` #3–#4. **Rules:** Coins auto-collect on walk-over; item drops use `F` pickup with Hakuyō rarity leaf tint (`Blank #F2F2F2`, `Verdant #5CC975`, `Amber #F09A3E`, `Crimson #E04452`, `Gilded #F5C84B`); gear drops are **class-filtered**; **zero cosmetics drop from regular monsters (`D7`)**; **Bound Shades drop nothing (`D50`)**.

### Regular Monsters & Ordinary Chests
| Enemy / Source | Coins | Gear Drop (`70%` Blank / `25%` Verdant / `5%` Amber) | Potion Drop | Junk & Reagent (`15%` canon junk split) |
| --- | --- | --- | --- | --- |
| **Tide Cultist (`M`)** *(Tier A / A+)* | `60%`: `2` c | `3%` T1 gear *(A+: T1/T2 bridge)* | `8%`: `1×` Small HP | `10%` Salt-Worn Buckle (`3` c) · `5%` Sea-Salt Resin |
| **Breaker Crab (`K`)** *(Wild — no white leaf)* | `60%`: `2` c | `0%` *(wild animal)* | `8%`: `1×` Small HP | `15%` Crab Carapace (`3` c / cooking & tonic) |
| **Tide Caster (`C`) / Cinder Caster (`B`)** | `60%`: `2` c | `3%` T1 gear | `8%` Small *(Cave: +`2%` Med)* | `10%` Charred Bead (`4` c) · `5%` Pale Ash Pinch |
| **Tide Summoner (`U`)** | `60%`: `2` c | `3%` T1 gear | `8%` Small · `4%` Med | `10%` Censer Link (`4` c) · `10%` Pale Ash Pinch |
| **Bound Shade (`S`)** | `0` | `0%` | `0%` | `0%` *(D50)* |
| **Tide Elite (`E`)** *(`3D`, `4D`, Cave R5)* | `100%`: `4` c | `15%` T1 *(Cave R5: min Verdant)* | `25%`: `1×` Medium HP | `35%` Tide-Etched Shard (`8` c) |
| **Tier B / C Mobs (Areas 2–3 framework)** | `60%`: `4 / 7` c | `4%` T2 / `5%` T3 gear | `4%` Medium HP | `10%` Tier B/C junk (`6 / 10` c) · `5%` reagent |
| **Ordinary Dungeon Chest (`D66`)** | `100%`: `12` c | `100%`: `1×` (`50%` Blank / `35%` Verdant / `15%` Amber) | `50%`: `1×` Large HP | `0%` |

### Boss Reward Chests (Shown Odds & Pity — `D142`, `D143`, `PENDING.md` #3)
Every boss spawns a chest on **every clear** (Pack 38 `hud.gd:468–495` already built the read-only receipt UI!). The chest displays every eligible row with **live `%` (base + accumulated pity)** and **clears left until guarantee**. Pity increments per miss independently for weapon and armor, and resets to `0` on win.

| Boss (Dungeon) | First Clear (Bigger Chest) | Repeat Clear (Small Chest) | Rare Weapon Roll (Amber, 2 affixes) | Rare Armor Roll (Amber, 2 affixes) |
| --- | --- | --- | --- | --- |
| **Bell Warden** *(Tide Cave Easy, L4)* | `120` c + `1×` Amber+ T2 gear + `1×` Large HP + Leaf `01` + rare rolls | `120` c + rare rolls | **Frostleaf** / **Tidecrest Pike**: `8%`, `+4%`/miss, **certain clear 10** (dupe `+60` c) | **Sea-Gate Bulwark** / **Tidewalker Haori**: `10%`, `+5%`/miss, **certain clear 8** (dupe `+40` c) |
| **Bell Warden** *(Tide Cave Hard, L5)* | `180` c + **`+100` c** 1st-Hard bonus + rare rolls | `180` c + rare rolls | Same: `20%`, `+10%`/miss, **certain clear 5** (dupe `+60` c) | Same: `25%`, `+12.5%`/miss, **certain clear 4** (dupe `+40` c) |
| **Lantern Abbot** *(Sunken Temple, L7)* | `220` c + `1×` Amber+ T2/3 + `1×` Large HP + **`Dusk Outfit`** + rare rolls | `220` c + rare rolls | Framework (`10%`, `+5%`/miss, clear 8; dupe `+60` c) | Boss 2 Rare Helmet (`10%`, `+5%`/miss, clear 8; dupe `+40` c) |
| **Many-Masked** *(Blank Sanctum, L9)* | `400` c + `1×` Amber+ T3 + `2×` Large HP + **`Seam Weapon Skin`** + rare rolls | `400` c + rare rolls | Framework (`10%`, `+5%`/miss, clear 8; dupe `+60` c) | Boss 3 Rare Gloves (`10%`, `+5%`/miss, clear 8; dupe `+40` c) |

- **Exists today:** Pack 38 chest UI (`Deliverables/astra/38-hud/stage/hud38/hud.gd:468`), `Monster.died` signal. **Missing:** `LootRoller`, `WorldDrop` / `BossChest` scenes, pity persistence.
- **Data format:** `res://data/loot_tables.json` (`table_id`, `coins`, `rolls[]` with `item_or_pool`, `chance`, `pity_step`, `pity_cap`, `dupe_coins`). Example boss row:
  ```json
  {"table_id":"boss_bell_warden_easy","coins":120,"first_clear_items":["item_leaf_01","pot_hp_large"],"rolls":[{"slot":"rare_weapon","pool":"bell_warden_weapons","chance":0.08,"pity_step":0.04,"pity_cap":10,"dupe_coins":60},{"slot":"rare_armor","pool":"bell_warden_armor","chance":0.10,"pity_step":0.05,"pity_cap":8,"dupe_coins":40}]}
  ```
- **Size:** `Medium` · **Build order:** PR 3 (Drops, Potions & Boss Chest).

---

## 3. Potions & Consumables

Follows `05-progression.md:160–167` and `08-camera-and-controls.md:58`. **No MP potions (`05-progression.md:167` Decided).**

| Item | Effect | Hotkey & Cooldown | Stack | Shop Price | Drops / Quests / Crafting |
| --- | --- | --- | :-: | ---: | --- |
| **Small HP Potion** | Restore `+10 HP` *(+affix bonus)* | `G` (`use_potion`), shared `10 s` CD | `100` | `4` c | `8%` Tier A mobs · Q1/Q3/S1/S2/S7 · Craft #1 |
| **Medium HP Potion** | Restore `+25 HP` | `G`, shared `10 s` CD | `100` | `10` c | `25%` Elites, `4%` Tier B/C · S3/S5/S6 · Craft #2 |
| **Large HP Potion** | Restore `+50 HP` | `G`, shared `10 s` CD | `100` | `20` c | `50%` Dungeon chests, Boss 1st clear · Craft #3 |
| **Seafoam Draught** *(Proposal)* | Cleanse **Burn** + `+12 HP` | `G` (or bag click), shared `10 s` CD | `50` | `12` c | Crafted (#4); lets solo players counter Burn |
| **Salted Pine Skewer** *(Proposal)* | Out-of-combat meal: **`+5 max HP`** for `10 min` | Bag click (OOC only), `30 s` CD | `50` | Not sold | Crafted (#5); TERA-style camp buff, `0` speed creep |
| **Checkpoint Scroll** *(Decided)* | Recall to last lit shrine (blocked mid-boss) | Bag click (`2.0 s` cast), `30 s` CD | `20` | `15` c | Q4, S4, S8 · Old Haru |

- **Smart `G` slot rule (`Proposal`):** Players can pin any HP/Draught potion to the `G` HUD slot; unpinned `G` picks the **smallest owned HP potion that covers missing HP** (so a `10 HP` scratch doesn't burn a `20`-coin Large potion). `G` is rebindable (`Controls.KEYS["use_potion"] = [KEY_G]`; ignored while `T` Monster Spawner is open).
- **Exists today:** `Hero.heal()` (`hero.gd:2087`), `Hero.cleanse_burn()` (`hero.gd:2112`). **Missing:** `use_potion` action, `Hero.potion_cd`, HUD potion slot next to SkillBar, buff timer for Skewer.
- **Data format:** `res://data/items.json` (`"category": "consumable"`, `heal_hp`, `cleanse_burn`, `buff_max_hp`, `buff_duration`, `cooldown`, `ooc_only`).
- **Size:** `Small` · **Build order:** PR 3 (Drops, Potions & Boss Chest).

---

## 4. Gathering (`Proposal` — Overrides `12-roadmap.md:59` for POC)

> **Bible conflict note:** `12-roadmap.md:59` lists gathering under *"Not in Chapter 1"*. Designed below as a **lean, zero-tool-clutter POC layer** so Dusk Coast exploration feeds potions and camp food without slowing combat or breaking the `<= 35` scenery draw-call cap.

- **Interaction:** Press **`F` (`interact`)** within `1.8 m` of a sparkling node. **No equippable axe/sickle/pickaxe tools** (saves bag slots and UI bloat). Plays a `1.2 s` channel bar + short crouch/strike gesture (cancelled cleanly by moving, dodging, or taking damage). Cannot gather while `in_combat()`.
- **Region 1 Node Map (14 total nodes — `<= 3` extra `MultiMeshInstance3D` draws across the island):**

| Resource | Item ID & Stack | Spawn Zones on Dusk Coast | Node Count | Respawn | Yield per Harvest |
| --- | --- | --- | :-: | :-: | --- |
| **Herbs — Dusk Sage** | `mat_dusk_sage` (`100`) | Zone A1 Meadow (`3`: road verge, cove edge) · Zone A2 Forest (`3`: shrine paths) | `6` | `90 s` | `1–2× Dusk Sage` |
| **Wood — Pine / Driftwood** | `mat_pine_wood` (`100`) | Shipwreck & south cove beach (`2`) · Zone A2 Shrine Forest (`3`) | `5` | `120 s` | `1–2× Pine Wood` (`+20%` `1×` Sea-Salt Resin) |
| **Ore — Basalt Iron Vein** | `mat_basalt_ore` (`100`) | Zone A3 Standing Stones cliff (`1`) · Zone A4 Volcanic Terraces (`2`) | `3` | `180 s` | `1–2× Basalt Ore` |

- **Visual read:** Subtle warm cream/gold glint mote (never violet or crimson) + `[F] Gather Dusk Sage` floating prompt when in range; depleted nodes swap to a clipped stump/bare rock mesh until respawn.
- **Exists today:** None. **Missing:** `GatherNode` scene (`Area3D` + cooldown timer + mesh swap), `interact` action on `main`, channel bar widget in HUD.
- **Data format:** `res://data/gather_nodes.json` (`node_id`, `kind`, `pos`, `item_id`, `min_qty`, `max_qty`, `bonus_id`, `bonus_chance`, `respawn_s`).
- **Size:** `Small` · **Build order:** PR 7 (Gathering & Light Crafting — modular, after core world loop works).

---

## 5. Light Crafting (`Proposal` — Extends `05-progression.md:144`)

> **Bible conflict note:** `05-progression.md:144` names Kintsugi *"The only crafting"*. Kept strictly to **6 recipes, 0 profession levels, 0 failure chance**, accessed at **any lit Shrine's camp brazier or Old Haru's camp pot (`F`)** alongside Kintsugi mending.

| # | Recipe Output | Materials Required | Unlock | Economy / Gameplay Purpose |
| :-: | --- | --- | --- | --- |
| 1 | **`2×` Small HP Potion** | `2× Dusk Sage` + `1× Pine Wood` | Start (Q1) | Saves `8` coins; rewards picking herbs on the meadow road |
| 2 | **`1×` Medium HP Potion** | `3× Dusk Sage` + `1× Sea-Salt Resin` | Q2 (Shrine) | Mid-Region-1 sustain without spending armour coins |
| 3 | **`1×` Large HP Potion** | `4× Dusk Sage` + `2× Pale Ash Pinch` + `1× Basalt Ore` | L4 / Boss 1 | Boss 1 Hard & Area 2 solo sustain (`20`-coin value) |
| 4 | **`1×` Seafoam Draught** | `2× Dusk Sage` + `1× Crab Carapace` | Start (Q1) | Solo Burn cleanse + `12 HP` tonic |
| 5 | **`2×` Salted Pine Skewer** | `1× Crab Carapace` + `1× Dusk Sage` + `1× Pine Wood` | Start (Q1) | `+5 max HP` (`10 min`) camp meal before tough camps/boss |
| 6 | **`1×` Shrine-Iron Ingot** | `4× Basalt Ore` + `2× Pine Wood` | L4 / Boss 1 | Sells for `18` c OR discounts Haru T3 Reforge (`-50` c, max 2/item) |

- **Kintsugi Mending (`05-progression.md:144–155`, Decided):** Lives as a separate tab in the Shrine panel (coins only: `25%` T1 / `50%` T2 / `100%` T3 of item reference price; carries forward `1 → 2 → 3` mends on awakening/reforge; adds 1 affix from the class-safe pool and turns gear **Gilded**).
- **Exists today:** None. **Missing:** `CraftingSystem` validator + compact Pack 38 recipe list tab inside Shrine/Camp panel.
- **Data format:** `res://data/recipes.json` (`recipe_id`, `output_id`, `output_qty`, `ingredients: [{id, qty}]`, `unlock_flag`, `coin_fee: 0`).
- **Size:** `Small` · **Build order:** PR 7 (Gathering & Light Crafting).

---

## 6. Shop & Economy (Old Haru)

Respects `05-progression.md:102–170`, `progression/plan.md §4`, `armor-gear/plan.md §3`, and `PENDING.md` #1, #4. **Old Haru** is the **sole merchant in Region 1** (unlocks after Q1 *Haru's Fine*). Buys player items at **`25%`** of base price (junk & ingots sell at listed coin value; quest items & Leaves blocked). Area 2 & 3 later get 1 NPC each (`D127`).

| Haru Tab | Stock (Class-Filtered After Quest 2) | Unlock | Coin Price | Coin-Flow Role (`~710` c in Region 1; `~4,600` c in Ch. 1) |
| --- | --- | --- | ---: | --- |
| **Supplies** | Small HP (`4`), Medium HP (`10`, Q2), Large HP (`20`, Boss 1), Seafoam Draught (`12`, Q2), Checkpoint Scroll (`15`) | Q1 / Q2 / Boss 1 | `4–20` | Ongoing tactical sink |
| **Bags** | *Ferry Satchel* (+3 slots: `75`), *Cedar Pack* (+3: `150`, L4), *Keeper's Trunk* (+3: `300`, L7) | Q1 / L4 / L7 | `75 / 150 / 300` | `525` c total across Ch. 1 |
| **Gear (T1–T3)** | **T1 Driftwood** Helmet/Armor/Gloves/Boots (`25` ea; Duelist *Driftwood Knot* Secondary `40`) · **T2 Cedar** (`80` ea; *Cedar Seal* `130`) · **T3 Shrine-Iron** (`250` ea; Shield/Talisman `400`) | Q2 / Boss 1 / L7 | `25–400` | Region 1 gives Boots (Q2) + Gloves (Q3) free, so T1 buy-in is only `50` c (Guardian) / `90` c (Duelist) out of `~710` c earned! |
| **Reforge** | Reforge T2/Rare Weapon → T3 (`600`), Secondary → T3 (`400`), T2/Rare Armor → T3 (`250`); preserves Kintsugi mends & rare skins | L7 (`D130`) | `250–600` | Core Area 3 coin anchor (`1,000` c weapon+secondary) |
| **Keepsakes** *(Cosmetic)* | *Woven Rain Kasa* (`180`), *Dockworker Mantle* (`220`), *Shrine-Keeper's Coat* (`300`) — `0` stats (`PENDING.md` #4) | After Boss 1 | `180–300` | Post-Boss-1 & Tide Cave Hard (`180` c/run) sink |

- **Region 1 Coin Income vs Spend Ledger (Step-by-Step Balance):**
  - **Income (`~710` c):** Story Q1–Q5 (`30+30+30+30+32 = 152` c) + Side S1–S8 (`20×6 + 21×2 = 162` c) + Boss 1 clear (`120` c) + overland/cave drops (`~195` Region 1 + `30` cave normals × `60%` × `2` c ≈ `270` c, plus `3` Elites × `4` c = `12` c, plus sold junk `~30` c; net `~710–746` c depending on kills/junk).
  - **Likely Region 1 Spend (`244–284` c):** T1 Helmet + Armor (`50` c) + Duelist *Driftwood Knot* (`40` c, Duelist only) + *Ferry Satchel* (`75` c) + T1 Weapon Mend #1 (`15` c) + 4× T1 Armor Mend #1 (`24` c) + `~10` potions/scrolls (`~80` c).
  - **Surplus entering Area 2 (`~426–466` c):** Covers T2 Cedar Helmet + Armor + Boots + Gloves (`320` c; Duelist +`130` c *Cedar Seal* = `450` c) + Weapon Mend #2 (`100` c) after 1 Tide Cave Hard run (`180` c + `+100` c 1st-Hard bonus) or early Area 2 quests — zero coin drought and zero runaway inflation.
- **Exists today:** None on `main` (`old_haru.glb` is in `assets/characters/old_haru/`). **Missing:** `ShopUI` (Pack 38 panel), `ShopCatalog`, buy/sell/reforge transactions.
- **Data format:** `res://data/shops.json` (`shop_id`, `tabs[]` with `item_id`, `price`, `unlock_flag`, `class_filter`).
- **Size:** `Medium` · **Build order:** PR 4 (Shop, Kintsugi & Economy).

---

## 7. NPCs (Bible Cast, Placement & Priority)

All 6 Region 1 NPC models + 27 clips are **already built** in `Deliverables/astra/17-npcs/` (`<= 6,628` tris each, 24 bones, `1024²` atlas).

| NPC | Map Spot (`14-island-kit/anchors.csv`) | Roles | Build Priority |
| --- | --- | --- | :-: |
| **Old Haru** | Haru's Landing ferry desk `(89, 1.5, -34)` | Story Q1–Q4, Side S4/S5, Shop, Reforge, Ledger lore | **P1 (First)** |
| **Shiori** | Tide Cave Flat Stone Landing `(255, 1.53, -94)` + inside Tide Cave | Story Q5, `DungeonGateNPC` (Easy/Hard), AI Healer | **P1 (First)** |
| **Fallen Warrior Statues** *(2 interactive)* | Pine Shore Shrine `(92, 12.5, -148)` | Quest 2 free trial bout + permanent Guardian/Duelist lock (`D129`) | **P1 (First)** |
| **Issei** | Sea-Gate outer stone pier (`>= 4 m` from Shiori) | Q4 hand-off, Side S7 (*Cinder Circle*) & S8 (*Headland Warden* → Pine Cape) | **P2 (Side quests)** |
| **Ren** | Haru's Landing boat pier | Side S1 (*Driftwood Salvage*) | **P2** |
| **Yuzu** | Haru's Landing wash line | Side S2 (*West Cliff Tent Raid*) | **P2** |
| **Sachi** | Haru's Landing net rack | Side S3 (*Fallen Offerings*) & S6 (*Cove-Rim Watch*) | **P2** |
| **Future Area 2 & 3 NPCs** *(D127)* | Mist Terraces & Torii Heights (Ch. 1 later) | 1 new NPC/area; Haru & Shiori bridge until built | **P3 (Phase 6)** |

- **Exists today:** `old_haru.glb` & `shrine_maiden.glb` in `assets/characters/`; Shiori AI in `shiori_companion.gd`; all 6 updated NPCs in `Deliverables/astra/17-npcs/`. **Missing:** `WorldNPC` interactable (`F`), dialogue box UI (portrait + blips + `[Accept]`/`[Shop]`/`[Enter Dungeon]` buttons), overhead `!` / `?` icons.
- **Data format:** `res://data/npcs.json` (`npc_id`, `name`, `model`, `portrait`, `pos`, `yaw`, `shop_id`, `dungeon_gate_id`, `quest_ids[]`, `idle_lines[]`).
- **Size:** `Medium` · **Build order:** PR 5 (NPCs, Dialogue & Quests).

---

## 8. Map: Dusk Coast Region 1, Full Map (`M`) & Minimap

Directly integrates Astra's delivered previews (`14-island-kit`, `18-living-island`, `22-coast-to-cave` — already measured at `<= 35` calls / `91.8k` prims on Intel UHD Low!) with Draft 10's verified open-world systems (`Deliverables/code/open-world/`).

### Playable Region 1 Layout (`~300 × 220 m` Crescent Island, `~403 m` Road)
| Zone / Landmark | Coords (`anchors.csv`) | Level | Camps / Features | Respawn / Rules |
| --- | --- | :-: | --- | --- |
| **Shipwreck Beach** | `(43.6, 0.9, -26)` | 1 | Spawn point, broken hulls, S1 crate #1, safe | Enemy-free |
| **Haru's Landing (Hub)** | `(89, 1.5, -34)` · Lantern `(115, 1.5, -28)` | 1 | Haru, Ren, Yuzu, Sachi, Hub Shrine (`12 m` safe), Shop | Safe hub; warms per shrine (`D102`) |
| **Zone A1: SW Meadow** | `1A (60,-67)` `1B (82,-83)` `1C (24,-94)` `1D (66,-108)` | 1–2 | `1A:3M` · `1B:2M 1K` · `1C:4M` · `1D:3M` (`1` tok) | `60 s` respawn · `14 m` leash · `3` Sage |
| **Pine Shore Shrine** | `(92, 12.5, -148)` · Lantern `(99, 12.5, -148)` | 1–2 | Q2 courtyard wave, 2 statues, class lock, Shrine (`10 m` safe) | Warp lantern #2 + Kintsugi |
| **Zone A2: Shrine Forest** | `2A (51,-154)` `2B (95,-181)` `2C (134,-153)` | 2 | `2A:3M 1C` · `2B:3M` · `2C:3M 1C` (`2` tok) | `60 s` respawn · `3` Sage, `3` Wood |
| **Zone A3: Standing Stones** | `3A (163,-161)` `3B (193,-158)` `3C (182,-131)` `3D (216,-181)` | 2–3 | `3A:3M 1C` · `3B:2M 2C` · `3C:3M 1C` · `3D:2M 1C 1E` | `60 s` (`3D`: **`120 s`** Elite) · `1` Ore |
| **Zone A4: Volcanic Terraces** | `4A (227,-152)` `4B (255,-141)` `4C (249,-114)` `4D (281,-176)` | 3–4 | `4A:3M 1C` · `4B:2M 1U` · `4C:3M 2C` · `4D:3M 1E` | `60 s` (`4D`: **`120 s`** Elite) · `2` Ore |
| **Tide Cave Sea-Gate** | Shiori `(255, 1.53, -94)` · Lantern `(258, 1.53, -91)` | 4 | Issei, Shiori `DungeonGateNPC` → **Tide Cave (`R1–R7`)** | Warp lantern #3 (`10 m` safe; free warp, not an 8th shrine) |
| **3 Sealed Hooks** | Headland `(288,-202)` · Boat `(118,-53)` · Arch `(34,-155)` | 5+ | Area 2 road (unseals on Boss 1 clear), future pier & shortcut | Invisible wall + violet mist |

### Full 15-Pack Camp Registry (`56` Monsters, Coords from `14-island-kit/anchors.csv`)
| Pack | Zone | Home `(x, y, z)` | Lv | Roster (`M/K/C/U/E`) | Tokens | Respawn | Quest / Gate Hook |
| :-: | :-: | --- | :-: | --- | :-: | :-: | --- |
| `1A` | A1 | `(60, 2.35, -67)` | 1 | `3M` | `1` | `60 s` | Q1 *Haru's Fine* (bare-fisted intro) |
| `1B` | A1 | `(82, 3.52, -83)` | 1 | `2M + 1K` *(fix `anchors.csv` `3M`)* | `1` | `60 s` | Q1 (`3×` Ferry Tag `100%`) |
| `1C` | A1 | `(24, 4.19, -94)` | 1 | `4M` | `1` | `60 s` | S2 *West Cliff Tent Raid* (`1×` Indigo Cloth) |
| `1D` | A1 | `(66, 4.50, -108)` | 2 | `3M` | `1` | `60 s` | Q2 approach road |
| `2A` | A2 | `(51, 12.5, -154)` | 2 | `3M + 1C` | `2` | `60 s` | S3 *Fallen Offerings* (`2×` Brass Bell) |
| `2B` | A2 | `(95, 12.5, -181)` | 2 | `3M` | `2` | `60 s` | S3 (`1×` Brass Bell) + S4 page past camp |
| `2C` | A2 | `(134, 12.5, -153)` | 2 | `3M + 1C` | `2` | `60 s` | Q2 post-class combat test |
| `3A` | A3 | `(163, 12.5, -161)` | 2–3 | `3M + 1C` | `2` | `60 s` | Q3 Trail Lantern #1 |
| `3B` | A3 | `(193, 12.5, -158)` | 3 | `2M + 2C` | `2` | `60 s` | Q3 Lantern #2 + S5 *Bowed Circuit* |
| `3C` | A3 | `(182, 12.5, -131)` | 3 | `3M + 1C` | `2` | `60 s` | S6 *Cove-Rim Watch* (violet brazier) |
| `3D` | A3 | `(216, 12.5, -181)` | 3 | `2M + 1C + 1E` *(fix `anchors.csv` `3M+1C`)* | `2` | **`120 s`** | Q3 Lantern #3 · 1st Elite (`S8` excluded) |
| `4A` | A4 | `(227, 12.5, -152)` | 3 | `3M + 1C` | `2` | `60 s` | Q4 *Sea-Gate Watch* |
| `4B` | A4 | `(255, 8.50, -141)` | 3–4 | `2M + 1U` *(spawns up to 2 `S`)* | `2` | `60 s` | Q4 + S7 *Cinder Circle* (`1×` Censer Shard) |
| `4C` | A4 | `(249, 5.00, -114)` | 4 | `3M + 2C` | `2` | `60 s` | Q4 final stair watch |
| `4D` | A4 | `(281, 12.5, -176)` | 4 | `3M + 1E` | `2` | **`120 s`** | S8 *Headland Warden* (`1×` Warden Cord → Pine Cape) |

- **Streaming & travel rules (`D121`):** `3.4 m/s` OOC / `2.1 m/s` combat; packs wake at `36 m`, hibernate at `44 m`; hard **`10`-enemy active cap** (Shades included); `14 m` leash return at `2×` speed with full heal.
- **Minimap (top-right, Pack 38 `compass.png` `222×222`):** North-up cropped painted island map (`shore.png` replaced with baked top-down island art), hero heading arrow, active enemy red dots, lit/dark warp lanterns, and **quest markers** (`!` amber available, `?` gold turn-in, pulsing ring for tracked objective) + zone name pill.
- **Full Map (`M`, rebindable `"world_map"`):** Centred Pack 38 panel (`1280×760`) showing full painted crescent map, legend, live hero arrow, all 3 warp lanterns (clicking a lit lantern triggers fast travel!), dungeon gate card, active quest pins with hover tooltips, and optional gather-node overlay toggle. Frees OTS cursor & blocks clicks identically to `K`.
- **Exists today:** `Deliverables/code/open-world/` draft (`overland_pack_spawner.gd`, `warp_lantern.gd`, `overland_map_ui.gd`) and Astra `22-coast-to-cave/` art scene — none wired on `main`. **Missing:** Production `overland_region_1.tscn` integrating Astra `14/18/22` geometry + Draft 10 spawner + Pack 38 minimap/full-map with quest pins + `TideCave` playable 7-room scene.
- **Data format:** `res://config/region_1_overland.cfg` (packs, zones, anchors) + `res://config/tide_cave.cfg` (already on `main`).
- **Size:** `Large` (split into PR 6 Overland Map & Spawner + PR 8 Tide Cave Playable Instance) · **Build order:** PR 6 & PR 8.

---

## 9. Fast Travel & Saving

- **Fast Travel (`D121`):** Free warp between the **3 lit lanterns** (*Haru's Landing Hub Shrine*, *Pine Shore Shrine*, and *Sea-Gate Warp Lantern* — note `02-world-and-map.md:69`: Sea-Gate is a warp/respawn lantern, while Kintsugi mending sits at the full Shrines: Hub, Pine Shore, and Tide Cave R6). Triggered either by pressing `F` at any lit lantern OR clicking a lit lantern on the `M` map while out of combat (`1.2 s` fade-warp; cancelled if hit). Clears active enemies' aggro and resets `Hero.reset_quickening()` on shrine respawn / dungeon entry (`D122`).
- **Saving (`user://save_slot_1.json` — atomic write `.tmp` → rename + `.bak` fallback, `"schema_version": 1`):**
  - **Saved fields:** `hero` (`name`, `role`, `level`, `exp`, `coins`, `hp`, `mp`, `weapon_awakened`), `equipment` (6 gear slot item instances with `id`, `rarity`, `affixes[]`, `mends`, `tier`, `skin_override`), `inventory` (`bag_slots`, `items[]`, `materials[]`, `quest_items[]`, `potion_pin`), `cosmetics` (`unlocked[]`, `equipped{hat,outfit,cape,weapon_skin}`, `show_helmet`), `world` (`region_id`, `last_shrine_id`, `lit_shrines[]`, `unlocked_gates[]`), `quests` (`active{id: {step, counts}}`, `completed[]`, `tracked[]`, `leaves[]`), `dungeons` (`easy_cleared[]`, `hard_unlocked[]`, `last_diff{}`, **`pity{boss_id: {weapon_misses, armor_misses}}`**).
  - **Example payload skeleton:**
    ```json
    {"schema_version":1,"hero":{"role":"guardian","level":4,"exp":3113,"coins":442,"weapon_awakened":false},"equipment":{"weapon":{"item_id":"wpn_t1_pike","rarity":"gilded","mends":1,"affixes":["atk_1"]},"secondary":{"item_id":"sec_t1_kite","rarity":"verdant","mends":1}},"inventory":{"bag_slots":23,"potion_pin":"pot_hp_small","items":[{"item_id":"pot_hp_small","qty":6}]},"cosmetics":{"unlocked":["cos_pine_cape"],"equipped":{"cape":"cos_pine_cape"},"show_helmet":true},"world":{"last_shrine_id":"shrine_pine_shore","lit_shrines":["shrine_haru","shrine_pine_shore","warp_seagate"]},"dungeons":{"pity":{"boss_bell_warden":{"weapon_misses":2,"armor_misses":1}}}}
    ```
  - **When saved:** Automatically on shrine restore/rest, fast travel, quest accept/complete, dungeon entry/exit, boss chest claim, shop buy/sell/reforge, Kintsugi mend, level-up, death respawn, and clean quit (`NOTIFICATION_WM_CLOSE_REQUEST`). Reloading spawns the hero at `last_shrine_id` (or Shipwreck Beach before Q1) with full HP/MP/Guard. Manual `"Save & Quit"` option added to the `Esc` Pause menu.
- **Exists today:** `user://settings.cfg` for camera zoom/OTS mode (`camera_rig.gd:35`) and `Game.story_gear` in memory (`game.gd:48`). **Missing:** `SaveManager` autoload, JSON serializer/migration guard, Pause menu Save/Quit button, `M`-map warp click handler.
- **Data format:** Single human-readable JSON file `user://save_slot_1.json` (plus `user://settings.cfg` for preferences).
- **Size:** `Medium` · **Build order:** PR 1 (Foundation: Progression, SaveManager & Data Loader — built first so every subsequent PR saves cleanly).

---

## 10. Inventory & Gear Screen (`I`)

Follows `PENDING.md` #1, #4, #5 (`D146–D152`), `armor-gear/plan.md`, and Pack 38 UI styling (`panel.png`, `strap.png`, `Bitter.ttf`).

- **Bag & Stacking:** **`20`** base slots → **`23 / 26 / 29`** via Haru's 3 bags (`75 / 150 / 300` coins). Consumables & materials stack to **`100`** (`05-progression.md:168`); gear pieces take `1` slot each. Three tabs: **Bag** (gear + consumables), **Materials** (herbs, wood, ore, monster reagents — `Proposal`: dedicated 20-slot pouch or shared bag; **Choice:** share the `20–29` bag with a filter tab so Haru's bag upgrades stay meaningful!), and **Quest Items** (`0` bag slots). Includes 1-click **Sort** (Type → Tier → Rarity → Name) and side-by-side **Compare tooltip** showing `±HP / ±DEF / ±Crit / ±MP` deltas vs the equipped piece.
- **Left Character Panel — Two Separate Tabs (`Gear` vs `Cosmetics`):**
  - **Gear Tab — Exact 6 Slots (`PENDING.md` #1):**
    1. **Weapon** (Pike / Twin Blades)
    2. **Secondary** (Guardian Kite Shield / Duelist Charm)
    3. **Helmet** (+ **`Show Helmet`** eye toggle hiding only the gear helmet, `PENDING.md` #5)
    4. **Armor** (one full body piece; Layer A UV composite + Layer B shoulder pauldrons)
    5. **Gloves** (replaces Ring; Crit stat anchor)
    6. **Boots** (grounded HP anchor)
    - Displays live totals (`HP`, `MP`, `ATK`, `DEF`, `Crit`, `Guard`) and weapon/armor Kintsugi mend pips (`● ● ○`).
  - **Cosmetics Tab — 4 Independent Slots (`PENDING.md` #4, `0` stats):** **Hat**, **Outfit**, **Cape**, **Weapon Skin** (+ reserved Shield Skin). Equipping a cosmetic always overrides the underlying gear look; taking it off returns it to the Cosmetics list/inventory and immediately reveals the real gear beneath.
- **Camera & Controls:** Rebindable `"inventory"` (`KEY_I`). Opens non-pausing in both ISO & OTS (`V`), frees cursor (`Game.mouse_look_wanted()` returns `false`), registers mouse blocker, and closes on `I` or `Esc` before Pause.
- **Exists today:** `scripts/core/equipment.gd` (2 slots: `WEAPON`, `SHIELD`), `Game.story_gear` / `arena_gear`, Pack 39 weapons & Pack 40a T1 armor prototypes in `Deliverables/astra/`. **Missing:** 6-slot + 4-cosmetic `Inventory` & `Equipment` rewrite, Layer A/B armor visual swaps in `character_visual.gd`, `InventoryUI` (`I`), rarity leaf frame overlays.
- **Data format:** `res://data/items.json` (static definitions) + runtime `ItemInstance` dict (`uid`, `item_id`, `rarity`, `affixes[]`, `mends`, `skin_id`). Example gear & cosmetic rows:
  ```json
  {"id":"arm_t1_guardian_gloves","name":"Driftwood Bracers","category":"gear","slot":"gloves","tier":1,"class":"guardian","base_price":25,"stats":{"crit":2,"def":1},"layer_a_patch":"t1_guardian_gloves.png","icon":"gear_t1_gloves.png"}
  {"id":"cos_pine_cape","name":"Pine Cape","category":"cosmetic","cosmetic_slot":"cape","stats":{},"prop_scene":"res://assets/props/cosmetics/pine_cape.glb","icon":"cos_pine_cape.png"}
  ```
- **Size:** `Large` · **Build order:** PR 2 (Inventory, 6-Slot Gear, Cosmetics & Stat Recalc).

---

## 11. Quest Log (`J`) & On-Screen Tracker

- **Quest Log (`J`, rebindable `"quest_log"`, Pack 38 ledger frame):**
  - **Tab 1 — Quests:** Split list (left: Active Story pinned top, Active Sides below, collapsible Completed; right: NPC portrait, zone, short lore note, **never-blanked** objective checklist `D99`, EXP/coin/item reward cards, **`[Pin Tracker]`** and **`[Show on Map]`** buttons).
  - **Tab 2 — Leaf Archive:** Displays recovered readable Leaves (`item_leaf_01` first) and restored-word progress (`D99`).
  - Frees OTS cursor & blocks clicks; `J` or `Esc` closes before Pause.
- **On-Screen Tracker (top-right, docked cleanly below Pack 38 Minimap):**
  - Shows up to **3 pinned quests** (`1` active Story auto-pinned + up to `2` Sides), `1–2` tight lines each (`Haru's Fine · Ferry tags 2/3 · Cove Overlook 1B`). Flashes warm gold `#EDC083` on step progress, switches to `"Return to <NPC>"` when ready, and hides automatically when `F1` / `F3` / `T` debug panels open.
- **Exists today:** None on `main`. **Missing:** `QuestManager` state machine, `QuestLogUI` (`J`), `QuestTrackerHUD` widget.
- **Data format:** `res://data/quests.json` (`quest_id`, `kind`, `giver_id`, `turnin_id`, `prereqs[]`, `steps[]`, `rewards`). Example side request:
  ```json
  {"quest_id":"quest_side_a1_08","title":"Headland Warden","kind":"side","giver_id":"npc_issei","turnin_id":"npc_issei","prereqs":["quest_story_a1_04"],"steps":[{"type":"kill_pack_member","pack_id":"4D","archetype":"elite","count":1,"map_pos":[281,-176]},{"type":"collect","item_id":"qitem_warden_cord","count":1}],"rewards":{"exp":175,"coins":21,"items":["cos_pine_cape","item_checkpoint_scroll"]}}
  ```
- **Size:** `Medium` · **Build order:** PR 5 (NPCs, Dialogue & Quests).

---

## 12. Level Curve & Region 1 End Level (Step-by-Step)

Uses the exact Decided table (`05-progression.md:11–22`), death penalty (`5%` current bar rounded half-up, `D125`), and anti-grind scaling (`100%` up to `+2` levels above mob, `50%` at `+3..4`, `10%` at `+5+`). Gathering & crafting grant **`0 EXP`** so they never skew pacing.

### Chapter 1 Level Table (Levels 1–10)
| Lv | EXP to Next | Cumulative EXP | Base HP | Base MP | Weapon Hit | Death Loss (`5%`) | Target Content |
| :-: | ---: | ---: | :-: | :-: | :-: | :-: | --- |
| **1** | `800` | `0` | `50` | `30` | `3–7` | `40` | Shipwreck Beach, Q1, S1–S2, Q2 stairs |
| **2** | `940` | `800` | `58` | `33` | `4–8` | `47` | Pine Shore Shrine (Class Choice), A2 Forest, S3–S4 |
| **3** | `1,110` | `1,740` | `66` | `36` | `4–9` | `56` | A3 Standing Stones, S5–S6 *(Tide Cave soft min)* |
| **4** | `1,310` | `2,850` | `74` | `39` | `5–10` | `66` | A4 Volcanic Terraces, S7–S8, **Tide Cave Easy** |
| **5** | `1,550` | `4,160` | `82` | `42` | `5–11` | `78` | **Region 1 Ends Here** · Tide Cave Hard · Area 2 start |
| **6** | `1,830` | `5,710` | `90` | `45` | `6–12` | `92` | Area 2: Mist Terraces |
| **7** | `2,160` | `7,540` | `98` | `48` | `7–13` | `108` | Dungeon 2: Sunken Temple · Haru **T3 Reforge** |
| **8** | `2,550` | `9,700` | `106` | `51` | `7–13` | `128` | Area 3: Torii Heights |
| **9** | `3,010` | `12,250` | `114` | `54` | `7–14` | `151` | Dungeon 3: Blank Sanctum |
| **10** | *Cap* | `15,260` | `122` | `57` | `8–15` | `0` | Chapter 1 Cap (all Ch. 1 sources = `~17,765` EXP) |

### Step-by-Step Region 1 EXP Walkthrough
1. **Zone A1 + Haru's Landing (`Q1 345` + `S1 145` + `S2 150` + `~40` kills `80`):** **`720 EXP`** → high **Level 1** (`80` short of L2).
2. **Pine Shore Shrine + Zone A2 (`Q2 355` + `S3 155` + `S4 155` + `~45` kills `90`):** `+755` = **`1,475 EXP`** → **dings Level 2 (`800`)** right at the Shrine / East Pine Trail!
3. **Zone A3 Standing Stones (`Q3 365` + `S5 160` + `S6 165` + `~54` normal `108` + `3D` Elite `6`):** `+804` = **`2,279 EXP`** → **dings Level 3 (`1,740`)** mid-plateau!
4. **Zone A4 Volcanic Terraces (`Q4 375` + `S7 170` + `S8 175` + `~54` normal `108` + `4D` Elite `6`):** `+834` = **`3,113 EXP`** → **dings Level 4 (`2,850`)** with **`+263 EXP` cushion** (~4 deaths absorbed) before entering Tide Cave! *(Story-only route with 0 sides hits `1,634 EXP`, needing just 1 side quest or ~53 kills to reach Tide Cave's soft minimum Level 3 at `1,740`.)*
5. **Tide Cave Easy (`Q5 385` + Boss 1 `975` + `30` normal × `2` [`60`] + `1` R5 Elite [`6`]; Shades `0`):** `+1,426` = **`4,539 EXP`** → **dings Level 5 (`4,160`)**, finishing Region 1 at **Level 5 + `379 EXP` (`24.5%` into L5)**, ready for Tide Cave Hard (`99` kill EXP/run) and Area 2!

- **Exists today:** None on `main` (table in `05-progression.md`, draft `player_progress.gd` in `Deliverables/code/open-world/`). **Missing:** `PlayerProgress` level/EXP/stat calculator wired into `Hero.load_combat_stats()`, level-up VFX/SFX/banner, Pack 38 EXP bar feeding real values.
- **Data format:** `res://data/levels.json` (array of 10 level rows: `level`, `exp_to_next`, `base_hp`, `base_mp`, `weapon_min`, `weapon_max`, `death_loss`).
- **Size:** `Small` · **Build order:** PR 1 (Foundation: Progression, SaveManager & Data Loader).

---

## 13. Recommended PR Build Order

Each PR stays reviewable, keeps arena autotests green (`D81`), and updates the game bible chapter it touches (`D145`). Assumes **PRs #85–#87** (Pack 38 HUD, `K` Window, Quickening) and **`docs/armor-decisions`** merge first.

- **Shared Modal UI & Input Contract (applies to `K`, `I`, `J`, `M`, Shop, Dialogue, Shrine):**
  - Rebindable `Controls.KEYS` additions: `interact = [KEY_F]`, `use_potion = [KEY_G]`, `inventory = [KEY_I]`, `quest_log = [KEY_J]`, `world_map = [KEY_M]` (all disabled while `T` Monster Spawner or Keybind capture is open).
  - Opening any fullscreen modal (`I`, `J`, `M`, `Shop`, `Shrine`) closes sibling modals, frees the mouse cursor in OTS (`V`) via `Game.mouse_look_wanted()`, registers a `MOUSE_FILTER_STOP` backdrop so clicks never fire attacks, and closes on `Esc` **before** opening the Pause menu.
  - All panels share Pack 38 visual tokens: `panel.png` 9-slice, `strap.png` header, `Bitter.ttf`, cream `#FFF8E8` / ink `#3D2818` / gold `#EDC083` (`D153`).

| Order | PR Name | Systems Included | Size | Gate & Required Autotest Assertions (`--core-check` / `--view-check`) |
| :-: | --- | --- | :-: | --- |
| **1** | `claude/world-foundation` | `DataDB` JSON loader, `PlayerProgress` (Level curve, EXP, death loss, coins), `SaveManager` (`save_slot_1.json`), Pause Save/Quit, `F3` T0–T3 preset hook | `Medium` | Level table L1–L10 math, `5%` death floor (never de-levels), anti-grind scaling, atomic save/reload round-trip + `.bak` fallback |
| **2** | `claude/inventory-gear` | 6-slot `Equipment` + 4-slot `Cosmetics` (`PENDING.md`), `20–29` bag + sorting + compare tooltip, `I` screen, Layer A/B armor swaps (`hero.gd`/`character_visual.gd`) | `Large` | Equip/unequip updates `max_hp/def/crit`; Kite Shield `DEF=3`; cosmetic override + unequip reveals gear; `Show Helmet` hides gear helm only; `I` opens/closes cleanly in ISO & OTS |
| **3** | `claude/drops-potions-chest` | `LootRoller`, `WorldDrop` (`F` pickup + walk-over coins), Potions on `G` (`10 s` CD), `BossChest` with Pack 38 shown-odds & pity UI | `Medium` | Class-filtered drops; Bound Shade drops `0`; Boss 1 Easy pity hits `100%` on clear `10` (weapon) / `8` (armor) and resets on win; `G` smart-picks smallest sufficient potion and respects `10 s` CD |
| **4** | `claude/shop-kintsugi` | Old Haru `ShopUI` (Supplies, Bags, Gear, Reforge, Keepsakes), Shrine Kintsugi mending (`1→2→3` carry-forward) | `Medium` | Buy deducts coins & unlocks bag slots (`20→23→26→29`); sell pays `25%` (blocks quest items/Leaves); Reforge preserves mends & rare skin; Kintsugi caps at `3` mends |
| **5** | `claude/npcs-quests` | `WorldNPC` (`F`), Dialogue box (portraits + blips), `QuestManager`, `J` Quest Log + Leaf Archive, HUD Quest Tracker, all 13 Region 1 quests | `Large` | Q1–Q5 & S1–S8 full state transitions; `100%` quest drops only while active; S8 rejects `3D` Elite and accepts `4D` Elite; `J` & tracker sync |
| **6** | `claude/dusk-coast-world` | Playable `overland_region_1.tscn` (Astra `14/18/22` island + Draft 10 `OverlandPackSpawner`, `14 m` leash, `10`-cap, 3 Warp Lanterns, `3.4 m/s` OOC), Pack 38 Minimap + `M` Map + Fast Travel, wire 6 NPCs & Q2 statues | `Large` | `15` packs (`56` mobs, `1B=2M+1K`, `3D=2M+1C+1E`), `<= 10` active enemy cap, `14 m` leash full-heal, `3` lantern warps + `M` map click warp, `<= 35` scenery draws (`PERF_BUDGET.md`) |
| **7** | `claude/gathering-crafting` | `GatherNode` (14 Dusk Coast herbs/wood/ore nodes, `F` channel, respawn), 6 light crafting recipes at Shrines/Haru | `Small` | All `14` nodes harvest & cancel on hit/move, respawn on timer, `0 EXP` granted; all `6` recipes consume exact mats and fail gracefully if bag full |
| **8** | `claude/tide-cave-instance` | Playable 7-room `tide_cave.tscn` (Astra `15/19/22` + `tide_cave.cfg`), Shiori `DungeonGateNPC` (Easy/Hard), R2/R6 stirrings, R6 Shrine, R7 Bell Warden → Boss Chest → Leaf `01` → return to Sea-Gate | `Large` | Easy & Hard entry, `Quickening` CD resets on entry/respawn, R6 Shrine saves, Bell Warden spawns `BossChest` + Leaf `01`, Region 1 totals land at **Level 5 (`4,539 EXP`)** |

---

## 14. Art & Icons Needed from Astra

### Already Delivered in `Deliverables/astra/` (Reuse — Do NOT Re-Create!)
- **World & Dungeon 3D:** `14-island-kit`, `15-tide-cave`, `18-living-island`, `19-living-cave`, `22-coast-to-cave` (full Dusk Coast + Tide Cave geometry & painted map).
- **Characters & Monsters:** `16-monsters` (all 8 Region 1 monsters incl. Crab, Cinder Caster, Shade, Elite, Bell Warden), `17-npcs` (all 6 NPCs: Haru, Shiori, Issei, Sachi, Ren, Yuzu).
- **HUD, Skills, Weapons & T1 Armor:** `37-skill-icons` (14 icons), `38-hud` (frames, compass, boss chest UI, coin/ore/bell/frostleaf icons), `39-weapon-set` (all T1–T3 + rare Pikes, Twin Blades, Kites), `40a-armor-t1` (T1 Driftwood armor & boots).

### New Assets Needed from Astra (Zero Meshy Spend Required Unless Lior Approves Rigid Armor)
| Priority | Category | Count | Specific Items & Spec |
| :-: | --- | :-: | --- |
| **P1** | **2D Item Icons — Consumables & Quest Items** (`128×128` PNG, Pack 37/38 ink-and-parchment style) | **14** | 3 HP Potions (Small/Med/Large), Seafoam Draught, Salted Pine Skewer, Checkpoint Scroll, 3 Bags (Satchel/Pack/Trunk), 5 Quest Items (Ferry Tag, Cargo Crate, Indigo Cloth, Offering Bell, Torn Page; reuse Censer/Warden or add 2 small icons = up to `16`) |
| **P1** | **2D Item Icons — Gear & Cosmetics** (`128×128` PNG) | **24** | 3 tiers × (Helmet, Armor, Gloves, Boots) × 2 classes (`12` icons if shared silhouettes by tier, `24` if class-distinct; `12` lean first!) + 3 Duelist Charms + 2 Rare Chests (`Sea-Gate Bulwark`, `Tidewalker Haori`) + 4 Cosmetics (`Pine Cape`, `Ferry Hat`, `Dusk Outfit`, `Woven Kasa`) + 5 Hakuyō rarity leaf corner badges |
| **P1** | **2D Portraits & Map Art** | **7** | 4 side-NPC dialogue portraits (Issei, Sachi, Ren, Yuzu) + 2 Fallen Warrior ghost portraits (Knight, Swordsman) + 1 clean painted top-down **Dusk Coast map** (`2048×1500` PNG for `M` screen & minimap crop, no baked labels) |
| **P1** | **3D Wave 1 Armor & Cosmetics** (`armor-gear/plan.md`, `PENDING.md` #6) | **6** | Finish T1 Helmets/Gloves (`40b`), T2 Cedar sets (`Guardian` + `Duelist`), `Pine Cape` (`<= 900` tris), `Ferry Hat` (`<= 900` tris), and `T2+` Boss 1 rare chest patches (`Sea-Gate Bulwark` / `Tidewalker Haori`) |
| **P2** | **Gathering & Crafting Icons + 3D Nodes** | **7 + 3** | 7 icons (`Dusk Sage`, `Pine Wood`, `Basalt Ore`, `Sea-Salt Resin`, `Pale Ash`, `Crab Carapace`, `Shrine-Iron Ingot`) + 3 low-poly harvestable node pairs (full + depleted mesh, `<= 400` tris each, shared `512²` sheet) |
| **P2** | **World Drop & Interactable Props** | **3** | Glowing loot pouch / leaf-mote ground mesh, interactive `BossChest` open/closed prop (`<= 1.2k` tris), and 2 small quest props (Salvage Crate, Trail Brazier if not already in `14-island-kit`) |

---

## 15. Report: Choices Made, What Could Not Be Found, and Game Bible Conflicts

### Choices Made (and Why)
1. **Quest items in a `0`-slot Quest Bag tab with `100%` drop rates:** Keeps the `20–29` inventory dedicated to real loot and respects Hakuyō's "no filler grind" pillar.
2. **Materials share the `20–29` bag (filtered tab) while Cosmetics use an unlimited Wardrobe tab:** Keeps Haru's 3 bag upgrades (`75 / 150 / 300` coins) meaningful without letting fashion clog combat drops.
3. **Zero-tool gathering (`F`, `1.2 s` channel, `14` nodes) + 6-recipe potion-first crafting (`0 EXP`):** Delivers the requested herb/wood/ore/crafting loop with `<= 3` extra draw calls, zero bag-tool clutter, and zero distortion to the tight `4,539 EXP` Level 5 curve.
4. **Smart `G` potion auto-select + `Seafoam Draught` + `Salted Pine Skewer`:** Prevents wasting Large potions on tiny scratches and gives solo players a crafted Burn counter + camp meal while honouring the "no MP potions" rule.
5. **100% class-filtered gear & boss drops + atomic JSON save (`save_slot_1.json`):** Eliminates dead off-class loot and protects pity counters across crashes/restarts.
6. **Build Foundation (`PR 1`) and Inventory (`PR 2`) before the Overland Map (`PR 6`):** Ensures every NPC, quest, shop, chest, and gather node plugs into real persistence and stats on day one instead of needing rewrites.

### What Could Not Be Found
- **Live world/economy code on `main`:** No `scripts/world/`, `data/`, save system, quest system, loot system, or shop scripts exist on `main` (`ff74c21`) yet — only `Deliverables/code/open-world/` (unmerged prototype) and `Deliverables/design/` docs.
- **Exact coordinates for Ren, Yuzu, Sachi, and Issei:** `Deliverables/astra/14-island-kit/anchors.csv` places `NPC/Haru` and `NPC/Shiori` but not the 4 newer NPCs from Pack 17 (`18-living-island` places them inside its preview scene; exact world coordinates should be exported from `18-living-island/Living.tscn` during PR 6).
- **Drop rates & rare item names for Bosses 2 and 3:** Only Boss 1 (*Bell Warden*) has decided rare weapons/armor; Boss 2 (*Lantern Abbot*) and Boss 3 (*Many-Masked*) remain framework placeholders pending Area 2/3 design.
- **`Deliverables/data_draft/`:** Referenced in `scripts/core/equipment.gd:5`, no longer present on `main` (replaced by the newer game bible and plans).

### Conflicts with the Game Bible
1. **Gathering (`12-roadmap.md:59`):** The bible lists gathering under *"Not in Chapter 1"*. Included here as a **Proposal** per your request, scoped tightly (`14` nodes, no tools, `0 EXP`) so it can be toggled or deferred cleanly in PR 7.
2. **Light Crafting (`05-progression.md:144` & `00-start-here.md:77`):** The bible states Kintsugi is *"The only crafting"*. Included 6 small potion/meal/ingot recipes as a **Proposal** in PR 7, kept strictly separate from Kintsugi mending.
3. **Gear Slot 6 — Gloves vs Ring (`05-progression.md:104` & `02-world-and-map.md:86` vs `PENDING.md` #1):** The bible still lists `Ring` (and Q3 rewarding a Ring), while Lior's Dec 22 approval in `PENDING.md` #1 (and your prompt) locks **Weapon, Secondary, Helmet, Armor, Gloves, Boots** (Gloves replacing Ring; Q3 rewards Verdant Driftwood Gloves). Followed `PENDING.md` #1.
4. **Cosmetics storage (`armor-gear/plan.md` vs `PENDING.md` #4):** `armor-gear/plan.md` put unlocked cosmetics in a `0`-slot Wardrobe; `PENDING.md` #4 says *"Taking one off returns it to the inventory and shows the gear."* Handled by putting cosmetics in a dedicated **Cosmetics sub-tab** of the Inventory screen so taking one off visibly returns it to your list without eating combat gear slots.
5. **Pack `1B` & `3D` rosters (`14-island-kit/anchors.csv:48–51, 90–94` vs `02-world-and-map.md:54, 56`):** Astra's `anchors.csv` lists `3M` for `1B` and `3M + 1C` for `3D`, while the bible & `D124` specify `2M + 1K` (Breaker Crab) for `1B` and `2M + 1C + 1E` (first Tide Elite) for `3D`. PR 6 must spawn the bible rosters (while keeping S8 gated strictly to `4D`).
6. **Story opening premise (`01-story-and-lore.md:9–16`, `D116`):** Aunt-at-18 vs broken-world start remains Open; PR 5 should keep Shipwreck Beach → Haru's first lines placeholder-ready until Lior settles it.
