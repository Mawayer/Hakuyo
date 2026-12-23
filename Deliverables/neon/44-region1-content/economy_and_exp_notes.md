# Region 1 Economy & EXP Math Notes (Dusk Coast → Tide Cave)

All numbers below derive directly from `data/levels.json`, `data/monsters.json`, `data/quests.json`, `data/dungeons.json`, `config/tide_cave.cfg`, `Deliverables/design/world-systems/plan.md`, and `Deliverables/design/game-bible/05-progression.md` (decisions `D130`, `D146–D149`, `D156–D168`, `D175`).

---

## 1. Level Curve & EXP Math (Reaching Level 5 = 4,539 EXP)

### Level Thresholds (`data/levels.json`)

| Level | EXP to Next | Cumulative Start EXP | Death Loss (5% half-up) | Anti-Grind vs Tier A (`Lv 2`) |
| :-: | ---: | ---: | ---: | --- |
| 1 | 800 | 0 | 40 | `1 - 2 = -1 <= 2` → **100%** |
| 2 | 940 | 800 | 47 | `2 - 2 = 0 <= 2` → **100%** |
| 3 | 1,110 | 1,740 | 56 | `3 - 2 = 1 <= 2` → **100%** |
| 4 | 1,310 | 2,850 | 66 | `4 - 2 = 2 <= 2` → **100%** |
| **5** | **1,550** | **4,160** | **78** | Tier A+ (`Lv 4`) on Hard: `5 - 4 = 1 <= 2` → **100%** (`D175`) |
| 6 | 1,830 | 5,710 | 92 | Area 2 Tier B (`Lv 5`) |

- Tier A normal monster (`melee`, `caster`, `summoner`, `crab`): **`2 EXP`** (`exp_mult = 1`).
- Tier A elite (`elite`): **`6 EXP`** (`exp_mult = 3`).
- `Bound Shade` (`shade`): **`0 EXP`** (`exp_mult = 0`).
- Gathering & light crafting: **`0 EXP`** (`D160`, `D161`).

### Quest EXP Breakdown (`quests.json` + `data/dungeons.json`)

| Category | Quest IDs | Individual EXP | Subtotal |
| --- | --- | --- | ---: |
| Story Quests (Q1–Q5) | `quest_story_a1_01`..`05` | `345 + 355 + 365 + 375 + 385` | **1,825** |
| Side Requests (S1–S8) | `quest_side_a1_01`..`08` | `145 + 150 + 155 + 155 + 160 + 165 + 170 + 175` | **1,275** |
| Dungeon 1 First Clear | `dungeons.json` → `tide_cave.clear_exp` | `975` (paid once on Bell Warden defeat) | **975** |
| **Non-Kill Total** | **13 Quests + Boss 1** | `1,825 + 1,275 + 975` | **4,075** |

### Expected Kill EXP Breakdown (Exact `plan.md §12` / `D168` Walkthrough)

| Stage | Quests Completed | Quest/Boss EXP | Expected Kills | Kill EXP | Stage Total | Cumulative EXP | Level Reached |
| --- | --- | ---: | --- | ---: | ---: | ---: | --- |
| 1. Zone A1 + Hub | Q1, S1, S2 | `345 + 145 + 150 = 640` | `40` Tier A normal | `40 × 2 = 80` | `720` | **720** | Lv 1 (`80` to Lv 2) |
| 2. Shrine + Zone A2 | Q2, S3, S4 | `355 + 155 + 155 = 665` | `45` Tier A normal | `45 × 2 = 90` | `755` | **1,475** | **Lv 2** (`800`, `+675`) |
| 3. Zone A3 Plateau | Q3, S5, S6 | `365 + 160 + 165 = 690` | `54` normal + `1` Elite (`3D`) | `108 + 6 = 114` | `804` | **2,279** | **Lv 3** (`1,740`, `+539`) |
| 4. Zone A4 Terraces | Q4, S7, S8 | `375 + 170 + 175 = 720` | `54` normal + `1` Elite (`4D`) | `108 + 6 = 114` | `834` | **3,113** | **Lv 4** (`2,850`, `+263`) |
| 5. Tide Cave Easy | Q5 + Boss 1 | `385 + 975 = 1,360` | `30` normal + `1` Elite (`R5`) | `60 + 6 = 66` | `1,426` | **4,539** | **Lv 5** (`4,160`, **`+379`**) |
| **Region 1 Total** | **5 Story + 8 Side + D1** | **4,075** | **223 normal + 3 Elite** | **464** | **4,539** | **4,539** | **Level 5 (24.5% to Lv 6)** |

- **Exact Tide Cave monster count verification (`config/tide_cave.cfg`):**
  - `room_1`: `3 + 3 = 6` normal
  - `room_2`: `4` normal
  - `room_3`: `4 + 4 = 8` normal
  - `room_4`: `4 + 4 = 8` normal (`Bound Shades = 0 EXP`)
  - `room_5`: `4` normal + `1` Elite (`Bound Shades = 0 EXP`)
  - Sum = **`30` normal + `1` Elite** = `30 × 2 + 1 × 6 = 66 EXP` (exact match).
- **Edge-case checks:**
  1. **Zero-extra-kills run (1 clear per required pack only):** `54` overland normals + `4` Q2 courtyard + `2` overland Elites (`3D`, `4D`) + `30` cave normals + `1` cave Elite = `88 × 2 + 3 × 6 = 194` kill EXP → `4,075 + 194 = 4,269 EXP`, which **still exceeds Level 5 (`4,160`) by `+109 EXP`!**
  2. **Death cushion before Tide Cave:** Arriving at Sea-Gate with `3,113 EXP` gives `+263 EXP` above Level 4 (`2,850`), absorbing up to **4 deaths** at Level 4 (`4 × 66 = 264`, clamped at Lv 4 floor) without delaying Tide Cave.
  3. **Story-only route (0 side quests):** `Q1–Q4 (1,440)` + ~`100` normal/elite path kills (`~200`) = `1,640 EXP` — just `100 EXP` shy of Tide Cave's soft minimum Level 3 (`1,740`), meaning a player who skips almost all sides only needs **1 side request** to enter Tide Cave safely.
  4. **Tide Cave Hard repeat at Level 5 (`D175`):** `30 × (2 × 1.5) + 1 × (6 × 1.5) = 90 + 9 = 99 EXP/run` at 100% (Tier A+ = Lv 4, gap `1 <= 2`).

---

## 2. Step-by-Step Coin Earning Math (Level 1 → Level 5)

### Coin Income Rules (`data/monsters.json`, `data/quests.json`, `data/dungeons.json`)
- Tier A normal monster (`melee`, `caster`, `summoner`, `crab`): `60%` chance × `2` coins = **`1.20` coins expected per kill**.
- Tier A elite (`elite`): `100%` chance × `4` coins = **`4.00` coins guaranteed per kill**.
- `Bound Shade`: **`0` coins**.
- Old Haru buys back gear/consumables/materials at **`25%`** and pays **full listed value** for monster junk (`3–8` c) and `Shrine-Iron Ingot` (`18` c) (`D162`).

### Cumulative Coin Income by Stage

| Stage | Quest / Boss Coins | Expected Kill Coins | Stage Coins | Cumulative Coins (Before Junk) |
| --- | ---: | ---: | ---: | ---: |
| 1. Zone A1 (`Q1 30 + S1 20 + S2 20`) | `70` | `40 × 1.2 = 48` | `118` | **118** |
| 2. Shrine + A2 (`Q2 30 + S3 20 + S4 20`) | `70` | `45 × 1.2 = 54` | `124` | **242** |
| 3. Zone A3 (`Q3 30 + S5 20 + S6 20`) | `70` | `54 × 1.2 + 4 = 68.8` | `138.8` | **380.8** |
| 4. Zone A4 (`Q4 30 + S7 21 + S8 21`) | `72` | `54 × 1.2 + 4 = 68.8` | `140.8` | **521.6** *(entering Tide Cave)* |
| 5. Tide Cave Easy (`Q5 32 + Boss 120`) | `152` | `30 × 1.2 + 4 = 40` | `192` | **713.6 ≈ 714** *(Level 5)* |

- **Additional expected loot income (conservative):**
  - Monster junk sales (`10%` drop rate across ~`223` normal kills = ~`22` junk at `3–4` c ≈ `70` c gross; conservatively **`+30` coins** if player retains crafting reagents and sells only pure junk Buckles/Beads/Links + `1×` Tide-Etched Shard `8` c).
  - Ordinary dungeon chests inside Tide Cave (`12` c each, `D66`): optional `+12–24` c.
- **Total Region 1 Coin Income at Level 5:** **`~714–744` coins** (matches `plan.md §6`'s `~710` coins).
- **Optional Post-Boss-1 Income (Level 5):**
  - First Tide Cave Hard clear: `180` (boss) + `100` (first Hard bonus) + `40` (kills) = **`+320` coins**.
  - Each repeat Tide Cave clear: **`+160` coins (Easy)** / **`+220` coins (Hard)** (plus duplicate rare salvage `+40` armor / `+60` weapon).

---

## 3. Shop Price Balance vs. Coins Earned by Level 5

### Typical Region 1 Spend Ledger (Levels 1–4, Before Tide Cave)

| Purchase / Sink | Guardian Cost | Duelist Cost | Notes |
| --- | ---: | ---: | --- |
| T1 Driftwood Helmet + Armor (`25` × 2) | `50` | `50` | Boots (Q2) & Gloves (Q3) are free Verdant rewards! |
| T1 Secondary (`Driftwood Knot` charm) | `0` *(Shield free Q2)* | `40` | 6-slot parity (`D130`) |
| Bag Upgrade #1: *Ferry Satchel* (+3 slots → 23) | `75` | `75` | Affordable right after A1 (`118` c earned) |
| Optional T1 Kintsugi Mend #1 (Weapon `15` + 4 Armor `24`) | `39` | `39` | Shrine mending (separate from Haru's shop) |
| Supplies (`6×` Small HP `24`, `3×` Med HP `30`, `2×` Seafoam `24`, `1×` Scroll `15`) | `93` | `93` | Drops to `~30–50` c if player crafts potions at camp pot |
| **Total Pre-Tide-Cave Spend** | **257** | **297** | **49%–57% of `522` c earned before Tide Cave** |
| **Cash Entering Tide Cave (Lv 4)** | **~265** | **~225** | Comfortable safety buffer |

### Level 5 Balance (After Tide Cave Easy Clear: `+192` c + `~30` c Junk)

| State / Milestone | Guardian | Duelist | Notes |
| --- | ---: | ---: | --- |
| **Cash on Hand at Level 5** | **~487 c** | **~447 c** | After full T1 gear, Bag #1, T1 mends, and supplies |
| Bag Upgrade #2: *Cedar Pack* (+3 slots → 26, Lv 4) | `-150 c` | `-150 c` | Leaves `~337` / `~297` c |
| T2 Cedar Upgrade (3 bought slots `240` c; 1 free Amber+ from Boss 1) | `-240 c` | `-240 c` (`-130` Cedar Seal) | Guardian buys full T2 immediately (`~97` c left); Duelist completes after 1 Hard run (`+320` c) or early Area 2 |
| Haru's Keepsakes (`180 / 220 / 300` c cosmetics) | Optional sink | Optional sink | Funded cleanly by Tide Cave Hard clears (`+320` first / `+220` repeat) |
| **Level 7 Services (Area 3)** | | | Out of `~4,600` Ch. 1 baseline coins (`plan.md §6`): |
| Bag Upgrade #3: *Keeper's Trunk* (+3 slots → 29) | `300 c` | `300 c` | Total all 3 bags = `525` c |
| **Old Haru T3 Reforge (`D130`)** | `600` weapon + `400` shield = **`1,000 c`** | `600` weapon + `400` charm = **`1,000 c`** | Armor T3 reforge `250` c/slot; `-50` c per `Shrine-Iron Ingot` (max 2 = `-100` c/item) |

---

## 4. Anti-Arbitrage Check for Convenience Stock (`shops.json`)

To satisfy the Region 1 brief's request for `Salted Pine Skewer` and gathering materials in `shops.json` without creating any infinite-coin loop or undermining gathering/crafting (`D159–D161`), every convenience price was verified against both `25%` sell-back and crafting output values:

| Recipe (`recipes.json`) | Output Value | Bought-Mat Cost in `shops.json` | Sell-Back Value of Output | Arbitrage Possible? |
| --- | ---: | ---: | ---: | :---: |
| `2× Small HP Potion` (`2 Sage + 1 Wood`) | `8` c (`2 × 4`) | `2×4 + 1×4 = 12` c | `2` c (`2 × 1`) | **No** (`12 > 8 > 2`) |
| `1× Medium HP Potion` (`3 Sage + 1 Resin`) | `10` c | `3×4 = 12` c *(+ drop Resin)* | `2` c | **No** (`12 > 10 > 2`) |
| `1× Large HP Potion` (`4 Sage + 2 Ash + 1 Ore`) | `20` c | `4×4 + 12 = 28` c *(+ drop Ash)* | `5` c | **No** (`28 > 20 > 5`) |
| `1× Seafoam Draught` (`2 Sage + 1 Carapace`) | `12` c | `2×4 = 8` c + `3` c Carapace sell = `11` c *(monster-gated)* | `3` c | **No** (`11 > 3`; cannot buy Carapace) |
| `2× Salted Pine Skewer` (`1 Carapace + 1 Sage + 1 Wood`) | `16` c (`2 × 8`) | `4 + 4 = 8` c + `3` c Carapace *(monster-gated)* | `4` c (`2 × 2`) | **No** (`11 > 4`; crafting rewards crab hunting) |
| `1× Shrine-Iron Ingot` (`4 Basalt Ore + 2 Pine Wood`) | `18` c sell / `50` c reforge discount | `4×12 + 2×4 = 56` c | `18` c (or `50` c discount) | **No** (`56 > 50 > 18`!) |

Gathering free nodes in the world always beats buying materials from Haru, while buying materials acts solely as a small top-up sink for players short 1–2 herbs or ore.
