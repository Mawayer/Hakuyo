# 5. Progression

**Levels, EXP, coins and saving are Built** (D169), and the weapon awakening in the boss fight is Built. The bag, gear, looks, potions and monster drops are **Built** (D176 to D180), and the weapons' looks are **Built** (D182). Damage that grows with level and weapon is **Built** (D193). The rest is not built. Numbers are first-model values from the design unless marked.

## Levels

Cap 10 in Chapter 1; 50 is the long-term target. No skill tree, no stat points and no rested EXP. Stats grow by themselves. Skill points that strengthen skills are **Planned** ([chapter 3](03-classes-and-skills.md)).

Skills are shown in the skill window (`K`), which greys out what you haven't unlocked yet. The window is Built (D154). Which skill opens at which level is **Built** (D172); the table is in [chapter 3](03-classes-and-skills.md).

| Level | EXP to next | HP | MP | Weapon hit |
| --- | --- | --- | --- | --- |
| 1 | 800 | 50 | 30 | 3 to 7 |
| 2 | 940 | 58 | 33 | 4 to 8 |
| 3 | 1,110 | 66 | 36 | 4 to 9 |
| 4 | 1,310 | 74 | 39 | 5 to 10 |
| 5 | 1,550 | 82 | 42 | 5 to 11 |
| 6 | 1,830 | 90 | 45 | 6 to 12 |
| 7 | 2,160 | 98 | 48 | 7 to 13 |
| 8 | 2,550 | 106 | 51 | 7 to 13 |
| 9 | 3,010 | 114 | 54 | 7 to 14 |
| 10 | Cap | 122 | 57 | 8 to 15 |

**Known issue:** level 8's weapon hit equals level 7's, so level 8 adds no attack. The MP column goes when MP is removed (**Planned**).

### How damage grows

**Built** (D193). Growth = (the middle of the level's weapon hit + the middle of the weapon's own) ÷ 6.5. It multiplies everything the hero deals. The bag shows it as **ATK**, and a weapon's card shows its share.

| Level | First weapon (+1 to +2) | Tier 2 (+2 to +4) | Rare (+3 to +4) | Tier 3 (+3 to +6) |
| --- | --- | --- | --- | --- |
| 1 | 100% | – | – | – |
| 2 | 115% | – | – | – |
| 3 | 123% | – | – | – |
| 4 | 138% | 162% | 169% | – |
| 5 | 146% | 169% | 177% | – |
| 7 | 177% | 200% | 208% | 223% |
| 10 | 200% | 223% | 231% | 246% |

- A hit doesn't roll between the two numbers: the middle counts, so the same hit always deals the same (D200, which replaces D48).
- The arena stays at level 1, so its fights stay comparable. A better weapon does count there.
- The Tier 4 trial pair hits like Tier 3 until it has numbers of its own.

### Where EXP comes from

| Source | Total | Share |
| --- | --- | --- |
| Story quests | 6,300 | 35% |
| Side requests | 4,620 | 26% |
| Dungeon first clears | 3,825 | 22% |
| Monster kills | 3,020 | 17% |
| **All** | **17,765** | Levels need 15,260 |

**Area 1, one clear of the island** (the balance audit's calculation of `main`, not a playtest). Level 4 starts at 2,850 and level 5 at 4,160.

| Path | Before Tide Cave | End of Region 1 |
| --- | --- | --- |
| Every quest and every camp once, with the seven-room cave | 2,843, 7 short of level 4 | 4,269, level 5 |
| The same in today's build, with the one-room cave | 2,843 | 4,203, level 5 |
| Sparing camps 1C and 4D, and skipping 2A | 2,815 | 4,241, level 5 |
| Story only | Locked: Quest 3 needs level 2 and Quest 2 ends at 734 of 800 | Not reachable |

The plan's table (D168) reaches 4,539. It assumes 193 island kills, about three clears, and puts S2 before Quest 2, though S2 opens only after it.

**Planned** (agreed Dec 24): no level gates on story quests, and more EXP from quests and monsters, values to be tuned ([chapter 2](02-world-and-map.md)).

| Monster tier | EXP | Coins (60% chance) |
| --- | --- | --- |
| A / B / C | 2 / 4 / 6 | 2 / 4 / 7 |

The tiers count as level 2, 5 and 8. Tide Cave Hard's monsters are tier **A+**: level 4, the same pay as A (D175), so a level 5 hero gets the run's full `99` kill EXP. **Built** in the data; the playable dungeon is still to come.

- Full EXP up to 2 levels above a monster, half at 3 to 4 above, a tenth from 5 above.
- An elite pays three times the EXP and always 4 coins (tier A). A Bound Shade pays nothing.
- Dying costs 5% of the bar, a half rounded up: 40 at level 1, 66 at level 4, 151 at level 9. It never takes a level.
- The chapter plan has a player who skips every side request still reach level 9. That is **Planned**: today the story's level gates stop that player in Region 1.

### What works today

**Built** (D169).

- **The arena has its own level and coins** (Lior, D169). You level up there, but nothing you earn reaches the story (D81). Its stats stay at 100 HP and 30 MP at every level, so fights stay comparable (*pick*).
- **In the story** a level raises HP and MP. Mid-fight too, you get only the new HP and MP: **no full heal** (Lior, D169).
- The weapon hit column feeds the damage growth above (D193).
- For now a kill puts its coins straight into your purse (Lior, D169), and its drops straight into your bag (Built, D179).
- All numbers are in `data/*.json`: `levels`, `monsters`, `quests`, `dungeons`.

### Saving

**Built** (D169). One slot, `save_slot_1.json`, with the story hero and, apart from it, the arena's level and coins. The bag, worn gear and looks of both are in it too (Built, D177); a save from before them still loads.

| | |
| --- | --- |
| Saves by itself | Level-up, quest, dungeon clear, death, closing the inventory after a change, closing the game |
| By hand | **Save & Quit** on the pause card |
| Safe writing | Into a second file first, checked, then swapped in. The save before it stays as a backup |
| A damaged save | The backup loads and the game says so. The damaged file is kept beside it |
| A save from a newer version | Left alone, and nothing is saved over it |

**Built** too: quests, the story's choices, lanterns, travel, the shop and the chest save too, and you wake at the last lantern.

## The weapon ladder

Your class weapon grows with the story. The only thing that can replace it is a rare boss drop.

This section follows Neon's plan (`Deliverables/design/progression/plan.md`), approved by Lior on Dec 22.

| Stage | When | How | Weapon hit | Status |
| --- | --- | --- | --- | --- |
| Bare fists | Level 1 | You wake with nothing | – | Built |
| **Tier 1**, dormant | Quest 2 | Taken up from the fallen warrior | +1 to +2 | Built, its damage too (D193) |
| **Tier 2**, awakened | Bell Warden at 45% HP | The echo wakes the weapon mid-fight. Its name burns in: **Holdfast** or **Ebb & Flood**. In the bag it is still called Dawnbell Pike or First Light Twins | +2 to +4 | The +15% in the fight is Built; the weapon's own damage is Built (D193) |
| **Tier 2, rare** | From the Bell Warden's chest | Frostleaf or Tidecrest, by luck | +3 to +4 | Built, its damage too (D193) |
| **Tier 3**, reforged | From level 7 | Old Haru, 600 coins | +3 to +6 | Built, its damage too (D193) |

**Frostleaf**, the blue crystal pair, was the Duelist's starting look. D140 saves it for a later drop, so the start looks humble and has room to grow.

### How the look steps up

D142. The models and trail colours are **Built** (D182, chapter 9), and so are the damage steps (D193). Start plain, and get brighter with each step.

| Stage | Weapon | Attack effects |
| --- | --- | --- |
| Tier 1 | Plain weathered steel | Pale grey trails, quiet |
| Tier 2 | Gold seams, legible name | Brighter: warm cream for the Guardian, ice white for the Duelist |
| Rare drop | Frostleaf twin blades, or a Tidecrest pike | Azure and crystal. Looks only, no element |
| Tier 3 | Shrine-Iron with gilded seams | Full gold kintsugi |

### The boss chest and rare drops

**Built** for the Bell Warden (D143, D189). In the story the chest is his bell's counterweight: when he lets go of the rope, it comes up. Every boss drops a reward chest on every clear, bosses 2 and 3 included, and **the chest openly shows its odds**, for example "8%" beside the blue swords. The pull of a gacha, with nothing hidden and no real money.

| Clear | Chest |
| --- | --- |
| First | Bigger: the first-clear rewards and the rare weapon and armor rolls |
| Repeat | Small: the boss coins and the rare weapon and armor rolls |

The odds and the guarantee are shown each time. Kill EXP is paid as usual.

The Bell Warden's chest can hold **Frostleaf** (Duelist) or the **Tidecrest Pike** (Guardian): Amber, two bonuses, weapon hit +3 to +4.

It can also hold a rare Armor piece, rolled separately from the weapon (D148, D158): the **Sea-Gate Bulwark** (Guardian) or the **Tidewalker Haori** (Duelist).

| Rare armor | Easy | Hard |
| --- | --- | --- |
| Chance | 10% | 25% |
| Each miss adds | 5% | 12.5% |
| Certain by | Clear 8 | Clear 4 |

A duplicate armor pays 40 coins and a duplicate weapon 60, and Haru can reforge it to Tier 3 with its look kept. The first Hard clear pays 100 coins extra.

| | Easy | Hard |
| --- | --- | --- |
| Chance | 8%, +4% per miss | 20%, +10% per miss |
| Certain by | 10th clear | 5th clear |

A duplicate pays 60 coins. Either weapon can be reforged to Tier 3, and its look can be kept as a skin. Bosses 2 and 3 start at 10%, add 5% a miss and are certain by clear 8. Boss 2's rare armor is a helmet and Boss 3's is gloves; what the items are is **Open**.

### Elements, later

**Planned for Chapter 2 on. Chapter 1 has no weapon elements**, although cinder casters can burn you.

| Element | Colour | Effect |
| --- | --- | --- |
| Ice | `#65E5FF` | Slow 40% |
| Fire | `#FF8A2B` | Burn |
| Wind | `#A6F5D4` | +10% attack tempo |
| Lightning | `#FFF275` | Arcs to 1 or 2 more enemies |

## Gear

**Built** (D146, D177). Chapter 1 has six slots:

| Slot | What it is |
| --- | --- |
| Weapon | Pike or twin blades |
| Secondary | The Guardian's Kite Shield, or a **charm** the Duelist buys (D130). It used to be called the offhand |
| Helmet | Can be hidden with a toggle |
| Armor | One full outfit, no separate top and bottom |
| Gloves | Take the place of the ring |
| Boots | |

Helmet, Armor, Gloves and Boots show on the hero. Every helmet, armor and pair of gloves has a shape of its own, after its icon in the bag (**Built**, D214, D215); boots are painted on. Heavy armor for the Guardian, light for the Duelist. The stats below are Neon's plan (`Deliverables/design/armor-gear/plan.md`), in the game for playtest; every piece is a row in `data/items.json`.

| Whole set of Helmet, Armor, Gloves and Boots | Tier 1 | Tier 2 | Tier 3 |
| --- | --- | --- | --- |
| Guardian | +11 HP, +1 defence, +1% crit | +24 HP, +2 defence, +2% crit | +40 HP, +3 defence, +4% crit, +5% crit damage |
| Duelist | +6 HP, +3 MP, +1 defence, +2% crit | +15 HP, +6 MP, +2 defence, +6% crit, +5% crit damage | +25 HP, +10 MP, +3 defence, +10% crit, +10% crit damage |

- Each class keeps its own six slots. The weapon and the Guardian's shield can be swapped, not taken off.
- A piece you swap out goes to the bag slot the new one came from. Putting gear on never heals.
- Tier 2 needs level 4 and Tier 3 level 7, in the story only.

| Secondary | Tier 1 | Tier 2 | Tier 3 |
| --- | --- | --- | --- |
| Kite Shield | Quest 2, free | Awakens with the pike | 400 coins |
| Guard meter | 1.0× max HP | 1.10× | 1.20× |
| Kite's bonus | +1 max HP | +3 | +5 |
| Duelist charm | Driftwood Knot, 40 | Cedar Seal, free in the Warden's first chest (priced 130) | Shrine-Iron Talisman, 400 |
| Charm's bonus | +1 max HP, +2 MP, +5% crit damage | +3, +4, +10% | +5, +6, +15% |

| Tier | Name | Level | Price of a helmet, armor, gloves or boots |
| --- | --- | --- | --- |
| 1 | Driftwood | 1 | 25 |
| 2 | Cedar | 4 | 80 |
| 3 | Shrine-Iron | 7 | 250 |

The design doc also prices Tier 1 and 2 weapons (60 and 200) and shields. The story now supplies those, so the numbers only set mending costs.

### Rarity

Each rarity gets the Hakuyō leaf effects (D152). Drifting leaves show from Verdant up: 3 for Verdant, 6 for Amber (D180, D182), as a proposal. Until gear rolls its own rarity, Tier 1 is Blank, Tiers 2 and 3 are Verdant, and boss rares are Amber. The bonuses in the table don't roll yet.

| Rarity | Colour | Bonuses |
| --- | --- | --- |
| Blank | `#F2F2F2` white | 0 |
| Verdant | `#5CC975` green | 1 |
| Amber | `#F09A3E` orange | 2 |
| Crimson | `#E04452` red | 3 |
| Gilded | `#F5C84B` gold | Any mended item |

Bonuses: +2 max HP, +1 to the weapon's high hit, +3% crit chance, +2 HP per potion, or +10% guard refill. Rarity never multiplies base stats.

### Drops

**Built** (D158, D179) for monsters; ordinary dungeon chests are not built, and the Amber item of a boss's first clear waits for rarity rolls. Finds go straight into the bag; with a full bag they are lost, and the screen says so. A dropped piece is the plain one of the area's tier: Blank at Tier 1, Verdant at Tiers 2 and 3. It can be a shield or charm, never a weapon. Gear drops only for your class. Bound Shades drop nothing, and crabs drop no gear.

| Drop | Chance |
| --- | --- |
| Coins | 60%: 2, 4 or 7 by area. An elite always drops 4 |
| Gear | 3 / 4 / 5% by area (70% Blank, 25% Verdant, 5% Amber) |
| Junk to sell, or a crafting material | 15%, or 20% from summoners |
| Elite | 15% gear, 25% medium potion, 35% Tide-Etched Shard (8 coins) |
| Small potion | 8% |
| Medium potion | 4%, tier B and C |
| Ordinary dungeon chest | Always one item (50% Blank, 35% Verdant, 15% Amber), a 50% chance of a large potion, and 12 coins |
| Boss, first clear | One Amber-or-better item and a large potion, in the chest. Two potions from the Many-Masked |

## Kintsugi mending

**Planned.** At a shrine, pay coins to mend worn gear with gold.

| Mend | Cost, share of the item's price | Needs |
| --- | --- | --- |
| 1st | 25% | Tier 1 |
| 2nd | 50% | Tier 2 |
| 3rd | 100% | Tier 3 |

Each mend adds one random bonus, and mended gear becomes Gilded. **Mends carry forward** when the weapon awakens or is reforged (D130). Mending one weapon all the way costs 15 + 100 + 600 = 715 coins if you do it as you go, against 1,050 on a new Tier 3 weapon. A third mend also gives a small passive, which is **Open**.

## Light crafting

**Planned** (D161). Six recipes at any lit shrine or Old Haru's camp pot. No profession levels, no failure, no coin cost and no EXP.

| Makes | Needs | From |
| --- | --- | --- |
| 2 small potions | 2 Dusk Sage, 1 Pine Wood | Quest 1 |
| Medium potion | 3 Dusk Sage, 1 Sea-Salt Resin | Quest 2 |
| Large potion | 4 Dusk Sage, 2 Pale Ash, 1 Basalt Ore | Level 4 or Boss 1 |
| Seafoam Draught | 2 Dusk Sage, 1 Crab Carapace | Quest 1 |
| 2 Salted Pine Skewers | 1 Crab Carapace, 1 Dusk Sage, 1 Pine Wood | Quest 1 |
| Shrine-Iron Ingot | 4 Basalt Ore, 2 Pine Wood | Level 4 or Boss 1 |

The ingot sells for 18 coins, or takes 50 off a Tier 3 reforge, two per item at most. Sage, wood and ore are gathered ([chapter 2](02-world-and-map.md)); ash and carapace come from monsters, and resin from trees or cultists.

## Money

About 4,600 coins are earned in the chapter; the story gives the first two weapon tiers, so all the gear and bags cost about 2,895 for the Guardian and 3,065 for the Duelist. Three weapon mends take another 715, which leaves roughly 990 or 820 for potions, scrolls and other mends.

| Item | Price |
| --- | --- |
| Potion: small / medium / large (heals 10 / 25 / 50) | 4 / 10 / 20 |
| Seafoam Draught: removes Burn, +12 HP | 12 |
| Salted Pine Skewer: +5 max HP for 10 minutes, eaten out of combat | Not sold |
| Checkpoint Scroll: 2 s to use, not in a boss fight | 15 |
| Bags: Ferry Satchel / Cedar Pack / Keeper's Trunk (+3 slots each) | 75 / 150 / 300 |
| Selling back | 25% of the price; junk and ingots at full value |

- **Built** (D159, D178): potions stack to 100 and are drunk with `G`. How they heal and the wait between them are in [chapter 4](04-combat-systems.md) (D210). It uses the potion you pinned, or the smallest one that covers what you lost, and not at full HP. No MP potions. The skewer's bonus doesn't stack and ends on death.
- **Built** (D166, D176): the bag holds 20 slots, 29 with all three bags. Materials share it; quest items and cosmetics take no slots.
- **Old Haru's shop** opens after Quest 1 and is the only one in Area 1 (D162). **Built:** tabs Buy, Sell and Reforge. Tier 1 armor from Quest 2, Tier 2 and keepsakes after Boss 1, bags one after another. He sells no weapons.
- Coins are picked up by walking over them, items with `F`.

**Planned** (agreed Dec 24): potions heal a share of max HP, half at once and half over 5 s, with a 15 s wait ([chapter 4](04-combat-systems.md)), and MP leaves all gear ([chapter 3](03-classes-and-skills.md)).

## Fashion

**Built** (D149, D180): wearing them works. Haru's three keepsakes can be earned in the story; the arena has every look to try. Cosmetics are separate from gear and have no stats.

- **Where they come from:** bosses, Old Haru's coin shop and quests. Monsters never drop them.
- **How they show:** always over your gear. Take one off and it returns to the inventory, and the gear shows again.
- **Helmet toggle:** hides only the gear helmet. A cosmetic hat stays.
- **What covers what:** an outfit covers armor, boots and shoulder pads; a hat replaces the helmet; a cape covers the shoulder pads and plates, and the rest of the chest still shows.

| Piece | From |
| --- | --- |
| Castaway Clothes | Everyone, from the start |
| Pine Cape | S8, once it has a new design. Out of the game until then (**Built**, D222) |
| Ferry Hat | S16 |
| Dusk Outfit | Dungeon 2 |
| Seam Weapon Skin | Dungeon 3 |
| Woven Rain Kasa | Haru, 180 coins, after Boss 1 |
| Dockworker Mantle | Haru, 220 coins, after Boss 1 |
| Shrine-Keeper's Coat | Haru, 300 coins, after Boss 1 |

**Proposal:** the looks of rare boss drops as cosmetics, and cosmetics earned by achievements.
