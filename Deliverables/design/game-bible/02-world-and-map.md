# 2. World, map and quests

Nothing in this chapter is playable yet. The layout is Decided; Astra has built walkable previews of the island and the cave outside the game.

## The island at a glance

| Scene | Type | Monsters | Hero level |
| --- | --- | --- | --- |
| Haru's Landing | Hub, safe | None | 1 |
| Area 1: Pine Shore | Combat area | Tier A | 1 to 4 |
| Dungeon 1: Tide Cave | Dungeon | Tier A+, Bell Warden | 4 to 5 |
| Area 2: Mist Terraces | Combat area | Tier B | 5 to 7 |
| Dungeon 2: Sunken Temple | Dungeon | Tier B, Lantern Abbot | 7 to 8 |
| Area 3: Torii Heights | Combat area | Tier C | 8 to 10 |
| Dungeon 3: Blank Sanctum | Dungeon | Tier C, Many-Masked | 9 to 10 |

Areas link on foot, and each restored shrine opens the next. The combat arena isn't part of the island; it stays in the game as a permanent test room.

## Region 1: The Dusk Coast

![Astra's layout map of the Dusk Coast. North is up. The road runs from Shipwreck Beach to Shiori and Tide Cave.](img/map.jpg)

One seamless crescent, about 300 × 220 m, holding Haru's Landing and Pine Shore (D121). The main road is about 403 m, a two-minute walk without stops.

| Stop, in road order | What's there |
| --- | --- |
| Shipwreck Beach | The Ward wakes here. No enemies on the way to the village |
| Haru's Landing | Haru's desk and shop, the hub shrine, Sachi, Ren and Yuzu |
| South-West Meadow (A1) | Packs 1A to 1D |
| Pine Shore Shrine | The class choice, on Shrine Hill |
| Shrine Forest Belt (A2) | Packs 2A to 2C |
| Standing Stones Plateau (A3) | Packs 3A to 3D |
| Volcanic Terraces (A4) | Packs 4A to 4D |
| Tide Cave Sea-Gate | Stone landing with Issei and Shiori |

### Travel rules

| Rule | Value |
| --- | --- |
| Speed outside combat | 3.4 m/s (Decided, not built) |
| Speed in combat | 2.1 m/s (Built) |
| Jumping | None. Climbing only at marked places |
| Fast travel | Free warps between 3 lanterns: Haru's Landing, Pine Shore Shrine, Sea-Gate Landing. Press `F` at a lit one or click it on the map. Out of combat only, and a hit cancels it (D165) |
| Map | North-up minimap at the top right, plus a painted map on `M` (D164) |
| Walkable water edge | The inner cove's south half. The north-east curve is blocked |
| Sealed for later | North-east headland (Area 2), the village's east pier, the west cliff arch |

### Packs

15 packs, 56 monsters. M melee cultist, C caster, U summoner, E elite, K Breaker Crab.

| Zone | Packs |
| --- | --- |
| A1 Meadow | 1A: 3M · 1B: 2M 1K · 1C: 4M · 1D: 3M |
| A2 Forest | 2A: 3M 1C · 2B: 3M · 2C: 3M 1C |
| A3 Plateau | 3A: 3M 1C · 3B: 2M 2C · 3C: 3M 1C · 3D: 2M 1C 1E |
| A4 Terraces | 4A: 3M 1C · 4B: 2M 1U · 4C: 3M 2C · 4D: 3M 1E |

| Pack rule | Value |
| --- | --- |
| Give up the chase | 14 m from home |
| Respawn after the last one dies | 60 s, 120 s for packs with an elite |
| Distance between packs | At least 22 m |
| Wake up / go to sleep | 36 m / 44 m from the hero |
| Most active enemies | 10 on the island |

### Gathering spots

**Decided, not built** (D160). Press `F` for 1.2 s at a glinting spot, out of combat. No tools and no EXP. Moving, dodging or being hit cancels it.

| Material | Spots | Where | Comes back after |
| --- | --- | --- | --- |
| Dusk Sage | 6 | Meadow, forest | 90 s |
| Pine Wood, sometimes Sea-Salt Resin | 5 | Beaches, forest | 120 s |
| Basalt Ore | 3 | Standing Stones, terraces | 180 s |

Each gives 1 or 2. What they make is in [chapter 5](05-progression.md).

## Shrines

Seven: the hub, one per area and one inside each dungeon. The Sea-Gate lantern is a free warp point, not an eighth shrine.

- No enemies inside the safe radius: 12 m at the hub, 10 m in areas, 8 m in dungeons.
- Save point, respawn point, and where the game resumes. The game also saves by itself in one slot after quests, shopping, travel, chests, level-ups, dungeon visits and on quitting (D165). The save slot itself, and saving at level-ups, quests, dungeon clears, deaths and on quitting, are **Built** (D169); see [chapter 5](05-progression.md).
- Kintsugi mending and Checkpoint Scrolls (15 coins, returns you to a shrine).
- Restoring one is free.

**Dying** costs 5% of the current level's EXP bar, never a level (**Built**, D169), and returns you to the last shrine with everything else (Decided).

## Story quests, Area 1

Times are design estimates. Old Haru gives the first four; Shiori gives the fifth.

| # | Quest | What happens | EXP | Coins | Unlocks | Min |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | **Haru's Fine** | Clear 1A and 1B bare-fisted, bring back 3 ferry tags | 345 | 30 | Shop, hub shrine, 2 small potions | 11 |
| 2 | **The Ruined Shrine** | Clear 1D, then a courtyard wave of 3 to 4 cultists. Meet the fallen warriors, try both classes, choose one for good. Relight the shrine, then clear 2C | 355 | 30 | Class weapon, basics and evade; the skills follow by level (D172). Boots | 14 |
| 3 | **Lantern Circuits** | Clear 3A, 3B and 3D, relight 3 trail lanterns. First elite | 365 | 30 | Gloves, 2 small potions | 11 |
| 4 | **The Sea-Gate Watch** | Clear 4A, 4B and 4C, meet Issei and Shiori | 375 | 30 | Sea-Gate warp, Tide Cave Easy, 1 scroll | 11 |
| 5 | **Tide Cave** | Clear the dungeon with Shiori | 385 + 975 | 32 + 120 | Awakened weapon, first Leaf, Amber-or-better item, large potion, Hard mode, Area 2 | 18 to 21 |

## Side requests, Area 1

| # | Request | Giver | Task | EXP | Coins | Reward |
| --- | --- | --- | --- | --- | --- | --- |
| S1 | Driftwood Salvage | Ren | Find 3 crates on the beaches | 145 | 20 | Small potion |
| S2 | West Cliff Tent Raid | Yuzu | Clear 1C, recover her cloth | 150 | 20 | Small potion |
| S3 | Fallen Offerings | Sachi | Clear 2A and 2B, find 3 bells | 155 | 20 | Medium potion |
| S4 | Haru's Torn Page | Haru | Find a ledger page past 2B | 155 | 20 | Checkpoint Scroll |
| S5 | The Bowed Circuit | Haru | Clear 3B, read 3 stones clockwise | 160 | 20 | Medium potion |
| S6 | Cove-Rim Watch | Sachi | Clear 3C, douse the brazier | 165 | 20 | Medium potion |
| S7 | Cinder Circle | Issei | Stop the summoner at 4B | 170 | 21 | 2 small potions |
| S8 | Headland Warden | Issei | Beat the elite at 4D. The one at 3D doesn't count | 175 | 21 | Pine Cape (fashion), Checkpoint Scroll |

**Quest items (D157).** Their tab in the inventory is Merging (D176); the quests that need them aren't built. They have their own tab, take no bag slots, can't be sold, and drop every time while the quest is active.

| Quest | Item | From |
| --- | --- | --- |
| 1 | 3 Ferry Tags | Pack 1B |
| 5 | First readable Leaf | Behind the torii after the Bell Warden |
| S1 | 3 Cargo Crates | Beaches |
| S2 | Indigo Wave Cloth | Pack 1C |
| S3 | 3 Offering Bells | Packs 2A and 2B |
| S4 | Torn Ledger Page | The pines north of 2B |
| S7 | Spent Censer Shard | The summoner at 4B |
| S8 | Braided Warden Cord | The elite at 4D only |

**Area 1 totals:** 4,539 EXP (D168), about 710 coins, 142 to 150 minutes. That lands just inside level 5.

Only two armour pieces are free in Area 1, the boots and the gloves, so the shop matters. The gloves were a ring until D146.

## Areas 2 and 3

Structure and rewards are a framework **Proposal**. Both areas borrow Haru and Shiori as quest givers until each gets one new NPC (D127).

| # | Story quest | EXP | | # | Story quest | EXP |
| --- | --- | --- | --- | --- | --- | --- |
| 6 | Above the Mist | 400 | | 11 | The Red Climb | 450 |
| 7 | The Upland Shrine | 410 | | 12 | Torii Heights Shrine | 465 |
| 8 | The Silent Causeway | 420 | | 13 | Names Left Behind (Haru's one hint) | 475 |
| 9 | The Temple Brazier | 430 | | 14 | The Blank Approach | 485 |
| 10 | Sunken Temple | 440 + 1,300 | | 15 | Blank Sanctum | 495 + 1,550 |

| Side requests | EXP each | Fashion reward |
| --- | --- | --- |
| Area 2: S9 Wet Ledger Ink, S10 Terrace Lanterns, S11 Cedar Planks, S12 The Quiet Wash, S13 Bowed Steps, S14 Brazier Oil, S15 Moss-Covered Gate, S16 Ferryman's Hat | 180 to 205 | Ferry Hat (S16) |
| Area 3: S17 Salt-Caked Plates, S18 Unanswered Lanterns, S19 Broken Steps, S20 Empty Nets, S21 The Quiet Verse, S22 Four Bowed Menhirs, S23 Ash on the Arch, S24 The Last Watchman | 205 to 230 | None |

Dungeon 2 gives the Dusk Outfit and Dungeon 3 the Seam Weapon Skin. If content costs too much, side requests drop from 24 to 16 with the same total EXP.

## Quest rules

- Hand-made and tied to the lore: kill, deliver, explore, puzzle. No filler kill counts.
- Paid once. No daily or timed tasks.
- Lost words may be blank in dialogue, never in a quest goal.
