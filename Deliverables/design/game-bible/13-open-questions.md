# 13. Open questions and conflicts

## Decisions waiting for Lior

The first group blocks work that is coming soon.

| # | Question | Why it matters |
| --- | --- | --- |
| 1 | **Is the unlock order right?** Lior asked for skills to open with levels; the order in D172 (levels 2 to 5) is Claude's pick | Each skill's rule is one line in `skill_catalog.gd` |
| 2 | **Damage multiples for both classes** | Blocks real campaign numbers |

| Later question | Source |
| --- | --- |
| Should the Guardian's counter need a **timed** perfect block? Today any blocked hit opens it for 3 s | D171 |
| Is Blade Spiral the right skill for the Duelist's combo button, now that Flurry is never suggested? | D171 |
| Where exactly does the combo hint sit on screen? To be judged by eye | Prompt plan, point 3 |
| Does the shield's gold glint stay bright for the whole 3 s Bash window? | Prompt plan, point 5 |
| Does the Guardian start with the Weathered Kite, as now, or change to a kite at the awakening? | Progression plan, point 4; D182 |
| What are the rare weapons and armor of bosses 2 and 3? Their odds are set (D158) | World systems plan |
| Is the leaf effect right for each rarity, now that Verdant and weapons have it too? It is in the game to look at | D152, D180, D182 |
| Are Stormfork and Cinder & Gale in the game at all? Pack 39 offers them as a Tier 4 trial; only the arena gives them | D182 |
| Do the armor stats feel right? Neon's table is in the game for playtest | D177 |
| Should finds lie on the ground when the bag is full, instead of being lost? | D179 |
| Do achievements give cosmetics? | Armor plan, section 6 |
| Is 170 coins for the Duelist's first two charms fair, when the Guardian's shield is free? | Progression plan, point 5 |
| What does Shiori give at her shrine, now that the shield comes at Quest 2? | C2 |
| Does Shiori appear at later shrines? | OD-6 |
| How much does Chapter 1 reveal about the aunt? | OD-2 |
| Do shrines, boards and landmarks give quests? | OD-5 |
| How far do renames go beyond "the Ward"? | OD-7 |
| What replaces two armour rewards in Area 1? The quest plan suggests potions and a scroll | OD-3 |
| What do per-level passives and third-mend passives do? | D102, D122 |
| Is the Guardian too much sturdier than the Duelist? Defence 5 against 1, plus a meter | C7 |
| Who is the second woman, who carried the Ward off the island? | D186 |
| Should the memories, the lantern defence and the low water be built out as the story describes? They are simple versions now | D188 |
| Easy and Hard for dungeons 2 and 3? | D131 |
| Is the name Hakuyō free to use? | D76 |
| A cheaper outline for Medium? | D74 |

### From the Dec 24 decisions

| Question | Why it is open |
| --- | --- |
| Which potions heal 50%, and what do medium, large and the Seafoam Draught heal? | Only "small 30%, big 50%" is agreed, and there are three sizes |
| Are Medium's multipliers, rewards and unlock rule the middle of Easy and Hard? | Only the name and its place are agreed |
| Does the Roar's Tier 1 lose the damage it has today? | It deals 16.8 and taunts now; Tier 1 is "attention only" |
| Who are party members? | The game is single-player, and Shiori can't be hurt |
| Should the Duelist's mark cut something other than defence? | Damage is the hit minus defence, and enemies have 1 defence: 10% of it is 0.1 damage a hit |
| Which key does the mark use? | E is kept for the new skill |
| What does the top-down view's zoom-in add? | It already zooms in to 4.0 m of view height |
| Do the inventory, skill window and other screens still free the cursor, if only Esc does? | Today they free it |
| Which dash does Echo-Step upgrade? | C holds Breakthrough and Passing Cut; the Duelist's Dash is on the right mouse button |

## Known issues

Confirmed against `main` at `fedc1f0`, from the balance audit (`Deliverables/design/balance-audit/plan.md`). Not fixed yet.

| Issue | Effect |
| --- | --- |
| Crystal Flurry's cooldown can be halved twice | Each finished combo halves what is left again, so Flurry returns far sooner than intended |
| Hard's multipliers aren't applied to Tide Cave's trash packs | Would make Hard's rooms as easy as Easy's; the rooms aren't playable yet |
| The Warden's phase 2 wakes the weapon again on repeat clears | +15% on top of the weapon's own woken damage |
| The Warden's respawn drops Hard's 1.6× HP | His HP returns to Easy's |
| Level 8 gives no attack growth | Levels 7 and 8 have the same weapon hit, 7 to 13 |
| Story quests have level gates the story's EXP can't meet | A story-only player is locked out of Quest 3 |
| Camps of level 4 count as level 2 for EXP | They pay half from hero level 5 |
| Only the weapon's attack counts | `hit_min` and `hit_max` on other gear would do nothing; no other gear has any today |
| MP never runs out | MP on gear and levels does nothing |
| The boss's damage readout leaves out Hard's multiplier | A readout only; the hits are right |
| Tide Cave's config enlarges the elite by 1.2 | Astra's elite is already 1.38 m |
| The clear-time calculation uses old pack damage figures | The clear times are estimates anyway |
| `unarmed_combo_pause` (0.3 s) is unused | The pause is 0.25 s |
| Awakened weapons have two names | **Holdfast** and **Ebb & Flood** in the fight, Dawnbell Pike and First Light Twins in the bag |

## Where documents disagree

The last column is what this bible uses.

### Combat

| Topic | Disagreement | Used here |
| --- | --- | --- |
| Keys | D136, D113 and D140 each place the evades and class attacks differently; D171 makes Space the combo button | D171 |
| Slow Q | D109 says Q has no slow speed; D135 and D140 give both classes one | D135, D140 |
| Full kit | D120 and D122 give it at Quest 2; D172 opens it by level | D172 |
| Blade Combo | Older documents and packs 34 to 36 have four cuts | Three (D135) |
| Red slam | `boss-1/design.md` and the quest texts call it unblockable | The Guardian blocks it (D113) |
| Boss size and arena | `boss-1/design.md` says 1.9 m, 12 × 12 m and a 3.5 m slam; Astra's room 7 is also 12 × 12 | 2.40 m, 16 × 16 m, 4.42 m (D119, D128) |
| Boss stagger | The old design staggers it for 0.3 s | Never (D113) |
| Boss camera | D119 says 14.02 m, for the earlier 15.16 m arena | The player's own zoom, up to 14.8 m when the fight needs it (D205, **Built**) |
| Cultist's reach | The design doc says 1.2 m; it is 0.93 m since D138 | 0.93 m |
| Caster's bolt | D50 designs it at 8 m/s; the approved revamp plan says 9 | 9 m/s, 7 m range (D203) |
| Combo prompts | The plan assumes a 3 s Shield Bash cooldown; D140 makes it 6 s | 6 s. A block in the first 3 s after a Shield Bash never lights the prompt up in time; a later one does |
| What opens fast Q | D109 lists only the last combo hit and E; the approved plan adds Shield Bash | All three (D141) |

### Shiori and story

| Topic | Disagreement | Used here |
| --- | --- | --- |
| Shiori's vulnerability | Her design, the quest plan and the world map still have a Spirit bar and attackers | Untouchable (D112) |
| Where she walks | "Behind" in D112, D120 and the design doc; "floats" in older text | Beside, on the floor (D137) |
| Her boss line | "Violet: block it. Red: step clear." The Guardian can block red, and the Duelist can't block violet | One version for each class in the story (D186); the arena keeps the old line |
| Who gives the shield | D25 and D82 say Shiori | The fallen warrior, at Quest 2 |
| Class names in lore drafts | Lancer, Swordsman, buckler, winged pike | Guardian, Duelist, Kite Shield, Guardian's Pike |

### World and rewards

| Topic | Disagreement | Used here |
| --- | --- | --- |
| Area 1 EXP | The quest plan trims story 5 to 385 and sides to 1,275. The design doc's totals (6,300 / 4,620 / 17,765) weren't updated | Both: quest values in chapter 2, chapter totals in chapter 5 |
| Pine Cape | The world map gives it to S6, the quest plan to S8 | S8 |
| Packs 1B and 3D | Astra's `anchors.csv` and the world map predate the crab and elite of D124 | Quest plan |
| Death at level 4 | The world map says 65 EXP | 66 (D125) |
| Elite size | `tide_cave.cfg` enlarges a cultist by 1.2; Astra's model is already 1.38 m | 1.38 m. Don't scale it twice |

### Progression

| Topic | Disagreement | Used here |
| --- | --- | --- |
| Tier 2 weapon | "+15% damage" in the arena, "+2 to +4" in the gear table | Both: +15% for the rest of the Warden's fight, then the weapon's own +2 to +4 (D193) |
| Weapon and shield prices | The table still sells tiers 1 and 2, which the story now gives | Noted in chapter 5 |
| Tier 3 reforge | 600 to 1,000 coins (D130); 600 in the approved plan | 600 |
| Repeat clears | D123 pays only kill EXP and boss coins; Lior's Dec 22 chest rule adds the rare weapon roll. The quest plan also repeats the full boss drops on Hard | The chest rule |
| Gathering | Older documents, and this bible until now, keep it out of Chapter 1 | In, small and without tools (D160) |
| Crafting | Older text calls Kintsugi the only crafting | Six light recipes as well (D161) |
| Area 1's EXP | The quest table said about 4,535; the approved plan and D168 say 4,539. One clear of the island gives about 4,200 to 4,270 | 4,539 is the plan's figure; [chapter 5](05-progression.md) has the real ones |
| Armor stats | An example row in the world systems plan gives Guardian gloves +1 defence; the armor plan gives them none | The armor plan: none (D177) |
| Gear slots | D5 has a ring and no gloves; D146 swaps them and renames the offhand | D146 |
| Shield defence | D90 and the game give +4; D147 makes it +3, with +1 on the Tier 1 Armor | D147 in the story; the arena keeps a total of 5 with a shield (D177) |
| Secondary prices and guard growth | Only in the approved plan, not in the design doc | The plan |
| Dungeon chests | D66 has ordinary chests with their own drops; the boss chest rule doesn't mention them | Both kinds exist |
| Skill runes | D57 says none in Chapter 1; a glyph-style layer is now planned for later | See question 2 |
| Cosmetic sources | D7 and D59 allow four pieces, from quests and bosses only; D149 adds Haru's shop | D149. Keeping Frostleaf's look as a cosmetic fits it, since bosses are a source |
| Full gear cost | The design doc says about 3,375 for everything | 2,895 or 3,065, because the story gives two weapon tiers |
| Frostleaf | D111 made it the starting look | A later drop (D140) |

### Documents that are out of date

| Document | What to ignore |
| --- | --- |
| `docs/Hakuyo-game-design.md` | Says the camera is fixed. Lacks the class attacks and the V camera. Lists casters, the first boss and Shiori as not in the game, and 12 placeholder sounds. Gives the story's Warden 1,800 HP; it is 2,900 (D192). Plans a roll on every hit; there is none (D200). Says every kill pauses nothing; Q's does (D201) |
| `docs/Hakuyo-project-plan.md` | Its "current state" table and sound checklist |
| `docs/QA_REPORT.md`, `docs/V2-*.md` | History only |
| Tide Cave clear times | Calculated before D135, D140, D192 and D193 |
| Meshy spend | 136 credits in the plan, 301 in the README. Check the account |

## In the game, but not what its name says

- The **cinder caster** borrows another model, and only tests spawn it.
