# 5. Progression

**Almost nothing here is built.** The arena has no levels, loot or coins. The one Built piece is the weapon awakening in the boss fight. Numbers are Decided first-model values unless marked.

## Levels

Cap 10 in Chapter 1; 50 is the long-term target. No skill tree, no stat points and no rested EXP. Growth is automatic.

Skills are shown in the skill window (`K`), which greys out what you haven't unlocked yet. The window is Merging (D154). A later layer of small glyph-style tweaks per skill is Decided, not built; see [chapter 3](03-classes-and-skills.md).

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

### Where EXP comes from

| Source | Total | Share |
| --- | --- | --- |
| Story quests | 6,300 | 35% |
| Side requests | 4,620 | 26% |
| Dungeon first clears | 3,825 | 22% |
| Monster kills | 3,020 | 17% |
| **All** | **17,765** | Levels need 15,260 |

The rest is margin for deaths and skipped content. The Area 1 quest plan trims a little from these totals; see [chapter 13](13-open-questions.md).

| Monster tier | EXP | Coins (60% chance) |
| --- | --- | --- |
| A / B / C | 2 / 4 / 6 | 2 / 4 / 7 |

- Full EXP up to 2 levels above a monster, half at 3 to 4 above, a tenth from 5 above.
- Dying costs 5% of the bar: 40 at level 1, 66 at level 4, 151 at level 9.
- Skipping every side request still reaches level 9.

## The weapon ladder

Your class weapon grows with the story. The only thing that can replace it is a rare boss drop.

This section follows Neon's plan (`Deliverables/design/progression/plan.md`), approved by Lior on Dec 22.

| Stage | When | How | Weapon hit | Status |
| --- | --- | --- | --- | --- |
| Bare fists | Level 1 | You wake with nothing | – | Built |
| **Tier 1**, dormant | Quest 2 | Taken up from the fallen warrior | +1 to +2 | Decided |
| **Tier 2**, awakened | Bell Warden at 45% HP | The echo wakes the weapon mid-fight | +2 to +4 | Built in the arena as +15% damage |
| **Tier 2, rare** | From the Bell Warden's chest | Frostleaf or Tidecrest, by luck | +3 to +4 | Decided |
| **Tier 3**, reforged | From level 7 | Old Haru, 600 coins | +3 to +6 | Decided |

**Frostleaf**, the blue crystal pair, was the Duelist's starting look. D140 saves it for a later drop, so the start looks humble and has room to grow.

### How the look steps up

**Decided, not built** (D142). Start plain, and get brighter with each step.

| Stage | Weapon | Attack effects |
| --- | --- | --- |
| Tier 1 | Plain weathered steel | Pale grey trails, quiet |
| Tier 2 | Gold seams, legible name | Brighter: warm cream for the Guardian, ice white for the Duelist |
| Rare drop | Frostleaf twin blades, or a Tidecrest pike | Azure and crystal. Looks only, no element |
| Tier 3 | Shrine-Iron with gilded seams | Full gold kintsugi |

### The boss chest and rare drops

**Decided, not built** (D143). Every boss drops a reward chest on every clear, bosses 2 and 3 included, and **the chest openly shows its odds**, for example "8%" beside the blue swords. The pull of a gacha, with nothing hidden and no real money.

| Clear | Chest |
| --- | --- |
| First | Bigger: the first-clear rewards and the rare weapon roll |
| Repeat | Small: the boss coins and the rare weapon roll |

The odds and the guarantee are shown each time. Kill EXP is paid as usual.

The Bell Warden's chest can hold **Frostleaf** (Duelist) or the **Tidecrest Pike** (Guardian): Amber, two bonuses, weapon hit +3 to +4.

| | Easy | Hard |
| --- | --- | --- |
| Chance | 8%, +4% per miss | 20%, +10% per miss |
| Certain by | 10th clear | 5th clear |

A duplicate pays 60 coins. Either weapon can be reforged to Tier 3, and its look can be kept as a skin. Which rare weapons bosses 2 and 3 hold is **Open**.

### Elements, later

**Decided for Chapter 2 on. Chapter 1 has no weapon elements**, although cinder casters can burn you.

| Element | Colour | Effect |
| --- | --- | --- |
| Ice | `#65E5FF` | Slow 40% |
| Fire | `#FF8A2B` | Burn |
| Wind | `#A6F5D4` | +10% attack tempo |
| Lightning | `#FFF275` | Arcs to 1 or 2 more enemies |

## Gear

Ten slots exist; six are used in Chapter 1: weapon, offhand, helmet, chest, boots and one ring. The Guardian's offhand is the Kite Shield. The Duelist buys a **charm** instead (D130).

| Offhand | Tier 1 | Tier 2 | Tier 3 |
| --- | --- | --- | --- |
| Kite Shield | Quest 2, free | Awakens with the pike | 400 coins |
| Guard meter | 1.0× max HP | 1.10× | 1.20× |
| Duelist charm | Driftwood Knot, 40 | Cedar Seal, 130 | Shrine-Iron Talisman, 400 |
| Bonus | +1 max HP | +3 | +5 |

| Tier | Name | Level | Other slot price | Bonus |
| --- | --- | --- | --- | --- |
| 1 | Driftwood | 1 | 25 | +1 max HP |
| 2 | Cedar | 4 | 80 | +3 max HP |
| 3 | Shrine-Iron | 7 | 250 | +5 max HP |

The design doc also prices Tier 1 and 2 weapons (60 and 200) and shields. The story now supplies those, so the numbers only set mending costs.

### Rarity

| Rarity | Colour | Bonuses |
| --- | --- | --- |
| Blank | `#F2F2F2` white | 0 |
| Verdant | `#5CC975` green | 1 |
| Amber | `#F09A3E` orange | 2 |
| Crimson | `#E04452` red | 3 |
| Gilded | `#F5C84B` gold | Any mended item |

Bonuses: +2 max HP, +1 to the weapon's high hit, +3% crit chance, +2 HP per potion, or +10% guard refill. Rarity never multiplies base stats.

### Drops

| Drop | Chance |
| --- | --- |
| Gear | 3 / 4 / 5% by area (70% Blank, 25% Verdant, 5% Amber) |
| Junk to sell | 15% |
| Small potion | 8% |
| Medium potion | 4%, tier B and C |
| Ordinary dungeon chest | Always one item (50% Blank, 35% Verdant, 15% Amber), and a 50% chance of a large potion |
| Boss, first clear | One Amber-or-better item and a large potion, in the chest |

## Kintsugi mending

The only crafting. At a shrine, pay coins to mend worn gear with gold.

| Mend | Cost, share of the item's price | Needs |
| --- | --- | --- |
| 1st | 25% | Tier 1 |
| 2nd | 50% | Tier 2 |
| 3rd | 100% | Tier 3 |

Each mend adds one random bonus, and mended gear becomes Gilded. **Mends carry forward** when the weapon awakens or is reforged (D130). Mending one weapon all the way costs 15 + 100 + 600 = 715 coins if you do it as you go, against 1,050 on a new Tier 3 weapon. A third mend also gives a small passive, which is **Open**.

## Money

About 4,600 coins are earned in the chapter; the story gives the first two weapon tiers, so all the gear and bags cost about 2,895 for the Guardian and 3,065 for the Duelist. Three weapon mends take another 715, which leaves roughly 990 or 820 for potions, scrolls and other mends.

| Item | Price |
| --- | --- |
| Potion: small / medium / large (heals 10 / 25 / 50) | 4 / 10 / 20 |
| Checkpoint Scroll | 15 |
| Bags: Ferry Satchel / Cedar Pack / Keeper's Trunk (+3 slots each) | 75 / 150 / 300 |
| Selling back | 25% of the price |

- Potions share a 10 s cooldown, stack to 100 and are drunk with `G`. No MP potions.
- The bag holds 20 slots, 29 with all three bags.
- Coins are picked up by walking over them, items with `F`.

## Fashion

A separate layer with no stats. Chapter 1 has four pieces, never random drops: Pine Cape (S8), Ferry Hat (S16), Dusk Outfit (Dungeon 2) and Seam Weapon Skin (Dungeon 3). The Frostleaf and Tidecrest looks would be an exception; see [chapter 13](13-open-questions.md).
