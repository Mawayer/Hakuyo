# Hakuyō game design

Dec 13, 2026 · Lior

Hakuyō (白葉, "white leaf") is a single-player, MMO-ready 2.5D chibi action RPG in the style of Lunarium, with a darker retelling of the Lanttia story. This doc is the single source of truth for what the game is; where another doc disagrees, this one wins. The project folder and codename stay ChibiValley.

## Pillars and scope

Six pillars settle every trade-off, in this order:

1. Combat feel comes first. Every system is judged by whether it makes fighting better.
2. Single-player now, MMO-ready by design. No online features are built, but nothing blocks them later.
3. Small numbers and slow, continuous progression: hits of 3 to 7 and monsters of 25 to 35 HP at the start.
4. Quests and dungeons drive levelling, not grinding.
5. A darker tone with chibi proportions: eerie and grieving, with dry humour, not grim-dark.
6. It runs on a normal PC: Windows only, mouse and keyboard, and the Low quality setting holds 60 FPS on integrated graphics.

| Scope | Chapter 1 (the first island) |
| --- | --- |
| Content | A hub shrine, 3 combat areas and 3 dungeons (7 scenes), 15 story steps, 24 side requests |
| Length | 8 to 9 hours, from 7 for a quick run to about 10 for a full one |
| Level cap | 10 (50 is the long-term target) |
| Platform | Windows PC, mouse and keyboard, no controller |
| Out of scope | Online play, trading, auction house, guilds, PvP, raids, voice acting, housing, mounts, gathering professions, fishing |

### MMO-ready rules

- Keys and AI send the same commands (move, attack, skill) into one combat core.
- Skills, monsters, EXP, drops, prices and quests live in data files, never in code.
- Every hero, monster, item and skill has a stable ID and serializable state.
- Companion roles (healer, tank, damage dealer) are data, so real party members can replace AI companions later.
- Saves are data-driven and never networked now.
- EXP is stored in hundredths, and one global EXP multiplier sits in `data/levels.json` under `progression`.
- **Decided:** every `data/` table is JSON and carries a `_provenance` object; `config/tuning.tres` holds feel values only and `config/assets.cfg` stays as it is. The loader casts integer fields and the export includes `data/*.json`.

### How to read this doc

Status words: **Built** is in the proof of concept (POC) today, **Decided** is settled but not built, **Proposal** is suggested and open to change, **Open** needs a decision. Every number is a tuning value in a data file, not a constant in code. The project plan doc lists what the POC must change to reach this design.

| Term | Meaning |
| --- | --- |
| Hakuyō, ChibiValley | The game's title and its project and folder codename |
| The cult | Masked cultists possessed by the evil; the visible enemy |
| Leaf | A fragment of the island's erased memories; a collectible tied to shrines and story |
| Blank Years | The erased era of history the Leaves restore |
| Shrine | Checkpoint, save point, resurrection point and the place for Kintsugi mending; enemy-free |
| Hub | The enemy-free first shrine area with the merchant and Old Haru |
| Area | One of three combat zones, each ending at a dungeon |
| Monster tier A, B, C | Monster strength by area (1, 2, 3) |
| Gear tier 1, 2, 3 | Shop gear strength, unlocked at levels 1, 4 and 7 |
| Rarity | Five leaf-season item colours from Blank to Gilded |
| Violet, red | Violet magic is the cult's blockable magic; red is raw corruption that must be dodged |

## Story and lore

The player is a Knight of the Human faction who wakes on an island that turns out to be Japan, the only place left after something hit the Earth and brought evil. Restoring the island's shrines pushes the cult back and returns the Leaves, fragments of an erased history called the Blank Years.

### Premise

- **Decided:** the player chooses the knight's name. An aunt raised him in a small house, never told him the history of the world and promised to tell him at 18. She died on his 18th birthday, the day she was going to speak.
- **Decided:** the aunt's death stays a mystery until late in the game, and chapter 1 reveals nothing about it.
- **Decided:** this is not the first impact. An earlier one erased an old civilization, which is why history is blank. Japan survived because that civilization built the shrines and torii gates as a protective network, and everyone forgot what they were for. The cultists grew bold as the shrines went dark.
- **Decided:** restoring a shrine costs nothing. It is a pure reward that pushes the cult back, returns Leaves and does not raise enemy numbers or noise.
- **Proposal:** the aunt was a shrine keeper in hiding who knew what the impact did, and she waited until 18 because that is when the knight can carry the truth.
- **Proposal:** the old civilization erased its own history because names and records drew the creatures in. Forgetting was the shield.

### The Leaves and the Blank Years

- **Decided:** Leaves are fragments of the island's erased memories. Collecting them restores shrines and fills the Blank Years.
- Leaves are carved under shrine floors, hidden in cave walls and written in the margins of a ledger. A Leaf makes sense only beside its neighbours.
- The writing is unreadable at first. Each Leaf teaches a few more characters, so later dialogue and inscriptions become readable.
- **Proposal:** the first Leaves are dull, like tax records and ferry schedules. Then one entry stops mid-sentence and the humour goes quiet.
- **Proposal:** the script is already familiar: the knight half-knows the characters from the aunt's lullaby and embroidery, so the first readable Leaf shows she was teaching him all along.

### Magic and the cult

- **Decided:** violet is the cult's controllable magic and can be blocked. Red is raw corruption and must be dodged. This is the lore reason for the telegraph colour rule.
- **Decided:** the enemies are masked cultists, not animals: white skull masks, hooded cloaks, no visible body, only mitten-like hands. They are menacing, but the chibi proportions keep them slightly absurd.
- **Proposal:** cultists gather at dusk and repeat old rituals, bowing at stones and walking the same circuits, so their routes hint at where shrines once stood.

### Characters

| Character | Role | Status | Notes |
| --- | --- | --- | --- |
| The Knight | Player | Built | Human faction, Knight class. Silver hair, amber eyes, red scarf, dark charcoal tunic, no horns or armour. Sword in the right hand, buckler (dark metal, red ring) in the left. About 1.2 m tall |
| Old Haru | First NPC, merchant and quest giver | Decided, not modelled | Keeps the ferry ledger, fines the knight for landing without a permit, dry humour. Proposal: the ledger holds an entry for the knight's landing, dated before he was born, in the aunt's handwriting |
| Hooded cultist | Enemy | Built | Cloak with red trim, white skull mask, mitten hands, bell-shaped silhouette, no weapon, about 1.15 m tall |
| Caster and summoner cultists | Enemies | Decided, not modelled | Same masked family as the boss; one shared rig and mask set recoloured per role |
| Boss cult figure | Boss of each dungeon | Decided, not modelled | A larger masked figure; look still open |
| Shrine maiden spirit | AI healer in the first dungeon | Decided, not modelled | Already dead and bound to the shrine, which is why she cannot die. Her name is open |

### Voice and presentation

- **Decided:** dialogue uses text boxes with portraits and short blips, no voice acting. Portraits are needed for the Knight and Old Haru.
- **Decided:** the humour is dry and comes mostly from NPCs; it goes quiet when the Leaves turn dark.
- **Decided:** music uses Japanese instruments (shamisen, taiko, flute) with dark ambience and drones, one looping track per area.

## World

Chapter 1 is one Japan-inspired island: a hub shrine, three linked combat areas and one dungeon at the end of each area, seven scenes in all. The player travels on foot, under a permanent dusk sky, through temples, torii gates, mist and caves.

| Scene | Type | Monsters | Hero level | Content |
| --- | --- | --- | --- | --- |
| Hub shrine | Enemy-free | None | 1 | Old Haru, the merchant, the first quests, Kintsugi mending |
| Area 1: shore and forest edge | Combat area | Tier A | 1 to 4 | 5 story steps, 8 side requests; learn the combo, block and dodge; Haru's fine gives the first quests |
| Dungeon 1: first cave | Dungeon | Tier A, boss 1 | 4 to 5 | First Leaves, the shrine-maiden spirit healer, boss 1; the clear gives the first readable Leaf |
| Area 2 | Combat area | Tier B | 5 to 7 | 5 story steps, 8 side requests |
| Dungeon 2 | Dungeon | Tier B, boss 2 | 7 | Boss 2; no companion |
| Area 3 | Combat area | Tier C | 7 to 10 | 5 story steps, 8 side requests |
| Dungeon 3 | Dungeon | Tier C, final boss | 9 to 10 | Final boss of chapter 1 |

Names for areas 2 and 3 and for the dungeons are open. The areas link on foot; each restored shrine opens the next area.

### Shrines

- **Decided:** a shrine is enemy-free and works as the save point, the resurrection point and the place where the game resumes after quitting.
- **Decided:** restoring a shrine costs nothing and is a pure reward.
- **Decided:** progress is kept continuously (autosave); the last shrine is stored as the spawn point.
- **Decided:** shrines host Kintsugi mending, the only crafting, and sell Checkpoint Scrolls that return the player to a shrine.
- **Decided:** there are seven shrines: one in the hub, one in each area and one inside each dungeon. They and the scenes use placeholder IDs (`area_1`, `dungeon_1`, `shrine_hub` and so on) until display names are chosen.
- **Decided:** shrines glow with warm pools of light, as lanterns do, against the permanent dusk.

### Respawn and death

- **Decided:** field monsters return about 60 seconds after their pack is cleared; shrines stay enemy-free.
- **Decided:** when the hero dies, he loses 10% of the current level's EXP bar, never de-levels, and resumes at the last shrine with everything else kept.
- **Built (to change):** the POC restarts the fight in place when the player presses Enter.

### Movement through the world

- **Decided:** one run pace, no jump. It stays at the POC's 3.0 m/s in the arena and is settled against 4.2 m/s in Phase 5, with real area sizes. Climbing happens only at marked locations (planned).
- **Decided:** the camera is fixed (angle and zoom, 9.4 m view), so levels are authored for one view: a ground mesh with a painted texture per elevation tier, low-poly props, collision and stairs. The POC's zoom is a development and review tool only.
- **Proposal:** a small top-down map render of each area feeds the minimap (see Quests, UI and settings).

## Hero and combat

Combat is the core of the game. The hero fights with a 3-hit combo, a block backed by a guard meter, a dodge roll and skills on Q, E and R. Every value below is a default in the tuning data and can be changed; the POC reloads it live with F6.

### Controls

| Input | Action | Status |
| --- | --- | --- |
| W A S D or arrow keys | Move, relative to the screen (W moves up the screen) | Built |
| Mouse | Aim; the hero faces the aim point on the floor | Built |
| Left mouse button | Attack, the three-hit combo | Built |
| Right mouse button (hold) | Block | Built |
| Space | Dodge roll | Built |
| Q, E, R | The three equipped skills | Decided, not built (in the POC `Q` is a debug switch of the attack set) |
| F | Interact: talk, pick up loot and coins, climb at marked spots | Decided |
| G | Drink an HP potion; remappable | Decided |
| Esc | Pause; the game also pauses when the window loses focus | Built |
| Enter or F5 | Restart after the hero dies | Built, replaced by shrine respawn |
| F2 to F12 | Debug tools: F2 arrows, F3 arena stats panel (session-only stat edits), F4 quality, F6 reload tuning, F7 passive monster, F8 god mode, F9 respawn monster, F11 fullscreen, F12 screenshot | Built |

Keys are bound by physical position, so they work on any keyboard layout. Key remapping, text size and high-contrast telegraphs are promised at launch. A controller is not planned.

### Basic attack

A three-hit combo on the left mouse button. The first two hits are quick; the third is a heavy finisher with a longer lunge and more knockback. Presses are buffered for 0.25 s, the next hit can chain from 0.30 s, and the attack snaps up to 25° toward an enemy in front. Attacks can be cancelled into movement. Damage is a multiple of the weapon hit, which grows with level and gear (see Progression).

**Decided:** hit timings and hitboxes are measured from the animation clips and stored in `config/assets.cfg`. Hits 1 and 2 below show the measured values; hit 3 shows the target.

| Hit | Length (s) | Damage | Reach (m) | Arc | Lunge (m) | Knockback (m/s) | Hit stop (s) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 0.45 | 1× the hit (3 to 7 at level 1) | 0.82 | 190° | 0.45 | 2.5 | 0.05 |
| 2 | 0.45 | 1.2× (4 to 8) | 0.77 | 173° | 0.50 | 3.0 | 0.06 |
| 3 | 0.62 | 2.4× (7 to 17) | 1.80 | 170° | 0.85 | 7.5 | 0.09 |

Reach is how far the blade goes, not counting the lunge.

**Decided, not built:** hit 3 is a wide sweep. The POC's overhead chop (27° arc, 0.68 m reach) is re-animated to about 170° and 1.80 m before packs are built (Phase 3).

Critical hits happen 3% of the time for 1.25× damage, for the hero and for monsters; the hero's crits show as larger gold numbers, and a monster's crit on the hero shows in amber. Physical Defense (1 for everyone, +4 while the Knight has the shield) is taken off each hit after the crit, and a hit never deals less than 1; a blocked hit takes that whole amount from the guard meter instead of HP. The POC's sword uses fixed damage of 14, 16 and 30 and must change to the multiples above.

### Block

- **Decided, built:** the right mouse button raises the buckler, and it covers a 120° arc in front (60° on each side). The hero stands still while blocking and is not knocked back.
- **Decided, built:** the guard meter. A blocked hit takes its full damage (after crit and Defense) from the meter, and HP takes nothing. The meter equals max HP (a tuning multiplier, 1.0 now, lets shield tiers raise it later). It starts refilling 2 s after the hero stops blocking and is full about 4 s later.
- **Decided, built:** emptying the meter breaks the guard: a 0.5 s stagger in which the hero cannot act, and no blocking again until the meter is back to 30%. While the meter is empty, hits go to HP.
- **Decided:** the boss's red ground slam cannot be blocked; it goes through a raised shield and has to be dodged.
- A blocked hit pops a small "Blocked"; a broken guard pops "Guard Break!".
- **Decided, built:** there is no perfect block, slow motion or block counter.
- Shield Counter is a skill, not a block bonus: it can be used within 1.5 s after any successful block.

### Dodge

**Decided, built:** Space rolls 1.5 m in 0.32 s, followed by 0.08 s of recovery. The hero is invulnerable for the whole roll, recovery included. The roll cannot be interrupted, passes through monsters and has a 0.45 s cooldown. The cooldown is the only limit; there is no stamina and no charges.

### Resources

| Resource | Level 1 value | Rule |
| --- | --- | --- |
| HP | 50 | Grows 8 per level to 122 at level 10; gear adds more |
| MP | 30 | Grows 3 per level to 57 at level 10; regenerates 2 per second and gains 1 per landed hit |
| Guard meter | 1× max HP | Refills fully in 4 s, starting 2 s after the block is lowered |
| Potions | HP only, 10 s shared cooldown | Small, medium and large heal 10, 25 and 50 HP; bought or dropped; shrines do not refill them; a stack holds 100 |

The POC uses 100 HP and has no MP, and must change to the values above. Core stats planned for later formulas: Attack Power, Magic Power, Crit Rate (3%), Crit Damage (1.25×), Defense (starts at 1), Magic Defense and Regeneration Rate. Movement speed stays fixed.

### Targeting

Aim follows the mouse on the floor plane. Aim assist keeps a 25° cone; there is no lock-on. **Built.**

### Status effects

| Effect | Rule |
| --- | --- |
| Slow | 40% for 3 s |
| Stun | 1.5 s |
| Burn | 3% of the target's max HP per second for 4 s; the healer cleanses it |

Three icons and three timers appear on the hero and on monsters. **Decided, not built.**

### Feel

Hits freeze the game for 50 to 90 ms, shake the camera, flash the target white and throw sparks and a damage number. Finishers and crits add a camera zoom punch. Death slows time and dissolves the body into violet motes. Slash trails, sparks, rings and damage numbers use red and violet; crits are gold. **Built.**

## Skills

The hero learns 7 skills automatically at fixed levels; there are no skill points and no skill tree in chapter 1. He equips any learned skill into the Q, E and R slots, so skill data stays separate from the keys. A skill without MP or off cooldown does nothing but shake its icon. Skills hit for a multiple of the weapon hit, so they grow with level and gear.

| Skill | Unlock level | Damage | MP | Cooldown | What it does | Status |
| --- | --- | --- | --- | --- | --- | --- |
| Crescent | 1 | 2.2× the weapon hit | 9 | 3 s | A red and violet slash wave, 1.2 m wide, that flies 6 m at 14 m/s | Decided |
| Dash | 2 | 2.6× | 10 | 5 s | A 3.6 m dash toward the aim, hitting everything on a 1.0 m wide path; invulnerable while dashing | Decided |
| Whirlwind spin | 3 | 1.8× | 10 | 6 s | A spin that hits everything within 2.0 m of the hero | Decided |
| Shield Counter | 4 | 2× plus a 1.5 s stun | 0 | 4 s | A 0.45 s shield bash hitting a 90° cone with 1.6 m reach, usable within 1.5 s after any successful block; no perfect-block timing | Decided |
| Aggro Call | 6 | none | 7 | 12 s | Pulls every monster within 10 m to attack the hero; the attack-token rule still stops a pulled pack from striking together | Decided |
| Ground slam | 8 | 3× plus a 40% slow for 3 s | 14 | 8 s | An area slam within 2.8 m of the hero | Decided |
| Burst | 9 | 4× | 18 | 9 s | A 0.35 s wind-up, then a 2.6 m area blast with 9 m/s knockback | Decided |

The POC has no skills: the three it had were removed, and these are built in Phase 3. Levels 5, 7 and 10 teach no skill: level 5 follows the first dungeon, level 7 unlocks tier 3 gear and level 10 is the cap.

- **Proposal:** a newly learned skill goes into the first empty slot, and the player can swap it at any time outside combat.
- **Proposal:** runes later modify skills and reuse the red and violet effect colours. Their name, rules and sources are open, and no rune ships in chapter 1.

## Monsters, bosses and the healer companion

### Monster behaviour

Monsters are masked cultists. The built melee cultist idles until the hero is within 7 m, pauses 0.45 s, chases at 2.1 m/s, stops in range and winds up for 0.7 s while a violet sector fills on the floor. The swipe lunges 1.1 m. It then recovers for 0.75 s, which is the player's punish window. After any hit the hero is invulnerable for 0.8 s, so there is no stun-lock. A monster can be staggered, dissolves into violet motes on death and respawns about 60 s after its pack is cleared.

| Role | Status | Behaviour |
| --- | --- | --- |
| Melee swiper | Built | As above |
| Ranged caster | Decided, not built | Fires a bolt that does about 80% of its tier's swipe damage; violet projectiles can be blocked |
| Summoner or buffer | Decided, not built | Calls minions with about 40% of its tier's HP; needs a spawn limit |
| Elite | Proposal | Appears at dusk; a stronger variant of an area's monster with a better drop |

Monsters come in packs of 3 to 6. An attack-token rule lets only some of a pack strike at once, including a pack pulled by Aggro Call. A hit-stop rule for crowds and a performance check with 6 enemies on Low and Medium are required before packs ship. All casters, summoners and bosses share one masked rig family, recoloured per role.

### Monster tiers

| Tier | Area | Monster level | HP | Swipe damage | Kill EXP | Coins (60% drop) |
| --- | --- | --- | --- | --- | --- | --- |
| A | 1 | 2 | 25 to 35 | 3 to 5 | 1 | 2 |
| B | 2 | 5 | 50 to 70 | 6 to 9 | 2 | 4 |
| C | 3 | 8 | 100 to 140 | 10 to 14 | 3 | 7 |

The POC cultist has 160 HP and hits for 14, and must be retuned to tier A. A tier A monster falls to one or two combos at level 1; a tier C monster takes about 6 hits at level 10. Each monster's EXP sits in a per-monster table in the data, with no difficulty setting.

### Bosses

Each dungeon ends in a larger masked cult figure. Telegraph colours carry the rules: violet sectors can be blocked, and the red ground-slam shockwave, a wide ring on the floor, must be dodged. The boss's look is open.

| Boss | Recommended level | HP | Swipe damage | Red slam | Clear EXP | Coins |
| --- | --- | --- | --- | --- | --- | --- |
| Dungeon 1 boss | 4 | 1,800 | 8 to 12 | 22 | 975 | 120 |
| Dungeon 2 boss | 7 | 3,000 | 11 to 16 | 30 | 1,000 | 220 |
| Dungeon 3 boss, final | 9 | 4,800 | 13 to 19 | 34 | 1,250 | 400 |

Boss HP is sized for a fight of about 2.5 to 4 minutes, assuming the hero attacks 45% of the time and uses skills. Gear and the healer shorten it, so play-testing sets the final values. The red slam takes about 30% of the hero's HP at the recommended level. Dungeon monsters give their normal kill EXP; the clear EXP comes from the boss and the clear bonus.

### Healer companion

| Property | Rule |
| --- | --- |
| Identity | A shrine maiden spirit bound to the shrine. She is already dead, which is why she cannot die. Her name is open |
| Where | Only in dungeon 1; she appears when the hero enters. The hub, the areas and dungeons 2 and 3 are solo |
| Behaviour | Follows the hero, cannot die, cannot be targeted and takes no commands; she has no HP bar |
| Healing | 12% of the hero's max HP every 3 s while he is below 70% HP, plus a 40% heal on a 20 s cooldown; she also cleanses burn |
| Design role | Potions heal only 8 to 20% of max HP and have a 10 s cooldown, so the healer stays needed |

AI tank and damage-dealer companions may join later dungeons. Companion roles are data, not code, and real party members are meant to replace them in a future online mode. Which companions, which dungeons and how parties replace them are open.

## Progression

The first island has a level cap of 10 and takes 8 to 9 hours. Levels come from quests and dungeons; kills give little, so grinding is the slowest way to level. Numbers are small on purpose and every level takes a little longer than the last. All figures are a first model checked by running the arithmetic; they are tuning values, not final. Levelling is automatic: a level raises HP, MP and the weapon hit, teaches skills and unlocks gear, with no stat points.

### Where EXP comes from

| Source | Share | Total EXP | Count | EXP each |
| --- | --- | --- | --- | --- |
| Monster kills | 10% | 1,510 | 700 kills (180, 230 and 290 by area) | 1, 2 and 3 by area |
| Story quests | 40% | 6,300 | 15 | 345 rising to 495 |
| Side quests | 30% | 4,620 | 24 | 155 rising to 230 |
| Dungeon clears | 20% | 3,225 | 3 | 975, 1,000 and 1,250 |
| Total | 100% | 15,655 |  | The level bars need 15,260; the 2.6% extra is margin for rounding and a death |

A dungeon is the densest content: about 22 minutes pay 975 to 1,250 EXP, about 1.5 to 1.7 times the questing rate, and it holds the boss. With 30% on side quests, a player who skips them all still reaches level 8 from story, dungeons and kills, so the story never forces side content; level 10 needs most of it. The third dungeon's clear lifts the hero to level 10, and the first dungeon's clear lifts him to level 5.

### Level table

| Level | EXP to next | Total EXP | HP | MP | Weapon hit | Reached after (min) |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 800 | 0 | 50 | 30 | 3 to 7 | 0 |
| 2 | 940 | 800 | 58 | 33 | 4 to 8 | 30 |
| 3 | 1,110 | 1,740 | 66 | 36 | 4 to 9 | 66 |
| 4 | 1,310 | 2,850 | 74 | 39 | 5 to 10 | 108 |
| 5 | 1,550 | 4,160 | 82 | 42 | 5 to 11 | 157 |
| 6 | 1,830 | 5,710 | 90 | 45 | 6 to 12 | 204 |
| 7 | 2,160 | 7,540 | 98 | 48 | 6 to 12 | 261 |
| 8 | 2,550 | 9,700 | 106 | 51 | 7 to 13 | 324 |
| 9 | 3,010 | 12,250 | 114 | 54 | 7 to 14 | 388 |
| 10 | cap | 15,260 | 122 | 57 | 8 to 15 | 463 |

Formulas for the data file: EXP to next = 800 × 1.18^(level − 1), rounded to the nearest 10; HP = 50 + 8 × (level − 1); MP = 30 + 3 × (level − 1); weapon hit low = 3 + 0.55 × (level − 1) and high = 7 + 0.9 × (level − 1), both rounded for display. Quest EXP rises evenly from the first to the last quest of its kind, rounded to 5. The time column is minutes of play for a player who does all the content in order without dying (worked out before the latest quest values, so it can be a few minutes off). A level takes about 30 minutes at the start and about 75 at the end.

### Content plan

| Area | Levels | Story steps | Side requests | Dungeon | Monsters | Minutes |
| --- | --- | --- | --- | --- | --- | --- |
| 1: shore | 1 to 4, level 5 at the dungeon clear | 5 | 8 | Dungeon 1 with the healer, recommended level 4 | Tier A | 156 |
| 2 | 5 to 7 | 5 | 8 | Dungeon 2, recommended level 7 | Tier B | 156 |
| 3 | 7 to 10 | 5 | 8 | Dungeon 3 and the final boss, recommended level 9 | Tier C | 156 |

The plan counts 11 minutes per story step, 8 per side request, 22 per dungeon and 15 per area for the hub, shops and walking: 468 minutes, or 7.8 hours. Deaths, shopping, exploring and retries add 10 to 20%, so a typical player needs 8 to 9.5 hours. A story-only route takes about 5 hours and ends at level 8. Area 1 alone (about 2.6 hours) is the natural vertical slice to build first.

### Anti-grind rules

- A monster gives full EXP while the hero is at most 2 levels above its level, half at 3 to 4 levels above, and a tenth from 5 levels above. Monster levels are 2, 5 and 8 in areas 1, 2 and 3.
- Respawn takes about 60 seconds, so one spot cannot be farmed continuously.
- Quests and dungeon clears pay once, and their EXP does not depend on the hero's level.
- There is no rested EXP and no EXP booster in chapter 1.
- Death costs 10% of the current level's bar (80 EXP at level 1, 301 at level 9) and never de-levels.

At 5 kills a minute, which is fast for packs of 3 to 6, grinding gives about 5, 10 and 15 EXP a minute in areas 1, 2 and 3, while questing gives about 27, 31 and 35 (each area's story and side quest EXP over its 119 quest minutes). Grinding therefore runs at roughly 20 to 45% of the questing rate before the level-gap penalty.

## Items and economy

Nothing in this section is built yet. All prices and bonuses are first-model tuning values.

### Gear and fashion

- **Decided:** 10 stat slots: weapon, shield, helmet, chest, gloves, boots, necklace, two rings and a charm. Chapter 1 fills six: weapon, shield, helmet, chest, boots and one ring. Gloves, necklace, the second ring and the charm are defined but stay empty. Only the weapon and shield change the hero's model (the sword and buckler sockets).
- **Decided:** a separate cosmetic layer of fashion wearables with no stats, visible on the model: outfit, hat, cape, shoes and weapon skin. Chapter 1 ships only part of it, and it comes only from quests and bosses, never from random drops.
- **Decided:** five rarity tiers named for leaf seasons: Blank (white), Verdant (green), Amber (orange), Crimson (red) and Gilded (gold, tied to Kintsugi). Rarity sets the item colour, the tooltip frame and the number of affixes (Blank 0, Verdant 1, Amber 2, Crimson 3); it does not multiply base stats.
- The equipment screen shows tooltips and compares an item with the one worn.

### Gear tiers and prices

| Item | Price in coins | Unlocks at level | Bonus |
| --- | --- | --- | --- |
| Small, medium, large HP potion | 4, 10, 20 | 1 | Heals 10, 25, 50 HP |
| Tier 1 weapon, shield, other slot | 60, 40, 25 | 1 | Weapon hit +1 to +2; shield and armour +1 max HP |
| Tier 2 weapon, shield, other slot | 200, 130, 80 | 4 | Weapon hit +2 to +4; shield and armour +3 max HP |
| Tier 3 weapon, shield, other slot | 600, 400, 250 | 7 | Weapon hit +3 to +6; shield and armour +5 max HP |
| Bag upgrades | 75, 150, 300 | 1 | +3 inventory slots each |

"Other slot" covers the armour and jewellery slots (helmet, chest, boots and one ring in chapter 1). A tier 1 set for the six slots costs 200 coins, and a tier 2 weapon and shield together cost 330. The hero earns about 4,600 coins in the chapter (about 650 in area 1, 1,360 in area 2 and 2,610 in area 3). The gear for those six slots across all three tiers, plus the three bags, costs 3,375. **Decided:** prices stay as they are; potions, Checkpoint Scrolls and mending take up the rest (three mends on a tier 3 weapon alone cost 1,050), so the hero still has to choose. Play-testing may retune this.

### Coins and the merchant

- **Decided:** monsters drop coins, 60% of the time, by tier (2, 4 and 7 coins); quests and boss chests also pay coins. Coins are picked up with F, like loot.
- **Decided:** there is one coin unit, named coins.
- **Decided:** one merchant buys junk and sells potions, gear and bags. **Proposal:** Old Haru is the first seller, since he already fines the knight.
- **Decided:** coin sinks in chapter 1 are merchant gear and potions, bag upgrades, Checkpoint Scrolls and Kintsugi mending and upgrades.

### Potions

HP potions only. They stack to 100 and heal a fixed amount (10, 25 or 50 HP). They are bought or dropped and shrines do not refill them. A 10 s cooldown is shared by all tiers, and G is the default key. A small potion drops 8% of the time from any kill, a medium one 4% from tier B and C monsters, and a large one only from dungeon chests and bosses. MP potions are left out for now.

### Inventory

**Decided:** one shared inventory of 20 slots; each bag bought from the merchant adds 3, for 29 with all three bags. Equipped items, quest items and Leaves take no bag slots, and potions stack to 100 per slot. Loot is random, from a drop table per monster with a percentage per item, kept in a loot database. The player picks items up with F. Crafting needs no materials, so a materials category is not needed.

### Crafting: Kintsugi mending

**Decided:** Kintsugi mending is the only crafting, with no gathering, no recipes and no materials system. At a shrine, worn gear is mended with coins, up to 3 times per item. Each mend adds one random affix and costs 25%, 50% and then 100% of the item's buy price; any mended item becomes Gilded. The affix pool is +2 max HP, +1 weapon hit high, +3% crit rate, +2 HP per potion and +10% guard meter refill.

## Quests, UI and settings

### Quests

- **Decided:** chapter 1 has 15 story steps and 24 side requests, spread evenly over the three areas (5 and 8 each). Old Haru gives the first quests. Quests and dungeon clears pay EXP, coins and sometimes items, once.
- **Decided:** a small quest log and NPC dialogue; no daily or timed tasks.
- **Proposal:** side requests are hand-made and tied to the lore, in a few types (kill, deliver, explore, puzzle), with no filler kill counts. Cutting to 16 is the fallback if the content cost is too high; each quest's EXP would then rise to keep the same total.
- **Proposal:** a Leaf archive and a bestiary reward knowledge and access (script characters, secret paths, drop-table info) and never flat stats.

### Screens and HUD

| Element | Status | Notes |
| --- | --- | --- |
| HP bar, portrait, dodge pip, combo counter | Built | Drawn from code |
| MP bar and Q, E and R icons with cooldowns | Decided, not built | Removed from the POC with the skills |
| Guard meter bar | Built | A thin bar under the HP bar; amber with a 30% mark while broken |
| Potion cooldown timer and status icons (slow, stun, burn) | Decided, not built | One timer, three icons |
| Minimap | Decided, not built | Small, with one quest marker; needs a top-down render of each area |
| Quest log | Decided, not built | Story steps and side requests |
| Dialogue box | Decided, not built | Text, portraits and short blips; portraits for the Knight and Old Haru |
| Inventory, equipment and compare screen | Decided, not built | Tooltips, rarity frames, 10 stat slots plus the fashion layer |
| Merchant screen | Decided, not built | Buy, sell junk, bag upgrades, Checkpoint Scrolls |
| Settings menu | Decided, not built | See below |

The old plan also listed a full map screen; the questionnaire chose the small minimap with one quest marker, and a full map screen is open.

### Settings and accessibility

- **Decided:** key remapping (including the potion key G), text size and high-contrast telegraphs.
- Screen shake and flash sliders are not promised, although the tuning values exist.
- There is no difficulty setting. Monster EXP and tuning live in the data.
- Quality has two levels: Low (no outline, no MSAA, 0.75 render scale) and Medium. Low is the default on integrated graphics and Medium when a dedicated GPU is found.
- Saving is automatic and continuous; the game resumes at the last shrine.

## Look, camera, audio and technical limits

### Look

- **Decided:** hand-painted 2.5D that feels like a painting come alive: low-poly 3D chibi characters with painted textures, toon shading with 2 to 3 light bands, a rim light and an inverted-hull outline (Medium quality only), seen through one fixed orthographic camera. The reference is Lunarium; gameplay and feel also draw on Tera, MapleStory and Sea of Stars.
- **Decided:** permanent dusk with warm pools of light at shrines and lanterns, one lighting setup to paint and tune: one warm directional light from the upper left, blob shadows and a cool shade tint. Mist drifts across the island.
- **Decided:** the palette comes from the characters: silver hair, amber eyes and a red scarf on a charcoal tunic; a red-trimmed dark cloak and white skull mask on the cultist; red and violet effects.
- **Built, to change:** the current floor is pale sandstone on a lavender gradient, too bright for the tone. The dark pass moves it to dusk colours, with warm light only on the hero's side, and adds a painted floor texture and backdrop.
- Effects use red and violet for slash trails, sparks, rings and damage numbers; crits are gold; telegraphs are a violet sector on the floor, and red for the boss's ground slam ring.

### Camera and scale

| Item | Value |
| --- | --- |
| Camera | One orthographic camera, pitch -30°, yaw 45°, view height 9.4 m; fixed angle and zoom. The floor reads as a 2:1 diamond (diamond isometric) |
| Resolution | 1920×1080 base, canvas\_items stretch, aspect keep, default window 1600×900; the 3D image never renders taller than 1080 |
| Scale | Hero 1.2 m (about 10.9% of screen height, about 118 px at 1080p), monster 1.15 m, 1 m tile grid |
| Readability | Walkable floors stay clean and low-noise so silhouettes and telegraphs read clearly |
| Budgets | Under 150 draw calls and 150k triangles; hero about 12k triangles, monster about 8k, props about 2k |

### Asset pipeline

Characters are made with Meshy from Nano Banana concept images (front and back), rigged and animated in Meshy and cleaned in Blender. Props are made with Meshy and cleaned in Blender. The floor and backdrop are painted from Nano Banana images and set in the asset config. Every Meshy credit spend is confirmed first, with at most 3 retries per asset.

### Audio

Japanese instruments with dark ambience (shamisen, taiko, flute, drones), one looping track per area. The POC has 12 generated placeholder sound files that real sounds replace by name.

### Performance

The game must run on a normal computer, so Low is the baseline and Medium is a bonus. Measured with the built-in benchmark on an Intel UHD integrated GPU: 30 s of autopilot combat per setting, VSync off.

| Quality | Window | Average FPS | 1% low FPS | Worst frame | Draw calls | Triangles |
| --- | --- | --- | --- | --- | --- | --- |
| Low: no outline, no MSAA, 0.75 render scale | 1920×1080 | 200 | 118 | 13.7 ms | 68 | 25k |
| Medium: outline, 2× MSAA, full scale | 1920×1080 | 111 | 40 | 30.3 ms | 74 | 47k |
| Low, fullscreen | 2560×1440 | 127 | 71 | 15.2 ms | 66 | 25k |

Targets: Low holds 60 FPS at 1080p on integrated graphics and Medium holds 60 FPS on an entry-level dedicated GPU. Everything is created at load and reused, nothing is allocated per frame, and physics interpolation keeps 144 Hz screens smooth. Medium's 40 FPS 1% low on integrated graphics is the open performance issue.

## Open questions

Each item needs a decision before the system it touches is built. Everything not listed here is decided or marked as a proposal above.

### Story and lore

- [ ] What hit the Earth, where did it come from, and who was the old civilization that built the shrines?
- [ ] How did the knight get from the aunt's house to the island, and who sent him?
- [ ] Who killed the aunt, or was it an accident, and who else knew the truth? (It stays a mystery until late in the game.)
- [ ] Why does the ledger predict the knight's arrival, and does Haru know why?
- [ ] Who is the evil, and what is it after: names, memory or the shrines?
- [ ] Is "Leaves" the final name for the fragments?
- [ ] Does recovering a Leaf still make the island louder, given that restoring a shrine costs nothing?
- [ ] What is the shrine maiden spirit's name?
- [ ] What do the bosses look like, and which is the final boss?

### Items and economy

- [ ] Which fashion items ship in chapter 1, and which quest or boss gives each?
- [ ] How many items per gear slot ship in chapter 1?
- [ ] Is Old Haru the first seller, or a travelling merchant near the first shrine?

### Combat and companions

- [ ] Which AI tank and damage-dealer companions come later, and in which dungeons?
- [ ] How do real parties replace the AI companions later: same roles, same commands, or a separate mode?
- [ ] What do elites do differently from normal monsters?

### Production

- [ ] Names for areas 2 and 3 and for the three dungeons.
- [ ] Is a full map screen wanted besides the minimap?
- [ ] Clear the title Hakuyō (trademark, domain, Steam name). A web check found no game under that name; Hakuoki is a similar-sounding franchise.
- [ ] How to fix Medium quality's 40 FPS 1% low on integrated graphics: a cheaper outline, or Low as the only default there.
- [ ] Is real co-op ever built? It is undecided; the data stays ready for it.
