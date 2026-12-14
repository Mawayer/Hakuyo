# Open questions, settled (Dec 13, 2026)

Every row from D14 to D80 is `Decided (Claude recommendation, Dec 13)`: Claude's recommendation, recorded as a decision because Lior asked for that. Lior can overrule any of them. D81, D82 and D84 to D88 are Lior's own decisions. D83 is Claude's recommendation. D25, D33, D36, D40, D46, D64, D67, D77, D79 and D80 were revised on Dec 13 after review; D33, D66 and D67 were updated again for D82 and D88.
The same decisions are D14 to D88 in `04_decisions.md`. `Q<n>` refers to `Deliverables/questions.md`; `G<n>` to `08_combat_gap_audit.md` (PR #11).
Nothing in `Deliverables/`, the design doc or the game changed.

## Story and lore

| # | Question | Decision | Reason |
| --- | --- | --- | --- |
| D14 | What hit the Earth, where did it come from, and who built the shrines? | A body from outside the sky ("the Falling Star") that carried the evil; an earlier fall from the same source caused the first impact. The shrine builders were the islanders' own ancestors. Chapter 1 reveals none of this. | One source explains both impacts, and ancestors make forgetting a loss rather than a new faction to build. |
| D15 | How did the knight get to the island, and who sent him? | The aunt had arranged his passage long before and left a note telling him to take it when she was gone. The boat broke up near the shore and he woke on the beach. Nobody else sent him. | Fits "wakes on an island" and Haru's fine for landing without a permit, with no extra character. |
| D16 | Who killed the aunt, or was it an accident, and who else knew the truth? | The evil's followers killed her to stop her telling him. Old Haru and the shrine maiden each know part of the truth. Chapter 1 reveals nothing about the death. | Keeps the Decided late-game mystery and gives both existing NPCs a later role. |
| D17 | Why does the ledger predict the knight's arrival, and does Haru know why? | The aunt wrote the entry before he was born, reserving a crossing she already knew he would need. Haru recognises the handwriting but not why she chose that date, and deflects in Chapter 1. | Adopts the doc's Proposal and matches the Area 1 line where Haru avoids the subject. |
| D18 | Who is the evil, and what is it after? | A formless thing that feeds on names and memory (internal name "the Unwritten", not spoken in Chapter 1). It attacks the shrines because they keep it out. | Ties Leaves, the Blank Years, shrines and "forgetting was the shield" into one motive. |
| D19 | Is "Leaves" the final name for the fragments? | Yes. | The title Hakuyo means white leaf, and every data ID and draft already uses it. |
| D20 | Does recovering a Leaf still make the island louder? | No. Leaves never raise enemy numbers or noise; only the tone of the writing and dialogue darkens. | Matches the Decided rule that restoring a shrine is a pure reward. |
| D21 | Doc Proposals: the aunt as a hidden shrine keeper, and history erased on purpose | Both adopted as canon. | They already explain the age-18 promise and why the Years are blank, and the answers above rely on them. |
| D22 | Doc Proposals: dull first Leaves, a half-familiar script, cultists repeating rituals at dusk | All three adopted. | The Area 1 draft is already written around them and none needs new systems. |
| D23 | What is the shrine maiden spirit's name? | Shiori ("bookmark"). | A short Japanese name that suits the keeper of a place among Leaves. |
| D24 | The maiden's line on where violet and red come from ("their borrowed trick ... Red is older") | Keep the line. Canon: violet is shrine craft the cult has copied and twisted; red is the raw corruption from the impact, older than the cult. Chapter 1 explains no further. | Consistent with violet being controllable and blockable and red being raw and unblockable. |
| D25 | Area 1 sample dialogue and quest hooks (all marked Proposal) | Adopted as the working Chapter 1 script for Area 1, including the fine, the scarf-weave glyph, the ledger margin and the unfinished ferry log, changed to fit D82: quest 1 teaches the fist combo and dodge with no buckler line; quest 3 teaches dodging the caster's bolts, not blocking them; Shiori's violet and red line is spoken as she hands over the shield; before the sword, no line assumes steel. | Reviewed and passed (07), dry then quiet as the doc asks; the lines must not arm the Knight before D82 does. |

## Characters, quests and world names

| # | Question | Decision | Reason |
| --- | --- | --- | --- |
| D26 | Is Old Haru the first seller, or is there a travelling merchant? | Old Haru is the first and only Chapter 1 merchant, at the hub. Shrines still sell Checkpoint Scrolls. | He already fines the knight, the data draft gives him the role, and no second NPC model is needed. |
| D27 | What do the bosses look like, and which is the final boss? | Dungeon 2: the Lantern-Bearer Abbot (option B). Dungeon 3, final: the Stacked-Mask Vessel (option C). Both are recolours of the D13 Warden mesh and rig with new mask and props. | Reuses the two reviewed alternatives at 0 to 30 Meshy credits each, as D13 intended. |
| D28 | Display names for the areas and dungeons (D8 left them open) | Hub: Haru's Landing. Area 1: Pine Shore. Dungeon 1: Tide Cave. Area 2: Mist Terraces. Dungeon 2: Sunken Temple. Area 3: Torii Heights. Dungeon 3: Blank Sanctum. Each shrine is "&lt;scene&gt; Shrine". IDs do not change. | Uses the doc's world features (shore, caves, mist, temples, torii) and climbs toward the Blank Years. |
| D29 | Display names for bosses and minions | Bell Warden, Lantern Abbot, Many-Masked (bosses 1 to 3). Minions stay "Bound Shade". | Each name reads straight off the silhouette. |
| D30 | Side request types and count (doc Proposal) | Hand-made kill, deliver, explore and puzzle requests; keep all 24. Cut to 16 only if Phase 6 content cost forces it. | Area 1 already has 8 such requests and the EXP totals (D3) assume 24. |
| D31 | Leaf archive and bestiary (doc Proposal) | Adopted as should-have: they give knowledge and access only, never stats. | Matches the project plan's should-have list and keeps balance data unchanged. |
| D32 | Quest EXP rounding rule (Q7) | Linear from first to last quest of its kind, rounded half up to 5, no hand-adjusted quests. | It produces the D3 totals exactly. |

## Mechanics and combat values

| # | Question | Decision | Reason |
| --- | --- | --- | --- |
| D33 | Unarmed punch set and the Q key (Q2, audit G21) | Q, E, R are skill slots from Phase 3. The unarmed punch set ships: it is the Knight's starting kit until he earns the sword (D82), with sword and shield hidden and no block. combo_* is renamed unarmed_*. Q stays a debug switch until Plan row 12, then moves to the F1 Lab. Fists hit for less than the sword at every step: 0.7x, 0.85x and 1.7x the weapon hit, against the sword's 1x, 1.2x and 2.4x (about 10, 11 and 21 beside the current fixed 14, 16 and 30). | D82 makes fists the first weapon; keeping Q for now keeps autotests green. |
| D34 | Where combo numbers live (Q3) | Damage multipliers in data/levels.json; knockback, stagger, hit stop, shake and lunge in config/tuning.tres; clip timings and hitboxes in config/assets.cfg. | Already the 3d ruling and consistent with D1 and D10. |
| D35 | Sword feel values: lunge, knockback, hit stop (audit G1, G2) | Write the sword_* values into tuning.tres with hit stop 0.05 / 0.06 / 0.09 s and knockback 2.5 / 3.0 / 7.5 m/s. Keep lunge 0.25 / 0.30 m for hits 1 and 2 and use 0.85 m for hit 3 once D2's sweep exists. Keep current shake and stagger. The doc table's hit 1 and 2 lunge changes to 0.25 / 0.30. | Brings hit stop inside the 50 to 90 ms rule; the measured swings already reach far enough with short lunges. |
| D36 | Cancelling a sword swing into movement (audit G4) | Add move_cancel 0.40 / 0.40 / 0.54 s to sw_cut1..3, with an autotest check that the combo still chains 1-2-3 with a move key held. | The doc says attacks cancel into movement; 0.1 s after chain keeps the combo working (audit G4). |
| D37 | Chain timing, combo reset, attacking from a block, hurt state (audit G7, G8, G12, G16) | 0.30 s chain applies to hits 1 and 2; a click after hit 3 (from 0.44 s) restarts the combo. The combo counter's 1.6 s reset moves to tuning. Attacking from a raised block drops it. Hurt lasts 0.32 s and can be dodged out of after 60%. | Documents what the game does now; only the 1.6 s constant moves. |
| D38 | Monster and dodge behaviour missing from the doc (audit G15, G18, G19, G20) | Keep and document: dodge cooldown starts when the roll's movement ends; 0.5 s monster attack cooldown after recovery; 0.6 s stagger immunity (finishers always stagger); 1.0 s spawn immunity. | All are tuned, working behaviour that fits D1. |
| D39 | Effective melee attack range, 1.2 m or 1.5 m (audit G17) | Data says attack_range_m 1.2 for the melee cultist, noted as capped by the measured swipe reach; the code cap stays. | Data should state the value the game really uses. |
| D40 | Does a blocked swipe push the monster back? (audit G22) | Yes, keep 2.0 m/s and move it to tuning.tres as monster_blocked_knockback. | It reads as the shield winning, moves the monster only about 7 cm, and D1 only rules out hero knockback. |
| D41 | Death motes and hit 3 length (audit G14, G6) | Add violet motes in the dark look pass (Plan row 9). Update hit 3's length from the measured clip after the D2 re-bake. | The doc already asks for motes, and D1 makes clip timings authoritative. |
| D42 | Block gauge drain (Q4) | A blocked hit drains its full raw damage (multiplier 1.0), then deals 20% chip. | A full gauge then absorbs two HP bars for about 40% of one bar in chip. |
| D43 | Block gauge when max HP changes | Keep the fill ratio; an empty gauge stays empty. | Swapping gear can neither refill nor punish the gauge. |
| D44 | Block gauge on respawn | Full on shrine respawn and fresh spawn. | A respawn should not start with a penalty. |
| D45 | Held block button after the gauge empties | Holding RMB raises the block again at the first refill tick; the empty shake fires only on a new press. | Matches D11 and how held block already behaves. |
| D46 | Block gauge HUD, colours, FX and SFX | Adopt section 4 of block_gauge_spec.md. The gauge bar stays hidden, and there is no block, until the Knight has the shield (D82). | It sits beside the HP bar as the doc says, and an empty-handed Knight has nothing to show. |
| D47 | Command layer design (ActorCommand, Task 5) | Adopt it as the Phase 1 design, fixing the two wording slips noted in 07 when the code is written. | Reviewed and passed, and it delivers the doc's MMO-ready command rule. |
| D48 | Damage roll and Chapter 1 stat formula (Q6) | Uniform whole number between the rounded low and high weapon hit, then combo or skill multiplier, then crit, rounded, minimum 1. No Defense in Chapter 1. | Gives the doc's small numbers with no extra stat. |
| D49 | Weapon tier bonus reading (Q21) | Flat bonus to low / high: +1/+2, +2/+4, +3/+6. | Reads the doc's ranges directly and matches the Q6 roll. |
| D50 | Caster, summoner, minion and elite stats (Q8) | Adopt the draft values in data_draft/monsters.json: caster 80% of melee HP with a violet bolt (7 m, 8 m/s, 0.9 s wind-up, 2.5 s cooldown); summoner 8 s cast, 2 alive, 4 per life; minions 40% HP, damage 2-3 / 3-5 / 5-7, no EXP, coins or drops. | Matches the doc's 80% bolt and 40% minion rules and cannot be farmed. |
| D51 | Monster HP and damage ranges (Q9) | Random whole numbers: HP once per spawn, damage per hit. | Small numbers stay varied and the data already holds ranges. |
| D52 | Attack tokens, crowd hit stop, respawn trigger (Q10) | 2 tokens per pack (1 for a pack of 3), held from wind-up to end of recovery; one freeze per swing capped at 0.09 s; the 60 s timer starts when the last member dies. | Fits the token rule and the 50 to 90 ms hit stop rule. |
| D53 | Boss timings and clear EXP payout (Q11) | Swipe 0.8 s wind-up and 0.9 s recovery; red slam 1.2 s wind-up, 10 s cooldown; impact dodgeable by the roll's 0.40 s of invulnerability; all clear EXP paid on boss death. | Readable starting values for play-testing. |
| D54 | Red slam radius (Q11) | 3.5 m for all three bosses. | A wide ring the 1.5 m roll cannot outrun, so timing the roll is the skill. |
| D55 | Status stacking and boss resistance (Q12) | Reapplying refreshes without stacking. Bosses take a 0.3 s stagger instead of stun and half-strength slow (20%). | Keeps Shield Counter and Ground slam useful without locking a boss. |
| D56 | Skill wind-up, duration and knockback left TBD | Adopt the placeholder numbers in data_draft/skills.json as Phase 3 starting values; D9 values unchanged. | Phase 3 needs a number to tune, and these already sit beside D9. |
| D57 | New skill slotting and runes (doc Proposals) | A new skill fills the first empty slot and can be swapped out of combat. No runes in Chapter 1; their rules are designed later. | Both are the doc's own proposals and add nothing to Chapter 1 scope. |
| D58 | What do elites do differently? | An elite leads a marked pack: 2x HP, 1.3x damage, 3x EXP, one guaranteed coin drop, and only finishers and skills stagger it. It stays disabled until the must-haves ship, and the "appears at dusk" condition is dropped. | Elite is should-have, and it is always dusk on the island. |

## Items and economy

| # | Question | Decision | Reason |
| --- | --- | --- | --- |
| D59 | Which fashion items ship in Chapter 1, and who gives each? | Four: a cape, a hat, an outfit and a weapon skin; no shoes. IDs item_fashion_cape_pine, _hat_ferry, _outfit_dusk, _skin_seam. | The doc ships only part of the layer and allows quest and boss sources only (D7). |
| D60 | Fashion assignment: which quest or boss | Cape: quest_side_a1_08. Hat: quest_side_a2_08. Outfit: Dungeon 2 boss. Weapon skin: Dungeon 3 boss. | One reward in Areas 1 and 2 and two at milestones; Dungeon 1 already pays the first Leaf. |
| D61 | How many items per gear slot? | One per active slot per tier: 18 items. | Already in the draft, matches the price table, and Kintsugi supplies variety. |
| D62 | Gear, bag and junk display names | Gear tiers are Driftwood, Cedar and Shrine-Iron ("Cedar Buckler"). Bags: Ferry Satchel, Cedar Pack, Keeper's Trunk. Junk keeps its placeholder names. | Island materials that read as a clear ladder; Kintsugi stays reserved for Gilded. |
| D63 | Rarity colours | Adopt the draft hex values (#F2F2F2, #5CC975, #F09A3E, #E04452, #F5C84B). | They match the doc's white, green, orange, red and gold. |
| D64 | Prices, sell ratio and stack sizes (Q15) | Checkpoint Scroll 15 coins, sells for 3, stacks to 20. Gear and potions sell for 25% (rounded down). Junk sells for 2, 5 and 9. The merchant offers no swords until the Knight has earned the sword, and no shields until he has the shield (D82). | Keeps the doc's coin sinks meaningful without the shop arming him early. |
| D65 | Per-quest coins (Q15) | Adopt the balance report split (314 / 588 / 992 by area, story paying 1.5x side). | Sums exactly to the doc's area income. |
| D66 | Monster, chest and boss drop rates (Q16) | Gear 3 / 4 / 5% for tiers A to C (Blank 70, Verdant 25, Amber 5); junk 15%; chests always 1 gear (50 / 35 / 15) and 50% a large potion; bosses 1 Amber-or-better item (75/25, final boss 60/40) and 1 large potion. No sword drops or appears in a chest or boss reward until he has earned the sword, and no shield until he has the shield (D82); a locked pick is rerolled among the unlocked items of the same table. | Already in the draft and consistent with D6 rarities. |
| D67 | Verdant gear rewards in Area 1 side and story quests | Keep the ring and boots rewards as drafted. Under D88, quest_side_a1_06 (helmet) and quest_side_a1_08 (chest) give no armour; their replacement rewards are still open. No quest hands over a buckler. | Matches Lior's cut to 2 free armour slots, and no side quest arms him before D82 does. |

## Companions, settings and production

| # | Question | Decision | Reason |
| --- | --- | --- | --- |
| D68 | Which AI tank and damage dealer come later, and where? | None in Chapter 1. Chapter 2 adds a shrine-guardian tank in a dungeon first, then a damage dealer. | Dungeon 2 is Decided as companion-free, and a tank pairs best with the healer. |
| D69 | How do real parties replace AI companions? | Same roles and the same ActorCommand: a player replaces the AI as the command source. No separate mode. | This is what the MMO-ready rules are built for. |
| D70 | Is real co-op ever built? | Not planned for Chapter 1 or its release; keep the data and command layer ready and revisit afterwards. | The first pillar is single-player combat feel. |
| D71 | Full map screen besides the minimap? | No for Chapter 1. | Seven small scenes and one quest marker do not need it; the plan lists it as nice-to-have. |
| D72 | Minimap source (doc Proposal) | A small top-down render of each area. | It follows the real level geometry with no hand-drawn map to maintain. |
| D73 | Quality auto-detection and accessibility defaults (Q20) | Adopt Q20: detect a known dedicated GPU by adapter name for Medium, else Low, saved once; text 100 / 125 / 150%; high-contrast uses solid violet and dashed red outlines. | Matches the doc's two quality levels and promised accessibility settings. |
| D74 | Medium quality's 40 FPS 1% low on integrated graphics | Keep Low as the default there and treat Medium as opt-in. Try a cheaper outline only after a re-measure on mains power. | The 60 FPS promise is about Low, and the QA figures were noisy. |
| D75 | Audio mix and shrine safe radius left TBD | Buses Master 0, SFX -4, Music -6 dB; safe radius hub 12 m, areas 10 m, dungeons 8 m. | Draft starting values, easy to tune. |
| D76 | Keep the title Hakuyo? | Keep it. Lior still has to clear trademark, domain and Steam name before any public page; this decision does not do that. | The web check found no game of that name, and clearance cannot be decided. |

## Assets (no spend is approved by any of these)

| # | Question | Decision | Reason |
| --- | --- | --- | --- |
| D77 | Caster and summoner: recolour or new meshes? | Lean path, as made in PR #13: recolour monster.glb and reuse its rig, 3 cast clips (cast_bolt, summon_rite, cast_alt) and 2 Meshy props (staff, censer): 42 Meshy credits, already spent. No concept images. | Follows the one-rig-family rule and matches the assets that exist. |
| D78 | Triangle budgets for boss, maiden and Haru | Boss 10-12k, maiden 8-10k, Old Haru about 8k with the ledger sculpted in. | Close to the doc's hero and monster budgets and well under 150k per scene. |
| D79 | Maiden and Haru clips and portraits | Maiden: idle_float, glide_follow, cast_heal and a separate cast_cleanse, plus 1 portrait. Haru: idle, idle_doze, talk_gesture and talk_hip, 2 portraits. | Matches the assets made in PR #13. |
| D80 | Nano Banana unit cost (TBD) | Images were made with nano-banana-pro at 9 Meshy credits each: 16 images including 3 rejected, 144 credits (PR #13). Any further spend needs Lior's approval. | Records what was really used and spent. |

## Decided by Lior

| # | Question | Decision | Reason |
| --- | --- | --- | --- |
| D81 | Where is combat tested once the first map and later areas exist? | The combat arena stays in the game as the permanent place for all combat tests. Even after the first map and later areas exist, combat is tested in the arena, not in the world maps. | Lior's decision (Decided (Lior, Dec 13)). |
| D82 | When does the hero get the sword and the shield? | The hero starts with fists only. He earns the sword when he restores Pine Shore Shrine (third story quest, about 30 minutes in). Shiori, the shrine maiden, gives him the shield at the Tide Cave shrine before the Dungeon 1 boss. The combat arena (D81) stays fully armed. | Lior's decision (Decided (Lior, Dec 13)). |
| D83 | When does Crescent, a sword slash, unlock? | Crescent unlocks when he earns the sword (D82), not at level 1. Shield Counter unlocks with the shield or at level 4, whichever is later. The other skill levels stay, except where D86 moves them. | A sword skill cannot come before the sword. |
| D84 | Block angle (playtest spec item 4) | Block covers a fixed 120 degree frontal arc (60 degrees each side). It replaces D1's shield-disc hit test; the disc is kept only to place the block's sparks. | Lior's decision (Decided (Lior, Dec 13)). |
| D85 | Hero outfit (playtest spec item 6) | Path A: repaint the texture of hero.glb. No Meshy credits. | Lior's decision (Decided (Lior, Dec 13)). |
| D86 | EXP and level balance (fresh-eyes review 7.1) | Dungeon 2 clear pays 1,300 EXP and Dungeon 3 clear 1,550; kills give 2 / 4 / 6 EXP by area; the death penalty is 5%; Ground Slam moves to level 6; the level 7 weapon hit is 7 to 13. Boss HP is re-checked in the same task. Aggro Call's new level is not decided yet. This replaces the dungeon clears and totals in D3 and D4: clears 975 / 1,300 / 1,550 = 3,825, kills 3,020, chapter total 17,765 with story and side EXP unchanged; Area 1 ends at 4,500, Area 2 at 10,360, Area 3 at 17,765. Dungeon 3's 1,550 (was 1,250) was added on Dec 14, when Lior accepted the review's recommendation. | Lior's decision (Decided (Lior, Dec 13)). |
| D87 | Kintsugi limits (fresh-eyes review 7.2) | Kintsugi mends are capped by gear tier (1 / 2 / 3). Weapon affixes roll only on the weapon slot and shield affixes only on the shield slot. | Lior's decision (Decided (Lior, Dec 13)). |
| D88 | Area 1 free armour and coin pickup (fresh-eyes review 7.2) | Area 1 quests give free armour for 2 slots instead of 4, so Haru's shop matters. Coins are collected by walking over them. | Lior's decision (Decided (Lior, Dec 13)). |

Which armour stays free under D88 is my recommendation: the ring and boots. The helmet and chest are bought from Haru, and replacement rewards for quest_side_a1_06 and quest_side_a1_08 are still open.

## Still not settled by a decision

- Title clearance for Hakuyo (trademark, domain, Steam name): a task for Lior.
- Move speed 3.0 against 4.2 m/s: deferred by D1 to Phase 5, with real area sizes.
- Shrine spawn positions: wait for the Phase 5-6 scenes.
- Boss HP, prices and other first-model numbers: play-testing retunes them.
- Every Meshy and Nano Banana spend: needs Lior's approval in chat at the time.
- Aggro Call's new level: it shares level 6 with Ground Slam after D86.
- The replacement rewards for quest_side_a1_06 and quest_side_a1_08 (D88).
- Whether quest EXP comes down: at 17,765 the level 10 cap (15,260) is passed before the last dungeon is cleared. Claude's recommendation: leave it until play-testing.
- Levels 7 and 8 both show a 7 to 13 weapon hit after D86.
