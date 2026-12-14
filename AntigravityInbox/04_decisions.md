# Decisions (Dec 13, 2026)

D1 to D10: the user approved the recommendations in section 8 of `03_wave1_review.md`. D11 to D13: the user approved the recommended answers to the three questions in `07_wave2_review.md`. These are final: use them as decided values, not `Proposal (Q<n>)`, and label them `Decided (04_decisions D<n>)`. Code facts come from `HEAD 104a2b3`. The design doc is not edited yet, so where it disagrees, this file wins until the doc is updated.

| # | Decision | Option chosen |
| --- | --- | --- |
| D1 | Q1: Revision 1–4 changes against the design doc | Keep the 1.5 m roll that is invulnerable for the whole roll, recovery included (0.32 s + 0.08 s, 0.45 s cooldown); keep the uninterruptible roll that passes through monsters; keep the shield-disc block hit test with the block gauge layered on top; keep clip-measured hitboxes and timings in `assets.cfg`; keep the block as standing still (`block_move_speed_mult = 0`, `block_knockback = 0`); camera zoom becomes a dev/review tool and gameplay uses the fixed 9.4 m view; move speed stays 3.0 in the arena and is settled against 4.2 in Phase 5 with real area sizes. **Replaced in part by D84:** the shield-disc hit test gives way to the 120 degree arc. |
| D2 | Finisher swing (`sw_cut3`: 26.9° arc, 0.68 m reach, against the design's 170°, 1.80 m) | **Wide sweep.** Re-bake hit 3 as a broad swing close to the design's 170° arc and 1.80 m reach (lunge 0.85 m). The design doc stays as written for hit 3. The current `sw_cut3` overhead chop is replaced, and `--measure-hits` re-measures it after the re-bake. Do this before Phase 3 packs. Treat the finisher as a planned change, not a divergence. |
| D3 | Area 1 margin fix | First story quest EXP 345 (the last stays 495, linear, rounded half up to 5); Dungeon 1 clear EXP 975. Story total 6,300, chapter total 15,655. Area 1 ends at 4,320 (L5, +160), Area 2 at 9,420 (L7), Area 3 at 15,655 (L10, +395). **Replaced in part by D86:** the dungeon clears, the chapter total and the area totals. |
| D4 | Design doc wording and totals | Correct the quest totals to the D3 values (story 6,300; side 4,620; dungeon clears 975 / 1,000 / 1,250 = 3,225; total 15,655). The global EXP multiplier lives in `data/levels.json` under `progression`, not the tuning table. The hub, shops and walking allowance is "15 minutes per area". Rune respec and skill reset are not Chapter 1 coin sinks. Questing EXP per minute is computed from quest EXP and minutes, not taken as 26 / 32 / 40. Claude edits the doc; Antigravity doesn't. **Replaced in part by D86:** dungeon clears and total are now 975 / 1,300 / 1,550 = 3,825 and 17,765. |
| D5 | Q13: Chapter 1 gear slots | Active slots: weapon, shield, helmet, chest, boots and one ring (`ring_1`); gloves, necklace, `ring_2` and charm are defined but stay empty. The shield gives max HP like armour (+1 / +3 / +5). |
| D6 | Q14: rarity and Kintsugi | Rarity sets the number of affixes and doesn't multiply base stats: Blank 0, Verdant 1, Amber 2, Crimson 3. Each mend adds one random affix, up to 3 mends; any mended item becomes Gilded. Mend cost is 25% / 50% / 100% of the item's buy price for mends 1 / 2 / 3. Affix pool: +2 max HP, +1 weapon hit high, +3% crit rate, +2 HP per potion, +10% block gauge refill. **Replaced in part by D87:** the number of mends is capped by gear tier. |
| D7 | Q16 / Q17: fashion sources, currency, inventory | Fashion comes only from quests and bosses in Chapter 1, never from random drops. One coin unit named "coins". One shared inventory of 20 slots, growing to 29 with three bags. Equipped items, quest items and Leaves take no bag slots. Potions stack to 100 per slot. |
| D8 | Q18: names and the Dungeon 1 reward | Use stable placeholder IDs now (`area_hub`, `area_1`…`area_3`, `dungeon_1`…`dungeon_3`, `npc_old_haru`, `npc_shrine_maiden`, `shrine_hub`, `shrine_area_1`…`3`, `shrine_dungeon_1`…`3`) and add display names later. One shrine in the hub, one in each area and one inside each dungeon. The Dungeon 1 clear reward is the first readable Leaf (`item_leaf_01`), not stats. Display names and lore stay Open. |
| D9 | Q5: skill radii and Shield Counter | Whirlwind spin radius 2.0 m; Ground slam radius 2.8 m; Shield Counter 0.45 s, hits a 90° cone with 1.6 m reach; Crescent wave 1.2 m wide at 14 m/s over 6 m; Dash hit path 1.0 m wide; Burst 0.35 s wind-up, 9 m/s knockback, 2.6 m radius. |
| D10 | Data file format | JSON for every `data/` table; `config/tuning.tres` for feel values only; `config/assets.cfg` unchanged. The loader casts integer fields; the export filter includes `data/*.json`; each file carries a `_provenance` object. |
| D11 | Block gauge refill and re-use (question 1 of `07_wave2_review.md`) | The first 15% refill arrives 3 s after the last blocked hit (1 s delay, then the first 2 s tick). An emptied gauge can block again at 15%; it doesn't need to be full. **Replaced by D89.** |
| D12 | Dungeon 1 boss rig (question 2 of `07_wave2_review.md`) | A new boss mesh on a new Meshy rig with the same skeleton counts as part of the design doc's "one shared rig family". |
| D13 | Dungeon 1 boss look (question 3 of `07_wave2_review.md`) | Tall Bell-Cloak Warden (option A). Only the brief is needed now; the model is made later. |

Still bound by `03_wave1_review.md`: the fixes listed there, and the rulings in 3c (block chip damage moves to `levels.hero_combat.block_chip_mult`; clip timings move to `assets.cfg`) and 3d (only the damage multipliers go to data; knockback, stagger, hitstop, shake and lunge stay in `tuning.tres`).

## D14 to D80: Decided (Claude recommendation, Dec 13)

Lior asked Claude on Dec 13 to settle every open question with a recommendation and record it as a decision. Label these `Decided (Claude recommendation, Dec 13)`, so they stay distinct from the user-approved D1 to D13. Lior can overrule any of them. Where one differs from the design doc or a `Proposal` in `Deliverables/`, it wins until the doc is updated; D1 to D13 win over all of them. Reasons are in `09_open_questions_settled.md`. Antigravity applies them only when a task says so.

| # | Question | Decision (Decided (Claude recommendation, Dec 13)) |
| --- | --- | --- |
| D14 | What hit the Earth, where did it come from, and who built the shrines? | A body from outside the sky ("the Falling Star") that carried the evil; an earlier fall from the same source caused the first impact. The shrine builders were the islanders' own ancestors. Chapter 1 reveals none of this. |
| D15 | How did the knight get to the island, and who sent him? | The aunt had arranged his passage long before and left a note telling him to take it when she was gone. The boat broke up near the shore and he woke on the beach. Nobody else sent him. |
| D16 | Who killed the aunt, or was it an accident, and who else knew the truth? | The evil's followers killed her to stop her telling him. Old Haru and the shrine maiden each know part of the truth. Chapter 1 reveals nothing about the death. |
| D17 | Why does the ledger predict the knight's arrival, and does Haru know why? | The aunt wrote the entry before he was born, reserving a crossing she already knew he would need. Haru recognises the handwriting but not why she chose that date, and deflects in Chapter 1. |
| D18 | Who is the evil, and what is it after? | A formless thing that feeds on names and memory (internal name "the Unwritten", not spoken in Chapter 1). It attacks the shrines because they keep it out. |
| D19 | Is "Leaves" the final name for the fragments? | Yes. |
| D20 | Does recovering a Leaf still make the island louder? | No. Leaves never raise enemy numbers or noise; only the tone of the writing and dialogue darkens. |
| D21 | Doc Proposals: the aunt as a hidden shrine keeper, and history erased on purpose | Both adopted as canon. |
| D22 | Doc Proposals: dull first Leaves, a half-familiar script, cultists repeating rituals at dusk | All three adopted. |
| D23 | What is the shrine maiden spirit's name? | Shiori ("bookmark"). |
| D24 | The maiden's line on where violet and red come from ("their borrowed trick ... Red is older") | Keep the line. Canon: violet is shrine craft the cult has copied and twisted; red is the raw corruption from the impact, older than the cult. Chapter 1 explains no further. |
| D25 | Area 1 sample dialogue and quest hooks (all marked Proposal) | Adopted as the working Chapter 1 script for Area 1, including the fine, the scarf-weave glyph, the ledger margin and the unfinished ferry log, changed to fit D82: quest 1 teaches the fist combo and dodge with no buckler line; quest 3 teaches dodging the caster's bolts, not blocking them; Shiori's violet and red line is spoken as she hands over the shield; before the sword, no line assumes steel. |
| D26 | Is Old Haru the first seller, or is there a travelling merchant? | Old Haru is the first and only Chapter 1 merchant, at the hub. Shrines still sell Checkpoint Scrolls. |
| D27 | What do the bosses look like, and which is the final boss? | Dungeon 2: the Lantern-Bearer Abbot (option B). Dungeon 3, final: the Stacked-Mask Vessel (option C). Both are recolours of the D13 Warden mesh and rig with new mask and props. |
| D28 | Display names for the areas and dungeons (D8 left them open) | Hub: Haru's Landing. Area 1: Pine Shore. Dungeon 1: Tide Cave. Area 2: Mist Terraces. Dungeon 2: Sunken Temple. Area 3: Torii Heights. Dungeon 3: Blank Sanctum. Each shrine is "&lt;scene&gt; Shrine". IDs do not change. |
| D29 | Display names for bosses and minions | Bell Warden, Lantern Abbot, Many-Masked (bosses 1 to 3). Minions stay "Bound Shade". |
| D30 | Side request types and count (doc Proposal) | Hand-made kill, deliver, explore and puzzle requests; keep all 24. Cut to 16 only if Phase 6 content cost forces it. |
| D31 | Leaf archive and bestiary (doc Proposal) | Adopted as should-have: they give knowledge and access only, never stats. |
| D32 | Quest EXP rounding rule (Q7) | Linear from first to last quest of its kind, rounded half up to 5, no hand-adjusted quests. |
| D33 | Unarmed punch set and the Q key (Q2, audit G21) | Q, E, R are skill slots from Phase 3. The unarmed punch set ships: it is the Knight's starting kit until he earns the sword (D82), with sword and shield hidden and no block. combo_* is renamed unarmed_*. Q stays a debug switch until Plan row 12, then moves to the F1 Lab. Fists hit for less than the sword at every step: 0.7x, 0.85x and 1.7x the weapon hit, against the sword's 1x, 1.2x and 2.4x (about 10, 11 and 21 beside the current fixed 14, 16 and 30). |
| D34 | Where combo numbers live (Q3) | Damage multipliers in data/levels.json; knockback, stagger, hit stop, shake and lunge in config/tuning.tres; clip timings and hitboxes in config/assets.cfg. |
| D35 | Sword feel values: lunge, knockback, hit stop (audit G1, G2) | Write the sword_* values into tuning.tres with hit stop 0.05 / 0.06 / 0.09 s and knockback 2.5 / 3.0 / 7.5 m/s. Keep lunge 0.25 / 0.30 m for hits 1 and 2 and use 0.85 m for hit 3 once D2's sweep exists. Keep current shake and stagger. The doc table's hit 1 and 2 lunge changes to 0.25 / 0.30. |
| D36 | Cancelling a sword swing into movement (audit G4) | Add move_cancel 0.40 / 0.40 / 0.54 s to sw_cut1..3, with an autotest check that the combo still chains 1-2-3 with a move key held. |
| D37 | Chain timing, combo reset, attacking from a block, hurt state (audit G7, G8, G12, G16) | 0.30 s chain applies to hits 1 and 2; a click after hit 3 (from 0.44 s) restarts the combo. The combo counter's 1.6 s reset moves to tuning. Attacking from a raised block drops it. Hurt lasts 0.32 s and can be dodged out of after 60%. |
| D38 | Monster and dodge behaviour missing from the doc (audit G15, G18, G19, G20) | Keep and document: dodge cooldown starts when the roll's movement ends; 0.5 s monster attack cooldown after recovery; 0.6 s stagger immunity (finishers always stagger); 1.0 s spawn immunity. |
| D39 | Effective melee attack range, 1.2 m or 1.5 m (audit G17) | Data says attack_range_m 1.2 for the melee cultist, noted as capped by the measured swipe reach; the code cap stays. |
| D40 | Does a blocked swipe push the monster back? (audit G22) | Yes, keep 2.0 m/s and move it to tuning.tres as monster_blocked_knockback. |
| D41 | Death motes and hit 3 length (audit G14, G6) | Add violet motes in the dark look pass (Plan row 9). Update hit 3's length from the measured clip after the D2 re-bake. |
| D42 | Block gauge drain (Q4) | A blocked hit drains its full raw damage (multiplier 1.0), then deals 20% chip. **Replaced by D89.** |
| D43 | Block gauge when max HP changes | Keep the fill ratio; an empty gauge stays empty. **Carried over to the guard meter (D89).** |
| D44 | Block gauge on respawn | Full on shrine respawn and fresh spawn. **Carried over to the guard meter (D89).** |
| D45 | Held block button after the gauge empties | Holding RMB raises the block again at the first refill tick; the empty shake fires only on a new press. **Replaced by D89:** the held button raises the block when the meter is back to 30%. |
| D46 | Block gauge HUD, colours, FX and SFX | Adopt section 4 of block_gauge_spec.md. The gauge bar stays hidden, and there is no block, until the Knight has the shield (D82). **Replaced in part by D89:** the bar is a thin one under the HP bar. |
| D47 | Command layer design (ActorCommand, Task 5) | Adopt it as the Phase 1 design, fixing the two wording slips noted in 07 when the code is written. |
| D48 | Damage roll and Chapter 1 stat formula (Q6) | Uniform whole number between the rounded low and high weapon hit, then combo or skill multiplier, then crit, rounded, minimum 1. No Defense in Chapter 1. **Replaced in part by D90:** Defense applies. |
| D49 | Weapon tier bonus reading (Q21) | Flat bonus to low / high: +1/+2, +2/+4, +3/+6. |
| D50 | Caster, summoner, minion and elite stats (Q8) | Adopt the draft values in data_draft/monsters.json: caster 80% of melee HP with a violet bolt (7 m, 8 m/s, 0.9 s wind-up, 2.5 s cooldown); summoner 8 s cast, 2 alive, 4 per life; minions 40% HP, damage 2-3 / 3-5 / 5-7, no EXP, coins or drops. |
| D51 | Monster HP and damage ranges (Q9) | Random whole numbers: HP once per spawn, damage per hit. |
| D52 | Attack tokens, crowd hit stop, respawn trigger (Q10) | 2 tokens per pack (1 for a pack of 3), held from wind-up to end of recovery; one freeze per swing capped at 0.09 s; the 60 s timer starts when the last member dies. |
| D53 | Boss timings and clear EXP payout (Q11) | Swipe 0.8 s wind-up and 0.9 s recovery; red slam 1.2 s wind-up, 10 s cooldown; impact dodgeable by the roll's 0.40 s of invulnerability; all clear EXP paid on boss death. |
| D54 | Red slam radius (Q11) | 3.5 m for all three bosses. |
| D55 | Status stacking and boss resistance (Q12) | Reapplying refreshes without stacking. Bosses take a 0.3 s stagger instead of stun and half-strength slow (20%). |
| D56 | Skill wind-up, duration and knockback left TBD | Adopt the placeholder numbers in data_draft/skills.json as Phase 3 starting values; D9 values unchanged. |
| D57 | New skill slotting and runes (doc Proposals) | A new skill fills the first empty slot and can be swapped out of combat. No runes in Chapter 1; their rules are designed later. |
| D58 | What do elites do differently? | An elite leads a marked pack: 2x HP, 1.3x damage, 3x EXP, one guaranteed coin drop, and only finishers and skills stagger it. It stays disabled until the must-haves ship, and the "appears at dusk" condition is dropped. |
| D59 | Which fashion items ship in Chapter 1, and who gives each? | Four: a cape, a hat, an outfit and a weapon skin; no shoes. IDs item_fashion_cape_pine, _hat_ferry, _outfit_dusk, _skin_seam. |
| D60 | Fashion assignment: which quest or boss | Cape: quest_side_a1_08. Hat: quest_side_a2_08. Outfit: Dungeon 2 boss. Weapon skin: Dungeon 3 boss. |
| D61 | How many items per gear slot? | One per active slot per tier: 18 items. |
| D62 | Gear, bag and junk display names | Gear tiers are Driftwood, Cedar and Shrine-Iron ("Cedar Buckler"). Bags: Ferry Satchel, Cedar Pack, Keeper's Trunk. Junk keeps its placeholder names. |
| D63 | Rarity colours | Adopt the draft hex values (#F2F2F2, #5CC975, #F09A3E, #E04452, #F5C84B). |
| D64 | Prices, sell ratio and stack sizes (Q15) | Checkpoint Scroll 15 coins, sells for 3, stacks to 20. Gear and potions sell for 25% (rounded down). Junk sells for 2, 5 and 9. The merchant offers no swords until the Knight has earned the sword, and no shields until he has the shield (D82). |
| D65 | Per-quest coins (Q15) | Adopt the balance report split (314 / 588 / 992 by area, story paying 1.5x side). |
| D66 | Monster, chest and boss drop rates (Q16) | Gear 3 / 4 / 5% for tiers A to C (Blank 70, Verdant 25, Amber 5); junk 15%; chests always 1 gear (50 / 35 / 15) and 50% a large potion; bosses 1 Amber-or-better item (75/25, final boss 60/40) and 1 large potion. No sword drops or appears in a chest or boss reward until he has earned the sword, and no shield until he has the shield (D82); a locked pick is rerolled among the unlocked items of the same table. |
| D67 | Verdant gear rewards in Area 1 side and story quests | Keep the ring and boots rewards as drafted. Under D88, quest_side_a1_06 (helmet) and quest_side_a1_08 (chest) give no armour; their replacement rewards are still open. No quest hands over a buckler. |
| D68 | Which AI tank and damage dealer come later, and where? | None in Chapter 1. Chapter 2 adds a shrine-guardian tank in a dungeon first, then a damage dealer. |
| D69 | How do real parties replace AI companions? | Same roles and the same ActorCommand: a player replaces the AI as the command source. No separate mode. |
| D70 | Is real co-op ever built? | Not planned for Chapter 1 or its release; keep the data and command layer ready and revisit afterwards. |
| D71 | Full map screen besides the minimap? | No for Chapter 1. |
| D72 | Minimap source (doc Proposal) | A small top-down render of each area. |
| D73 | Quality auto-detection and accessibility defaults (Q20) | Adopt Q20: detect a known dedicated GPU by adapter name for Medium, else Low, saved once; text 100 / 125 / 150%; high-contrast uses solid violet and dashed red outlines. |
| D74 | Medium quality's 40 FPS 1% low on integrated graphics | Keep Low as the default there and treat Medium as opt-in. Try a cheaper outline only after a re-measure on mains power. |
| D75 | Audio mix and shrine safe radius left TBD | Buses Master 0, SFX -4, Music -6 dB; safe radius hub 12 m, areas 10 m, dungeons 8 m. |
| D76 | Keep the title Hakuyo? | Keep it. Lior still has to clear trademark, domain and Steam name before any public page; this decision does not do that. |
| D77 | Caster and summoner: recolour or new meshes? | Lean path, as made in PR #13: recolour monster.glb and reuse its rig, 3 cast clips (cast_bolt, summon_rite, cast_alt) and 2 Meshy props (staff, censer): 42 Meshy credits, already spent. No concept images. |
| D78 | Triangle budgets for boss, maiden and Haru | Boss 10-12k, maiden 8-10k, Old Haru about 8k with the ledger sculpted in. |
| D79 | Maiden and Haru clips and portraits | Maiden: idle_float, glide_follow, cast_heal and a separate cast_cleanse, plus 1 portrait. Haru: idle, idle_doze, talk_gesture and talk_hip, 2 portraits. |
| D80 | Nano Banana unit cost (TBD) | Images were made with nano-banana-pro at 9 Meshy credits each: 16 images including 3 rejected, 144 credits (PR #13). Any further spend needs Lior's approval. |

## D81 and D82: Decided (Lior, Dec 13)

Lior's own decisions, not Claude recommendations. Label them `Decided (Lior, Dec 13)`. They also win over D14 to D80.

| # | Question | Decision (Decided (Lior, Dec 13)) |
| --- | --- | --- |
| D81 | Where is combat tested once the first map and later areas exist? | The combat arena stays in the game as the permanent place for all combat tests. Even after the first map and later areas exist, combat is tested in the arena, not in the world maps. |
| D82 | When does the hero get the sword and the shield? | The hero starts with fists only. He earns the sword when he restores Pine Shore Shrine (third story quest, about 30 minutes in). Shiori, the shrine maiden, gives him the shield at the Tide Cave shrine before the Dungeon 1 boss. The combat arena (D81) stays fully armed. |

## D83: Decided (Claude recommendation, Dec 13)

| # | Question | Decision (Decided (Claude recommendation, Dec 13)) |
| --- | --- | --- |
| D83 | When does Crescent, a sword slash, unlock? | Crescent unlocks when he earns the sword (D82), not at level 1. Shield Counter unlocks with the shield or at level 4, whichever is later. The other skill levels stay, except where D86 moves them. |

## D84 to D88: Decided (Lior, Dec 13)

D84 to D88: Lior approved these by telling the team to carry out the plan that listed them. They override the design doc and any earlier decision they differ from.

| # | Question | Decision (Decided (Lior, Dec 13)) |
| --- | --- | --- |
| D84 | Block angle (playtest spec item 4) | Block covers a fixed 120 degree frontal arc (60 degrees each side). It replaces D1's shield-disc hit test; the disc is kept only to place the block's sparks. |
| D85 | Hero outfit (playtest spec item 6) | Path A: repaint the texture of hero.glb. No Meshy credits. |
| D86 | EXP and level balance (fresh-eyes review 7.1) | Dungeon 2 clear pays 1,300 EXP and Dungeon 3 clear 1,550; kills give 2 / 4 / 6 EXP by area; the death penalty is 5%; Ground Slam moves to level 6; the level 7 weapon hit is 7 to 13. Boss HP is re-checked in the same task. Aggro Call's new level is not decided yet. This replaces the dungeon clears and totals in D3 and D4: clears 975 / 1,300 / 1,550 = 3,825, kills 3,020, chapter total 17,765 with story and side EXP unchanged; Area 1 ends at 4,500, Area 2 at 10,360, Area 3 at 17,765. Dungeon 3's 1,550 (was 1,250) was added on Dec 14, when Lior accepted the review's recommendation. |
| D87 | Kintsugi limits (fresh-eyes review 7.2) | Kintsugi mends are capped by gear tier (1 / 2 / 3). Weapon affixes roll only on the weapon slot and shield affixes only on the shield slot. |
| D88 | Area 1 free armour and coin pickup (fresh-eyes review 7.2) | Area 1 quests give free armour for 2 slots instead of 4, so Haru's shop matters. Coins are collected by walking over them. |

Which armour stays free under D88 is my recommendation: the ring and boots. The helmet and chest are bought from Haru, and replacement rewards for quest_side_a1_06 and quest_side_a1_08 are still open.

## D89 and D90: Decided (Lior, Dec 14)

Label these `Decided (Lior, Dec 14)`. They win over every earlier decision and over the design doc where they differ.

| # | Question | Decision (Decided (Lior, Dec 14)) |
| --- | --- | --- |
| D89 | How does blocking work? (replaces the block gauge and the 20% chip) | **Guard meter.** While blocking, the hero has a guard meter equal to max HP (100 HP gives a 100 meter); its size is a tunable multiplier, 1.0 now, so shield tiers can raise it later. A blocked hit takes its full damage (after crit and Defense) from the meter and HP takes 0. Once the meter is empty, hits go to HP as normal. The meter starts refilling 2 s after the hero stops blocking and refills fully in about 4 s. When the meter breaks, the hero staggers for 0.5 s and cannot act, and block cannot be raised again until the meter is back to 30%. It shows as a thin bar under the HP bar. The boss's red slam cannot be blocked: it goes through the block, so it has to be dodged. Replaces D11, D42 and D45 and the block gauge parts of D1 and D46; D43 (keep the fill ratio when max HP changes) and D44 (full on respawn) apply to the meter. It also replaces the 0.5 minimum on a blocked hit (decided Dec 14 on PR #20), since a blocked hit no longer costs HP. |
| D90 | Does Defense apply in Chapter 1? (updates D48) | **Physical Defense applies:** after crit, subtract the target's Defense, minimum 1; a blocked hit then takes that whole amount from the guard meter (D89) instead of HP. Base Defense 1; the shield adds 4 to it. Replaces "No Defense in Chapter 1" in D48. |

Choices made while building D89, not decided by Lior (Proposals, overrule any of them): the hit that empties the meter costs no HP, whatever is left over; a hit during the 0.5 s stagger damages HP but does not cut the stagger short; D6's "+10% block gauge refill" affix becomes +10% guard meter refill. Shield-tier meter sizes and D48's "whole number" wording for crit damage (12.5 is possible today) are still open.

## D91: Weapon and shield as equipped items (Lior, Dec 14)

| # | Question | Decision (Decided (Lior, Dec 14)) |
| --- | --- | --- |
| D91 | How does the build hide weapons until the hero has them? (builds D82) | The sword and the shield are real items in the weapon and shield slots, not separate flags. Each is shown and usable only while equipped. With the weapon slot empty the hero fights with fists only and no sword shows anywhere, not even on his back. With the shield slot empty no shield or buckler shows; the bare-fist block stays (replaced by D103). A grant function gives the item and equips it the first time; a later story quest calls it. A new game starts with both slots empty, the combat arena with both equipped. |

Replaces "no block" in D33 and "there is no block until the shield" in D46: he can always block, with bare fists. D82 still says which quest gives the sword (its quest slot is open: `Deliverables/design/quest_rework.md`, OD-1); this does not change it.

Choices made while building D91, not decided by Lior (Proposals, overrule any of them): only the two slots and their equip, unequip and grant calls are built, with no inventory or bags screen, because none exists yet (plan row 18); the arena has its own gear, so testing there gives the story hero nothing; F10 cycles fists, sword, sword and buckler; a buckler equipped without a sword is shown and counts, and is put away during a punch; the Q "unarmed" debug set leaves the shield off as before; the guard meter and its bar are there with bare fists too.

Lior (Dec 14), asked about the missing screen: "Just continue the plan and add whats needed like the equip screen". Built: the equipment screen on I (`scripts/ui/inventory_screen.gd`) for these two slots. The bare-fist block is unchanged.

## D92 to D102: Decided (Lior, Dec 14)

Lior answered "All your picks" to the questions and verdicts from the second review (`Deliverables/design/creative_review_assessment.md`). Label these `Decided (Lior, Dec 14)`. They win over earlier decisions where they differ. D91 (weapons and shields as equipped items) comes with PR #24.

| # | Question | Decision (Decided (Lior, Dec 14)) |
| --- | --- | --- |
| D92 | Who are the masked cultists? | Islanders who gave up their names to hide and emptied out. A small named inner circle keeps its own names by stealing others', and it killed the aunt (refines D16). |
| D93 | How much of that truth does Chapter 1 show? | Hints only: a white leaf rising when a cultist dies, rare whispers after the first Leaf, and one line from Old Haru late in Area 3. The plain reveal is in Chapter 2. |
| D94 | What is beyond the island? | A wider, fading world: other islands, and the aunt's house across the water. "The island turns out to be Japan, the only place left" is dropped. |
| D95 | What is the hero called? | "The Ward", still named by the player. Replaces "Knight" and "Human faction". |
| D96 | The bosses' tall 1:5 proportions next to the chibi cast | Deliberate horror: the meshes stay, and Shiori says the hunger "stretched" them. |
| D97 | Who was the Bell Warden? | The Tide Cave keeper who served beside Shiori. She watches the fight and says one line after it. |
| D98 | Old Haru's arc | His ledger is how he keeps his own name. His dry jokes thin out and turn sad by Area 3. |
| D99 | The half-legible script | The game's signature: forgotten words in names, plaques, boss bars and Haru's speech, written back as Leaves are read. Never blank anything the player has to act on. |
| D100 | Which quest gives the sword? | Story quest 2, at Pine Shore Shrine. Replaces "third story quest, about 30 minutes in" in D82 (about 22 minutes, per the quest rework). |
| D101 | Side quest fallback (D30) | 24 side quests stay. If content cost forces a cut, cut to 16, not 18. |
| D102 | The second review's creative proposals (`fresh_eyes_review.md` section 8) | **Adopt:** the half-legible script (D99), the cultists as forgotten islanders (D92), Gilded passives on the third mend only, a boss that takes the sword away, the ledger look for the quest log and archive, and a hub that warms as shrines are restored. **Later:** braziers as Boss 2's set piece, and Gold Seam (a block already costs no HP and Shield Counter rewards it). **Reject:** faster running with the sword sheathed, and water that widens area attacks. |

Still proposals, not decided (Claude recommendation, Dec 14; details in the assessment):
- Section 8 proposal 6 (summoner tether that chain-pops its minions, ambush crit on a cultist that hasn't noticed the hero, a slow orb to bat back, the three boss set pieces) was not in the list Lior answered.
- Bells after Crescent and statuses exist, hidden "Unwritten Stones", and scarf dyes (which would also need D7 and D59 changed).
- What each Gilded passive does, including any shorter guard-break stagger (that would change D89).
- OD-2 to OD-8 of `quest_rework.md`, including Bell Call's level and pull (OD-4) and burn on the Bell Warden's red slam at 2% per second (OD-8).

## D103: Blocking needs the shield (Lior, Dec 14)

| # | Question | Decision (Decided (Lior, Dec 14)) |
| --- | --- | --- |
| D103 | Can the hero block without a shield? | No. Blocking needs a shield in the shield slot. With fists only, or with the sword alone, the block button does nothing and the guard meter bar is hidden. The combat arena stays fully armed. |

Replaces the bare-fist block in D91, so "there is no block until the shield" in D46 stands again.
