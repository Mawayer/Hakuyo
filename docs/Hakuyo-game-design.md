# Hakuyō game design

Dec 13, 2026 · Lior. Updated Dec 14, 2026 to decisions D1 to D103, Dec 16, 2026 for the two classes (Guardian and Duelist, starting bare-fisted), and Dec 20–21, 2026 to decisions D109–D131 (incl. live PR #65 D111, PR #66 D112, PR #67 D113, PR #68 D114, and Dec 21 confirmations). Numbers D1–D103 point to `AntigravityInbox/04_decisions.md`; D104–D131 point to `docs/DECISIONS.md`.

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
| The cult | Masked cultists: islanders who gave up their names, led by a small inner circle (D92) |
| The Ward | The hero; the player names him (D95) |
| Leaf | A fragment of the island's erased memories; a collectible tied to shrines and story |
| Blank Years | The erased era of history the Leaves restore |
| Shrine | Checkpoint, save point, resurrection point and the place for Kintsugi mending; enemy-free |
| Hub | The enemy-free first shrine area with the merchant and Old Haru |
| Area | One of three combat zones, each ending at a dungeon |
| Monster tier A, B, C | Monster strength by area (1, 2, 3) |
| Gear tier 1, 2, 3 | Shop gear strength, unlocked at levels 1, 4 and 7 |
| Rarity | Five leaf-season item colours from Blank to Gilded |
| Violet, red | Violet magic is the cult's blockable magic; red is heavy raw corruption that ignores post-hit invulnerability (Guardian's raised Kite Shield stops it too since D113; non-blockers must dodge with Space) |
| The Unwritten | Internal name for the thing that feeds on names and memory; never spoken in chapter 1 (D18) |

## Story and lore

The player is the Ward, who wakes on the beach of a dusk island. The island is Japan-inspired, and beyond it lies a wider, fading world (D94). Restoring the island's shrines pushes the cult back and returns the Leaves, fragments of an erased history called the Blank Years.

### Premise

- **Decided:** the player names the Ward. An aunt raised him in a small house, never told him the history of the world and promised to tell him at 18. She died on his 18th birthday, the day she was going to speak.
- **Decided:** she had arranged his passage to the island long before and left a note telling him to take it when she was gone. The boat broke up near the shore (D15).
- **Decided:** the cult's inner circle killed her to stop her telling him (D16, D92). The death stays a mystery until late in the game; chapter 1 reveals nothing about it. Old Haru and Shiori each know part of the truth.
- **Decided:** a body from outside the sky, the Falling Star, carried the evil. An earlier fall from the same source was the first impact and erased an old civilization, which is why history is blank. Its people, the islanders' own ancestors, built the shrines and torii gates as a protective network, and everyone forgot what they were for. The cult grew bold as the shrines went dark. Chapter 1 reveals none of this (D14).
- **Decided:** the evil is a formless thing that feeds on names and memory. It attacks the shrines because they keep it out (D18).
- **Decided:** restoring a shrine costs nothing. It is a pure reward that pushes the cult back, returns Leaves and does not raise enemy numbers or noise.
- **Decided:** the aunt was a shrine keeper in hiding who knew what the impact did, and she waited until 18 because that is when the Ward can carry the truth (D21).
- **Decided:** the old civilization erased its own history because names and records drew the creatures in. Forgetting was the shield (D21).

### The Leaves and the Blank Years

- **Decided:** Leaves are fragments of the island's erased memories. Collecting them restores shrines and fills the Blank Years. "Leaves" is the final name (D19), and recovering one never raises enemy numbers or noise; only the writing and dialogue darken (D20).
- Leaves are carved under shrine floors, hidden in cave walls and written in the margins of a ledger. A Leaf makes sense only beside its neighbours.
- The writing is unreadable at first. Each Leaf teaches a few more characters, so later dialogue and inscriptions become readable.
- **Decided:** the first Leaves are dull, like tax records and ferry schedules. Then one entry stops mid-sentence and the humour goes quiet (D22). The Dungeon 1 clear gives the first readable Leaf (D8).
- **Decided:** the script is already familiar: the Ward half-knows the characters from the aunt's lullaby and embroidery, so the first readable Leaf shows she was teaching him all along (D22).
- **Decided:** a Leaf archive and a bestiary give knowledge and access only, never stats (D31).

### The half-legible script

**Decided, not built (D99):** this is the game's signature. Words the island has lost, in place names, plaques, boss bars and Old Haru's speech, show as blanks and are written back as the hero reads Leaves. Text the player has to act on is never blanked: quest goals, the quest log, item stats, controls and boss tells.

**Proposal:** three unlock tiers, one per Leaf, drawn as faded or scraped brush strokes rather than boxes.

### Magic and the cult

- **Decided:** violet is the cult's controllable magic and can be blocked. Red is raw corruption — older than the cult (D24) — drawn as a high-contrast dashed red telegraph that lands through post-hit invulnerability; since **D113**, the Guardian's raised Kite Shield stops even red boss attacks (draining the guard meter), while non-blockers (or an unguarded Guardian) must evade with Space.
- **Decided:** most enemies are masked cultists: white skull masks, hooded cloaks, no visible body, only mitten-like hands. They are menacing, but the chibi proportions keep them slightly absurd. A few approved wild shore creatures (such as the Breaker Crab in Dusk Coast pack `1B`, D124 — a plain wild shore animal with no white leaf on death) also inhabit the coast alongside the cultists.
- **Decided:** they are islanders who gave up their names to hide and emptied out. A small named inner circle keeps its own names by stealing others' (D92). Fighting them releases them more than it kills them.
- **Decided:** chapter 1 only hints at this: a white leaf rising when a cultist dies, rare whispers after the first Leaf, and one line from Old Haru late in Area 3. The plain reveal is chapter 2's (D93).
- **Decided:** cultists gather at dusk and repeat old rituals, bowing at stones and walking the same circuits, so their routes hint at where shrines once stood (D22).

### Characters

| Character | Role | Status | Notes |
| --- | --- | --- | --- |
| The Ward | Player | Built | Silver hair, amber eyes, crimson scarf, ivory surcoat with indigo trim, indigo trousers, tan boots, a leather belt and cross-strap; no horns or armour. Starts with bare fists only (unclassed; *Wanderer* in the combat arena); in story quest 2 tries both kits in a free trial bout (D129), then locks into **Guardian** (Guardian's Pike and Kite Shield — the shield's model is still the round dark-metal buckler with a red ring; Astra 12's kite shield is not applied yet) or **Duelist** (Frostleaf Twin Blades per D111, ~0.496 m each, no shield, D118). About 1.2 m tall |
| Old Haru | First NPC, only chapter 1 merchant, quest giver | Modelled, not in the game | Keeps the ferry ledger and fines the Ward for landing without a permit; dry humour that thins out and turns sad by Area 3, because the ledger is how he keeps his own name (D98). The ledger holds an entry for the Ward's landing, written before he was born, in the aunt's handwriting; Haru knows the hand but not why the date (D17) |
| Hooded cultist | Enemy | Built | Cloak with red trim, white skull mask, mitten hands, bell-shaped silhouette, no weapon, about 1.15 m tall |
| Caster and summoner cultists | Enemies | Modelled, not in the game | Recolours of the monster's mesh and rig with cast clips, a staff and a censer (D77) |
| Boss cult figure | Boss of each dungeon | Boss 1 modelled, not in the game | A tall masked figure; the proportions are meant to unsettle: the hunger "stretched" them (D96) |
| Shiori, the shrine maiden spirit | AI healer in the first dungeon | Modelled, not in the game | Already dead and bound to the shrine, which is why she cannot die. Her name means "bookmark" (D23). The Bell Warden was her fellow keeper (D97) |

### Voice and presentation

- **Decided:** dialogue uses text boxes with portraits and short blips, no voice acting. Portraits are needed for the Ward, Old Haru and Shiori.
- **Decided:** the humour is dry and comes mostly from NPCs; it goes quiet when the Leaves turn dark.
- **Decided:** music uses Japanese instruments (shamisen, taiko, flute) with dark ambience and drones, one looping track per area.

## World

Chapter 1 is one Japan-inspired island: a hub shrine, three linked combat areas and one dungeon at the end of each area, seven scenes in all. The player travels on foot, under a permanent dusk sky, through temples, torii gates, mist and caves.

| Scene | Type | Monsters | Hero level | Content |
| --- | --- | --- | --- | --- |
| Haru's Landing (hub shrine) | Enemy-free | None | 1 | Old Haru, his shop, the first quests, Kintsugi mending |
| Area 1: Pine Shore *(Region 1: The Dusk Coast)* | Combat area | Tier A (plus Breaker Crab `1B`, Tide Elite `3D`/`4D`) | 1 to 4 | Seamless `~300 × 220 m` crescent island with Haru's Landing (D121): 5 story steps, 8 side requests (Sachi, Ren, Yuzu, Issei & Haru); bare fists and roll, then free trial bout + permanent class lock (**Guardian or Duelist**, D116, D129) + **Quickening (`Shift`)** in story quest 2 at Pine Shore Shrine (D122) |
| Dungeon 1: Tide Cave | Long first dungeon | Tier A+ (7 rooms, Cinder Casters R3–R5 apply Burn), boss 1 (`2.40 m`) | 4 to 5 *(soft min 3)* | Shiori AI healer (**untouchable**, no Spirit bar, calm `2–3 m` follow, D112, D120); Easy, Medium and Hard modes for Tide Cave only for now (repeat clears pay kill EXP + boss coins `120 / 150 / 180` only, D123, D126, D131, D225); weapon awakens mid-fight to Tier 2 at `45% HP` (D117, D130); first clear gives the first readable Leaf |
| Area 2: Mist Terraces | Combat area | Tier B | 5 to 7 | 5 story steps, 8 side requests *(1 new NPC planned later; Haru & Shiori bridge until then, D127)* |
| Dungeon 2: Sunken Temple | Dungeon | Tier B, boss 2 | 7 to 8 | Boss 2; no companion *(Easy/Hard decided after play-testing Tide Cave, D131)* |
| Area 3: Torii Heights | Combat area | Tier C | 8 to 10 | 5 story steps, 8 side requests *(1 new NPC planned later; Haru & Shiori bridge until then, D127)* |
| Dungeon 3: Blank Sanctum | Dungeon | Tier C, final boss | 9 to 10 | Final boss of chapter 1 *(Easy/Hard decided after play-testing Tide Cave, D131)* |

Display names are decided (D28); the data IDs do not change. The areas link on foot; each restored shrine opens the next area. The combat arena is not part of the island: it stays in the game as the permanent place for combat tests, fully armed (D81).

### Shrines

- **Decided:** a shrine is enemy-free and works as the save point, the resurrection point and the place where the game resumes after quitting.
- **Decided:** restoring a shrine costs nothing and is a pure reward.
- **Decided:** progress is kept continuously (autosave); the last shrine is stored as the spawn point.
- **Decided:** shrines host Kintsugi mending, the only crafting, and sell Checkpoint Scrolls that return the player to a shrine.
- **Decided:** there are seven shrines: one in the hub, one in each area and one inside each dungeon. Each is "<scene> Shrine" (D28); data keeps the IDs (`area_1`, `shrine_hub` and so on). The safe radius is 12 m at the hub, 10 m in areas and 8 m in dungeons (D75). The 3rd warp lantern on Tide Cave's Sea-Gate Landing is a free fast-travel beacon, not an eighth shrine (D121).
- **Decided, not built:** each restored shrine visibly warms Haru's Landing (D102).
- **Decided:** shrines glow with warm pools of light, as lanterns do, against the permanent dusk.

### Respawn and death

- **Decided:** field monsters return about 60 seconds after the last of their pack dies (D52); shrines stay enemy-free.
- **Decided:** when the hero dies, he loses 5% of the current level's EXP bar (D86), never de-levels, and resumes at the last shrine with everything else kept.
- **Built (to change):** the POC restarts the fight in place when the player presses Enter.

### Movement through the world

- **Decided:** no jump. **Out-of-combat overland travel speed is `3.4 m/s`**, stepping down automatically to **`2.1 m/s` in combat stance** and in the combat arena (D121; the overland speed is not built, the build moves at 2.1 m/s). Climbing happens only at marked locations (planned).
- **Decided:** the camera keeps one angle and a 9.4 m view, so levels are authored for one view: a ground mesh with a painted texture per elevation tier, low-poly props, collision and stairs. The player can zoom in to a 2.0 m view and turn the camera while holding Alt; it swings back when Alt is let go (D227).
- **Proposal:** a small top-down map render of each area feeds the minimap (see Quests, UI and settings).

## Hero and combat

Combat is the core of the game. The Ward starts unclassed on bare fists (the Fist Combo and a roll, no block, labelled *Wanderer* in the arena) and then chooses one of the **two classes**, **Guardian** or **Duelist**, at Quest 2 (D115, D116, D129), each with its own combo, dodge, skills and **Quickening** (`Shift`, D122). Every value below is a default in the tuning data and can be changed; the POC reloads it live with F6.

### Controls

| Input | Action | Status |
| --- | --- | --- |
| W A S D or arrow keys | Move, relative to the screen (W moves up the screen) | Built |
| Mouse | Hybrid aim (default): the hero faces and attacks the way WASD moves him; a skill turns him to the cursor as it is cast | Built |
| Left mouse button | Attack, the class's combo (Fist Combo, Thrust, Blade Combo) | Built |
| Right mouse button (hold) | Guard (Guardian only, Kite Shield); the shield follows the mouse and stops every boss attack including the red Bell Slam (D113) | Built |
| Space | Roll (bare fists / *Wanderer*), Step Back (Guardian) or Dash (Duelist); **cancels any skill in progress** (`Q`, `C`, `R`, Roar) if a charge is ready (D113); i-frames evade red slams (D119) | Built |
| Q, C, R | Class skills: Guardian Q (Shieldquake), C (Breakthrough), R (Guardian's Roar, D112, D113, D120); Duelist Q (**Crystal Flurry**, D109), C (Passing Cut, *2 hits, D114*), R (Blade Spiral, *2 turns D113*); bare fists none | Built |
| Shift | **Quickening**: `+30%` attack speed for `30 s`, `60 s` CD (Guardian & Duelist only; unlocks at Quest 2, resets on dungeon entry & shrine respawn, D122; rebindable) | Decided, not built |
| M | Toggle painted Region 1 island map (D121; rebindable) | Decided, not built |
| 1, 2, 3 | Combat arena only, for testing: switch to *Wanderer* (bare fists), Guardian or Duelist | Built |
| F | Interact: talk, pick up loot, climb at marked spots | Decided |
| G | Drink an HP potion; remappable | Decided |
| I | Equipment screen: weapon and shield slots; pauses the game | Decided, not built |
| Alt (hold) | Turns the camera round the hero with the mouse; doesn't free the cursor (D227) | Built |
| Esc | Pause; frees the cursor (D227); the game also pauses when the window loses focus | Built |
| Enter or F5 | Restart after the hero dies | Built, replaced by shrine respawn |
| F2 to F12 | Debug tools: F2 hitboxes, F3 arena stats panel (session-only stat edits), F4 quality, F6 reload tuning, F7 passive monster, F8 god mode, F9 respawn monster, F10 cycle the aim (hybrid, WASD only, full mouse), F11 fullscreen, F12 screenshot | Built |

Keys are bound by physical position, so they work on any keyboard layout. Key remapping, text size and high-contrast telegraphs are promised at launch. A controller is not planned.

### Classes and how the hero gets them

- **Decided:** the game has **two classes** — **Guardian** and **Duelist** (D115). The unclassed bare-fisted starting state is labelled *Wanderer* in the arena. Code and config ids keep the older words (`FISTS`, `LANCER`, `SWORDSMAN`, `knight_*`, `twin_*`, `twin_cross`).
- **Decided:** the Ward starts unclassed on bare fists: the Fist Combo and a roll, with no block, no skills and no Quickening.
- **Decided:** in story quest 2, at the ruined Pine Shore Shrine, after clearing a short cultist wave in the courtyard and trying both kits in a **free trial bout**, the Ward locks permanently for that playthrough into one of the two classes (D116, D129): **Guardian** (Guardian's Pike and Kite Shield) or **Duelist** (two matched Frostleaf Twin Blades per D111, ~0.496 m each, no shield, D118), unlocks **Quickening** (`Shift`, D122) and the full kit including Guardian's Roar (`R`, D120), and, in the proposed D116 opening, binds a quiet fallen-warrior ghost. The weapon grows through Tide Cave and fully awakens mid-fight against the Bell Warden at `45% HP` to Tier 2 (D117, D130). This replaces the single sword at quest 2 and Shiori's generic shield at Tide Cave (D82, D100).
- **Decided:** each class uses the kit built in the game, described under Block, Dodge and Class skills.
- **Decided:** the combat arena lets you switch class at any time with 1, 2 and 3, for testing.
- **Decided:** weapons show and work only while equipped; with no weapon the hero fights with fists and none appears anywhere, not even on his back (D91).
- **Decided:** fists are a three-punch combo at 0.7×, 0.85× and 1.7× the weapon hit (D33).
- **Decided, not built:** Boss 3 takes the hero's weapon away for a short phase, and he fights with fists to get it back (D102, written for the sword).

### Basic attack

A combo on the left mouse button. **Decided:** every basic attack is an area attack: it hits every enemy in its arc and reach, once per swing (arc widths are tuning values, now Wanderer 90°, Guardian 70°, Duelist 150°). All of the Duelist's attacks are area attacks.

| Class | Combo | Damage in the POC |
| --- | --- | --- |
| Wanderer | Fist Combo, 3 punches: right straight, left jab, rising uppercut | 10, 12, 24 |
| Guardian | Thrust, 3 pike thrusts, 1.05 m reach | 14, 16, 30 |
| Duelist | Blade Combo, 3 cuts with the Twin Blades: right, left, both (D135) | 11, 11, 23 |

Presses are buffered for 0.25 s, the next hit can chain during a swing, and attacks can be cancelled into movement (D36, D37). **Built (D113):** for Guardian and Duelist, a non-final swing also keeps its combo step for **`0.8 s`** (`combo_resume_window`) after it ends, so pausing briefly between swings resumes the chain instead of resetting to Hit 1. Damage: a whole number is rolled between the low and high weapon hit, then the combo or skill multiplier and the crit apply (D48). **Open:** the multiples of the weapon hit for the Guardian's and the Duelist's combos and skills. The sword's 1×, 1.2× and 2.4× (D33) were set for the old single hero.

**Decided:** hit timings and hitboxes are measured from the animation clips and stored in `config/assets.cfg`.

Critical hits happen 3% of the time for 1.25× damage, for the hero and for monsters; the hero's crits show as larger gold numbers, and a monster's crit on the hero shows in amber. Physical Defense (1 for everyone, +4 while a shield is equipped, so the Guardian) is taken off each hit after the crit, and a hit never deals less than 1; a blocked hit takes that whole amount from the guard meter instead of HP (D90). The POC uses fixed damage and must change to weapon-hit multiples.

### Block

- **Decided:** only the Guardian can block. The Wanderer and the Duelist have no block and no guard meter.
- **Decided, built:** the right mouse button raises the **Kite Shield** (its model is still the round buckler; Astra 12 is not applied yet) and covers a fixed 120° arc in front, 60° on each side (D84). The hero stays planted while blocking and is not knocked back; the shield turns after the mouse cursor (720°/s), in every aim mode, and thrusts thrown from the guard go the same way.
- **Decided (D109):** blocking a hit does **not** ready fast Shieldquake; raising Guard clears any armed fast-Q window. Fast Q (`F5`) triggers only after the last combo hit or after **C**.
- **Decided, built:** blocking needs a shield in the shield slot; without one the button does nothing and the guard meter bar is hidden (D103).
- **Decided, built:** the guard meter. A blocked hit takes its full damage (after crit and Defense) from the meter, and HP takes nothing. The meter equals max HP (a tuning multiplier, 1.0 now, lets shield tiers raise it later). It starts refilling 2 s after the hero stops blocking and is full about 4 s later.
- **Decided, built:** emptying the meter breaks the guard: a 0.5 s stagger in which the hero cannot act, and no blocking again until the meter is back to 30%. While the meter is empty, hits go to HP.
- **Decided, built (D113):** the Guardian's raised shield stops **every** boss attack, **the red Crimson Bell Slam included** (replaces the unblockable slam of Boss 1; damage comes off the guard meter as usual). The red slam stays dashed red and still lands through post-hit invulnerability, so a hero without a raised shield must evade it with the **Space** move (Roll, Step Back, or Dash i-frames).
- A blocked hit pops a small "Blocked"; a broken guard pops "Guard Break!".
- **Decided, built:** there is no perfect block, slow motion or block counter.

### Dodge

**Decided, built:** Space dodges. It runs on charges; there is no stamina.

| Class | Dodge | Invulnerable | Recharge |
| --- | --- | --- | --- |
| Wanderer | Roll, 1.5 m in 0.40 s | The whole roll | 1 charge, 4.5 s |
| Guardian | Step Back, about 1.42 m | The whole step (`0.48 s`) | 1 charge, **`4.0 s`** *(D113; was 1.5 s)* |
| Duelist | Dash, 1.5 m in 0.40 s | The whole dash | 2 charges, one back every **`4.5 s`** *(D113; was 2.25 s)* |

**Built (D113):** pressing **Space cancels any skill in progress** (`Q`, `C`, `R`, Guardian's Roar) into Roll, Dash, or Step Back if a charge is ready (a cooldown already started stays spent). Once started, a Roll, Dash or Step Back cannot be interrupted, passes through monsters (solid terrain still stops it), and its **invulnerability frames evade red attacks** such as the Bell Warden's Crimson Bell Slam (D119). Post-hit i-frames do not protect against red or unblockable hits.

### Resources

| Resource | Level 1 value | Rule |
| --- | --- | --- |
| HP | 50 | Grows 8 per level to 122 at level 10; shields and armour add more |
| Guard meter | 1× max HP | Refills fully in 4 s, starting 2 s after the block is lowered |
| Potions | HP only, 15 s shared cooldown | Small, medium and large heal 30%, 40% and 50% of max HP, half at once and half over 5 s (D225); bought or dropped; shrines do not refill them; a stack holds 100 |

There is no mana: cooldowns are the only cost of a skill (D223). The POC uses 100 HP, which must change to the value above. Core stats planned for later formulas: Attack Power, Magic Power, Crit Rate (3%), Crit Damage (1.25×), Defense (starts at 1), Magic Defense and Regeneration Rate. Movement speed stays fixed.

### Targeting

Aim is hybrid by default: WASD faces the hero and aims basic attacks, and skills go to the cursor on the floor plane (the Guardian's raised guard also follows the cursor). F10 cycles hybrid, WASD only and full mouse aim. Aim assist keeps a 25° cone; there is no lock-on. **Built.**

### Status effects

| Effect | Rule |
| --- | --- |
| Slow | 40% for 3 s |
| Stun | 1.5 s |
| Burn | 3% of the target's max HP per second for 4 s; the healer cleanses it |

Three icons and three timers appear on the hero and on monsters. Applying an effect again refreshes it without stacking. **Decided, built (D113):** **nothing the player does staggers a boss** (replaces Bell Warden's D55 `0.3 s` short stagger); bosses still take half-strength slow (`slow_resist = 0.5`, D55). **Status HUD icons decided, not built.**

### Feel

Hits freeze the game for 50 to 90 ms, shake the camera, flash the target white and throw sparks and a damage number. Finishers and crits add a camera zoom punch. A monster's death pauses nothing and dissolves the body into violet motes; only the hero's own death slows time. Slash trails, sparks, rings and damage numbers use red and violet; crits are gold. **Built.**

## Class skills

Skills belong to the two classes (Guardian and Duelist); there is no skill tree. Skill points, one per level after the first and one per first clear of a boss, only raise the numbers of a skill (D226). The bare-fisted start (*Wanderer*) has none. A skill on cooldown does nothing. **Built (D109, D113):** the Guardian's Q **always plays at `1.0×` speed**; the Duelist's does so only with the fast entry below, and at **`0.6×`** (`cross_slow`) otherwise (D135). Pressing Q **only** within **`0.8 s`** (`q_fast_entry_window`, D113; was `0.35 s`) after the **last combo hit** (Guardian Thrust 3 / Duelist Blade Combo Hit 3) or right after **C** (Breakthrough / Passing Cut) skips preparation and starts at clip frame **`F5`**. Raising Guard or blocking a hit does **not** arm fast Q. **Built (D113):** casting **`R`** (Guardian's Roar or Blade Spiral) within that same **`0.8 s`** window after `C` or the last combo hit cuts its cooldown in half (**`4 s`** instead of **`8 s`**; R never speeds up or skips frames). **Built (D113):** pressing **Space cancels any skill in progress** (`Q`, `C`, `R`, Guardian's Roar) into the class dodge if a charge is ready. **Built (D109):** Duelist's Hit 3 landing halves Crystal Flurry's cooldown (running or next cast). **Quickening** (`Shift`, `+30%` attack speed, `30 s` active / `60 s` CD, Guardian & Duelist only) **unlocks at Quest 2** and **resets cooldown & active timer on dungeon entry and shrine respawn** (D122; not built). Values are the POC's and are tuning values.

| Class | Key | Skill | Damage in the POC | Cooldown | What it does |
| --- | --- | --- | --- | --- | --- |
| Guardian | Q | Shieldquake | 28 | 5 s | Short leap that slams the Kite Shield rim down: hits everything within 1.85 m and stuns non-bosses for 1.5 s. No block needed; fast `F5` entry within `0.8 s` after Thrust 3 or C only (D109, D113) |
| Guardian | C | Breakthrough | 9, 10, 13 | 5 s | Runs up to 3.6 m until he reaches an enemy, then makes three quick thrusts. With none, thrusts at the end point; arms the `0.8 s` fast-Q / short-R window |
| Guardian | R | Guardian's Roar | None (D228) | **`8 s`** *(`4 s` in `0.8 s` combo window, D113)* | Plain taunt (D112): `1.0 s` cast (plant `F17`, shout at **`0.5 s` / `F30`**), larger shockwave, `6.0 m` `360°` AoE, no damage and no flinch (D228), `6.0 s` forced taunt + `+120` threat, turns every enemy in range to face the hero (D113), except one already winding up or attacking (D114). Unlocks at Quest 2 (D120) |
| Duelist | Q | **Crystal Flurry** (`twin_cross`) | `10 × 2.5` raw + `12.0` fan (`26.0` net vs DEF 1) | 4 s | Planted 10 rapid alternating cuts (`1.42 m` / `96°`, no stagger/push) + F56 crystal fan (`1.85 m` / `120°`, brief hit-stop/shake/push). Fast `F5` entry (`1.0 s` cast) within `0.8 s` after Hit 3 or C only (D109, D113), otherwise a slow `1.8 s` cast (D135); Hit 3 halves CD |
| Duelist | C | Passing Cut | **`10 + 14`** (two strikes, D114) | 3 s | Runs up to 3.6 m, then cuts through everyone in front and arms the `0.8 s` fast-Q / short-R window (two strikes on `twin_impact` frames `5` and `13` after the stop, push and stagger on the second hit, fast Q armed after it; D114, Astra pack 34). The first strike marks the nearest enemy it hits for 8 s: everyone's hits on it ignore 10% of its defense, 5% on a boss (D228) |
| Duelist | R | Blade Spiral | `24.2` × 2 turns (`2.20×` Hit 1 per turn) | **`8 s`** *(`4 s` in `0.8 s` combo window, D113)* | **`1.86 m`** radius (+20%), **two full turns**, hitting each enemy in range **twice** (D113); the push comes with the second turn (D114, Astra pack 34) |
| Both | Shift | **Quickening** | — | 60 s | `+30%` attack speed for `30 s` (cooldown from activation; resets on dungeon entry & shrine respawn); unlocks at Quest 2 (D122; not built) |

Shieldquake, Breakthrough, Guardian's Roar and Passing Cut cannot be interrupted or staggered by enemy hits (though the hero still takes damage); **any** skill (`Q`, `C`, `R`, Roar) can be cancelled by the player pressing **Space** when a dodge charge is ready (D113).

**Decided (Dec 21, OQ-1 / D120, D122):** Guardian's Roar (`R`) and Quickening (`Shift`) unlock at **Quest 2** with the full kit; later levels add small passive bonuses besides HP and weapon hit *(exact per-level passive values still open)*. The old list of seven skills (Crescent, Dash, Whirlwind spin, Shield Counter, Ground slam, Aggro Call, Burst; D57, D83) no longer applies. Level 7 unlocks tier 3 gear and level 10 is the cap.

- **Decided:** no runes in chapter 1; their rules are designed later (D57).

## Monsters, bosses and the healer companion

### Monster behaviour

Monsters are masked cultists. The built melee cultist idles until the hero is within 7 m, pauses 0.45 s, chases at 2.1 m/s, **pushes apart from nearby monsters and fans out to ring the hero (D113)**, stops in range and winds up for **`0.8 s`** *(D113; was 0.7 s)* while a violet sector fills on the floor. The swipe lunges 1.1 m and reaches 1.2 m in all (D39). It then recovers for 0.75 s, which is the player's punish window, and waits 0.5 s more before the next attack. After any hit the hero is invulnerable for 0.8 s, so there is no stun-lock. A monster can be staggered (at most once per 0.6 s; finishers always do), cannot be hurt for 1 s after spawning, is pushed back a little when its swipe is blocked, and dissolves into violet motes on death (D38, D40, D41). It respawns about 60 s after its pack is cleared.

| Role | Status | Behaviour |
| --- | --- | --- |
| Melee swiper | Built | As above |
| Ranged caster | Decided, not built | 80% of the melee HP; fires a violet bolt (about 80% of its tier's swipe damage) that can be blocked (D50) |
| Summoner or buffer | Decided, not built | Calls "Bound Shades" with 40% of its tier's HP, two alive at a time and four per life; they give no EXP or drops (D50) |
| Elite | Decided, off until the must-haves ship | Leads a marked pack: 2× HP, 1.3× damage, 3× EXP, a sure coin drop; only finishers and skills stagger it (D58) |

Monsters come in packs of 3 to 6. Monsters push apart (`0.3 m` gap) and ring the hero rather than stacking on one spot (D113). Two attack tokens per pack (one for a pack of 3) let only some strike at once, held from wind-up to the end of recovery, including a pack pulled by **Guardian's Roar** (D120); one swing freezes the game for at most 0.09 s (D52). A performance check with 6 enemies on Low and Medium is required before packs ship. All casters, summoners and bosses share one masked rig family, recoloured per role. Monster HP is rolled once per spawn and damage per hit (D51).

### Monster tiers

| Tier | Area | Monster level | HP | Swipe damage | Kill EXP | Coins (60% drop) |
| --- | --- | --- | --- | --- | --- | --- |
| A | 1 | 2 | 25 to 35 | 3 to 5 | 2 | 2 |
| B | 2 | 5 | 50 to 70 | 6 to 9 | 4 | 4 |
| C | 3 | 8 | 100 to 140 | 10 to 14 | 6 | 7 |

The POC cultist has 160 HP and hits for 14, and must be retuned to tier A. A tier A monster falls to one or two combos at level 1; a tier C monster takes about 6 hits at level 10. Each monster's EXP sits in a per-monster table in the data; open-world monsters have no difficulty setting, while Tide Cave offers **Easy / Medium / Hard** (D123, D131, D225; built).

### Bosses

Each dungeon ends in a tall masked cult figure: the Bell Warden (Tide Cave), the Lantern Abbot (Sunken Temple) and the Many-Masked (Blank Sanctum), the last two recolours of the Warden with new masks and props (D13, D27, D29). Telegraph colours carry the rules: violet sectors/corridors/rings are blockable, and the red ground-slam shockwave (dashed high-contrast red) ignores post-hit invulnerability. **Built (D113):** the **Guardian's raised Kite Shield stops every boss attack, the red Crimson Bell Slam included** (draining the guard meter; replaces the unblockable slam of Boss 1), while non-blockers (or an unguarded Guardian) must evade with **Space** (Roll, Dash, and Step Back i-frames evade it; post-hit i-frames do not, D119). **Nothing the player does staggers a boss** (`D55` half-strength slow stands, D113). For **Boss 1 (Bell Warden, `2.40 m`, capsule `0.58 × 2.40 m`, hurtbox `0.46 m`, `16 × 16 m` square arena [PR #63; was `15.16 m` in PR #61], D119, D128)**: the red **Crimson Bell Slam** ring is **`4.42 m`** radius (no Burn; escaping on foot from melee is impossible), winding up **`1.30 s`** (`10 s` P1 / `8 s` P2 CD); all five boss moves wind up **`+0.1 s` longer** since D113 (Claw Sweep **`0.90 s`**, Twin Toll Reap **`0.95 s`**, Sea-Gate Lunge **`1.00 s`**, Crimson Bell Slam **`1.30 s`**, Echoing Toll **`1.05 s`**; Claw Sweep recovers `0.90 s`). *(Bosses 2–3 keep D53–D54 `3.5 m` baseline until designed.)* **Clear bonus EXP pays on the first clear only; repeat clears (Easy and Hard) pay monster kill EXP and boss coins only (`120` Easy / `180` Hard every clear, D123, D126).** *(Easy / Hard, coins and clear EXP are not built.)*

| Boss | Recommended level | HP | Swipe damage | Red slam | First-clear EXP | Coins (Easy / Medium / Hard) |
| --- | --- | --- | --- | --- | --- | --- |
| Bell Warden (`2.40 m`, `16 × 16 m` arena, PR #63) | 4 | `4,200` *(Medium `1.3×`, Hard `1.6×`; D224, D225)* | 8 to 12 | 22 (`4.42 m`, no Burn, blockable D113) | 975 *(repeat: kill EXP only)* | 120 / 150 / 180 every clear *(+50 first Medium, +100 first Hard)* |
| Lantern Abbot | 7 | 8,000 | 11 to 16 | 30 | 1,300 | 220 |
| Many-Masked, final | 9 | 11,000 | 13 to 19 | 34 | 1,550 | 400 |

Boss HP is sized for a fight of about 2.5 to 4 minutes, assuming the hero attacks 45% of the time and uses skills. Gear and the healer shorten it, so play-testing sets the final values, and D86 asks for boss HP to be re-checked. The red slam takes about 30% of the hero's HP at the recommended level. Dungeon monsters give their normal kill EXP; the clear EXP is paid on the boss's death.

**Decided (D97, D117, D119):** the Bell Warden (`2.40 m`, unarmed clawed gauntlets — no hand-held bell prop) was the Tide Cave keeper beside Shiori, who says one line after the fight (D97). At **`45% HP`**, the Ward's inherited class weapon **awakens mid-fight** to Tier 2 (`+15%` flat POC damage multiplier, locking in on victory, D117, D130). Boss 3 takes the hero's awakened class weapon(s) for a short bare-fists phase, and braziers are a later set piece for Boss 2 (D102).

### Healer companion

| Property | Rule |
| --- | --- |
| Identity | Shiori, a shrine maiden spirit bound to the Tide Cave shrine. She is already dead, which is why she cannot die (D23) |
| Where | Only in dungeon 1; she appears when the hero enters. The hub, the areas and dungeons 2 and 3 are solo |
| Behaviour | **Built (D112):** **untouchable** — enemies never target or hit her; no Spirit bar, no 0-Spirit fade or Reform, no attacker cap, no flinch/evade, no hit barks, no Spirit Knit self-heal (replaces targetable/Spirit part of D110). Follows calmly `2.0–3.0 m` behind the hero (`2.2–3.4 m` in combat), never backs away from him, slides along walls and never sticks at the arena edge (`follow-fix.md`). Uses Astra pack 33 heal leaves and off-screen speech line |
| Healing | 8% of the hero's max HP every 4.5 s while he is below 70% HP, plus a 30% heal at `≤ 35%` HP on a 25 s cooldown (D224); she also cleanses Burn (`6 s` CD, D120) |
| Design role | Potions heal 30 to 50% of max HP, but only every 15 s and half of it over 5 s (D225), so the healer stays needed |

No other companion ships in chapter 1. Chapter 2 adds a shrine-guardian tank in a dungeon first, then a damage dealer (D68). Companion roles are data, not code, and a real player replaces an AI companion by becoming the command source for the same role (D69).

## Progression

The first island has a level cap of 10 and takes 8 to 9 hours. Levels come from quests and dungeons; kills give little, so grinding is the slowest way to level. Numbers are small on purpose and every level takes a little longer than the last. All figures are a first model checked by running the arithmetic; they are tuning values, not final. Levelling is automatic: a level raises HP and the weapon hit, unlocks gear and gives a skill point (D226), with no stat points.

### Where EXP comes from

| Source | Share | Total EXP | Count | EXP each |
| --- | --- | --- | --- | --- |
| Monster kills | 17% | 3,020 | 700 kills (180, 230 and 290 by area) | 2, 4 and 6 by area |
| Story quests | 35% | 6,300 | 15 | 345 rising to 495 |
| Side quests | 26% | 4,620 | 24 | 155 rising to 230 |
| Dungeon clears | 22% | 3,825 | 3 | 975, 1,300 and 1,550 |
| Total | 100% | 17,765 |  | The level bars need 15,260; the extra 2,505 is margin for deaths and skipped content (D86) |

A dungeon is the densest content: about 22 minutes pay 975 to 1,550 EXP, about 1.7 to 2 times the questing rate, and it holds the boss. A player who skips every side quest still reaches level 9 from story, dungeons and kills (13,145), so the story never forces side content; level 10 needs some of it. A player who does everything passes level 10 in Area 3, before the last boss. The first dungeon's clear lifts the hero to level 5 and the second's to level 8.

### Level table

| Level | EXP to next | Total EXP | HP | Weapon hit | Reached after (min) |
| --- | --- | --- | --- | --- | --- |
| 1 | 800 | 0 | 50 | 3 to 7 | 0 |
| 2 | 940 | 800 | 58 | 4 to 8 | 30 |
| 3 | 1,110 | 1,740 | 66 | 4 to 9 | 66 |
| 4 | 1,310 | 2,850 | 74 | 5 to 10 | 108 |
| 5 | 1,550 | 4,160 | 82 | 5 to 11 | 157 |
| 6 | 1,830 | 5,710 | 90 | 6 to 12 | 204 |
| 7 | 2,160 | 7,540 | 98 | 7 to 13 | 261 |
| 8 | 2,550 | 9,700 | 106 | 7 to 14 | 324 |
| 9 | 3,010 | 12,250 | 114 | 8 to 14 | 388 |
| 10 | cap | 15,260 | 122 | 8 to 16 | 463 |

Formulas for the data file: EXP to next = 800 × 1.18^(level − 1), rounded to the nearest 10; HP = 50 + 8 × (level − 1); weapon hit low = 3 + 0.55 × (level − 1) and high = 7 + 0.9 × (level − 1), both rounded for display, except level 7, which is 7 to 13 (D86), and levels 8, 9 and 10, which are 7 to 14, 8 to 14 and 8 to 16 (D224). Quest EXP rises evenly from the first to the last quest of its kind, rounded to 5. The time column is minutes of play for a player who does all the content in order without dying (worked out before the latest quest values, so it can be a few minutes off). A level takes about 30 minutes at the start and about 75 at the end.

### Content plan

| Area | Levels | Story steps | Side requests | Dungeon | Monsters | Minutes |
| --- | --- | --- | --- | --- | --- | --- |
| 1: shore | 1 to 4, level 5 at the dungeon clear | 5 | 8 | Dungeon 1 with the healer, recommended level 4 | Tier A | 156 |
| 2 | 5 to 7, level 8 at the dungeon clear | 5 | 8 | Dungeon 2, recommended level 7 | Tier B | 156 |
| 3 | 8 to 10 | 5 | 8 | Dungeon 3 and the final boss, recommended level 9 | Tier C | 156 |

The plan counts 11 minutes per story step, 8 per side request, 22 per dungeon and 15 per area for the hub, shops and walking: 468 minutes, or 7.8 hours. Deaths, shopping, exploring and retries add 10 to 20%, so a typical player needs 8 to 9.5 hours. A route without side quests takes about 5 hours and ends at level 9. Area 1 alone (about 2.6 hours) is the natural vertical slice to build first.

### Anti-grind rules

- A monster gives full EXP while the hero is at most 2 levels above its level, half at 3 to 4 levels above, and a tenth from 5 levels above. Monster levels are 2, 5 and 8 in areas 1, 2 and 3.
- Respawn takes about 60 seconds, so one spot cannot be farmed continuously.
- Quests and **dungeon first-clear bonus EXP** (plus story EXP) pay **once**, and their EXP does not depend on the hero's level. **Repeat dungeon clears pay monster kill EXP (× difficulty EXP mult) and boss coins only (`120` Easy / `150` Medium / `180` Hard every clear, D123, D126, D225).**
- There is no rested EXP and no EXP booster in chapter 1.
- Death costs 5% of the current level's bar, **rounded half-up** (40 EXP at level 1, **66** at level 4, 151 at level 9) and never de-levels (D86, D125).

At 5 kills a minute, which is fast for packs of 3 to 6, grinding gives about 10, 20 and 30 EXP a minute in areas 1, 2 and 3, while questing gives about 27, 31 and 35 (each area's story and side quest EXP over its 119 quest minutes). Since D86 doubled kill EXP, grinding runs at roughly 37 to 86% of the questing rate before the level-gap penalty, so it is much less of a poor choice in Area 3 than before.

## Items and economy

Nothing in this section is built yet. All prices and bonuses are first-model tuning values.

### Gear and fashion

- **Decided (D5, D61, D130):** 10 stat slots: weapon, shield/offhand, helmet, chest, gloves, boots, necklace, two rings and a charm. Chapter 1 fills six for both classes: weapon, offhand (**Kite Shield** for Guardian / **buyable offhand charm** for Duelist, giving 6-slot parity, D130), helmet, chest, boots and one ring, with one item per slot per tier, 18 in all. Gloves, necklace, the second ring and the remaining charm slot stay empty. Only the weapon and shield change the hero's model (the weapon and shield sockets). Tier names are Driftwood, Cedar and Shrine-Iron; bags are the Ferry Satchel, Cedar Pack and Keeper's Trunk (D62).
- **Decided:** a separate cosmetic layer of fashion wearables with no stats, visible on the model: outfit, hat, cape, shoes and weapon skin. Chapter 1 ships four: a cape (a side quest in Area 1), a hat (one in Area 2), an outfit (Dungeon 2 boss) and a weapon skin (Dungeon 3 boss), never from random drops (D7, D59, D60).
- **Decided:** five rarity tiers named for leaf seasons: Blank (white), Verdant (green), Amber (orange), Crimson (red) and Gilded (gold, tied to Kintsugi). Rarity sets the item colour, the tooltip frame and the number of affixes (Blank 0, Verdant 1, Amber 2, Crimson 3); it does not multiply base stats.
- The equipment screen shows tooltips and compares an item with the one worn.

### Gear tiers and prices

| Item | Price in coins | Unlocks at level | Bonus |
| --- | --- | --- | --- |
| Small, medium, large HP potion | 4, 10, 20 | 1 | Heals 30%, 40%, 50% of max HP |
| Tier 1 weapon, shield, other slot | 60, 40, 25 | 1 | Weapon hit +1 to +2; shield and armour +1 max HP |
| Tier 2 weapon, shield, other slot | 200, 130, 80 | 4 | Weapon hit +2 to +4; shield and armour +3 max HP |
| Tier 3 weapon, shield, other slot | 600, 400, 250 | 7 | Weapon hit +3 to +6; shield and armour +5 max HP |
| Bag upgrades | 75, 150, 300 | 1 | +3 inventory slots each |

"Other slot" covers the armour and jewellery slots (helmet, chest, boots and one ring in chapter 1). A tier 1 set for the six slots costs 200 coins, and a tier 2 weapon and shield together cost 330. The hero earns about 4,600 coins in the chapter (about 650 in area 1, 1,360 in area 2 and 2,610 in area 3). The gear for those six slots across all three tiers, plus the three bags, costs 3,375. **Decided:** prices stay as they are; potions, Checkpoint Scrolls and mending take up the rest (three mends on a tier 3 weapon alone cost 1,050), so the hero still has to choose. Play-testing may retune this.

### Coins and the merchant

- **Decided:** monsters drop coins, 60% of the time, by tier (2, 4 and 7 coins); quests and boss chests also pay coins. Coins are collected by walking over them (D88).
- **Decided:** there is one coin unit, named coins.
- **Decided (D26, D64, D66, D130):** one merchant, Old Haru at the hub, buys junk and sells potions, gear, Duelist offhand charms and bags (**hybrid shop**, D130). Gear and potions sell for 25%, and a Checkpoint Scroll costs 15 coins. He offers no class weapon or shield before the class choice, and no drop or chest gives one early; the story awakens the inherited weapon to **Tier 2 at Boss 1**, and **Old Haru sells Tier 3 reforging for `600–1,000` coins** (D117, D130).
- **Decided:** Area 1 quests give free armour for only two slots, so the shop matters (D88).
- **Decided:** coin sinks in chapter 1 are merchant gear and potions, bag upgrades, Checkpoint Scrolls and Kintsugi mending and upgrades.

### Potions

HP potions only. They stack to 100 and heal a share of max HP: small 30%, medium 40%, large 50%, half at once and half over 5 s (D225). They are bought or dropped and shrines do not refill them. A 15 s cooldown is shared by all tiers, and G is the default key. A small potion drops 8% of the time from any kill, a medium one 4% from tier B and C monsters, and a large one only from dungeon chests and bosses. There are no MP potions, as there is no mana (D223).

### Inventory

**Decided:** one shared inventory of 20 slots; each bag bought from the merchant adds 3, for 29 with all three bags. Equipped items, quest items and Leaves take no bag slots, and potions stack to 100 per slot. Loot is random, from a drop table per monster with a percentage per item, kept in a loot database. The player picks items up with F. Crafting needs no materials, so a materials category is not needed.

### Crafting: Kintsugi mending

**Decided (D87, D130):** Kintsugi mending is the only crafting, with no gathering, no recipes and no materials system. At a shrine, worn gear is mended with coins: once for a tier 1 item, twice for tier 2 and three times for tier 3; **Kintsugi mends carry forward across weapon awakening/reforging (`1 → 2 → 3` slots, D130)**. Each mend adds one random affix and costs 25%, 50% and then 100% of the item's buy price; any mended item becomes Gilded. The affix pool is +2 max HP, +1 weapon hit high, +3% crit rate, +2 HP per potion and +10% guard meter refill; weapon affixes roll only on the weapon and shield affixes only on the shield.

**Decided, not designed:** the third mend also gives a small passive, so only tier 3 gear gets one (D102).

## Quests, UI and settings

### Quests

- **Decided:** chapter 1 has 15 story steps and 24 side requests, spread evenly over the three areas (5 and 8 each). Old Haru gives the first quests. Quests and dungeon clears pay EXP, coins and sometimes items, once.
- **Decided:** a small quest log and NPC dialogue; no daily or timed tasks.
- **Decided:** side requests are hand-made and tied to the lore, in a few types (kill, deliver, explore, puzzle), with no filler kill counts. All 24 ship; cutting to 16 is the fallback if the content cost forces it, with each quest's EXP rising to keep the same total (D30, D101). Quest EXP rises evenly, rounded to 5 (D32).
- **Decided, not built:** a Leaf archive and a bestiary reward knowledge and access (script characters, secret paths, drop-table info) and never flat stats (D31). The quest log and these share the look of Haru's ledger (D102).

### Screens and HUD

| Element | Status | Notes |
| --- | --- | --- |
| HP bar, portrait, dodge pip, combo counter | Built | Drawn from code |
| Skill cooldowns (Q, C, R) | Built | Icons in the skill bar; there is no MP bar (D223) |
| Guard meter bar | Built | A thin bar under the HP bar; amber with a 30% mark while broken |
| Potion cooldown timer and status icons (slow, stun, burn) | Decided, not built | One timer, three icons |
| Minimap / compass & `M` map | Decided, not built (D121) | Top-right corner compass plus a **painted island map toggled on `M`** (replaces D71) showing landmarks, warp lanterns, dungeon NPCs and player position |
| Quest log | Decided, not built | Story steps and side requests |
| Dialogue box | Decided, not built | Text, portraits and short blips; portraits for the Ward, Old Haru and Shiori. Lost words show blank (D99) |
| Inventory, equipment and compare screen | Decided, not built | There is no equipment screen for now. Planned: a screen (I) for the weapon and shield slots, tooltips, rarity frames, the rest of the 10 stat slots, the fashion layer |
| Merchant screen | Decided, not built | Buy, sell junk, bag upgrades, Checkpoint Scrolls |
| Settings menu | Decided, not built | See below |


### Settings and accessibility

- **Built (D227):** key remapping on the Controls page, including the potion key G.
- **Decided:** text size (100, 125, 150%) and high-contrast telegraphs (solid violet and dashed red outlines) (D73).
- Screen shake and flash sliders are not promised, although the tuning values exist.
- Open-world monsters have no difficulty setting. **Tide Cave offers Easy (`1.0×`), Medium (`1.3×` HP, `1.17×` dmg, `1.25×` EXP, boss coins `150`; D225) and Hard (`1.6×` HP, `1.35×` dmg, `1.5×` EXP, `1.5×` boss coins `180` every clear; Medium and Hard unlock after clearing Easy once; unlimited re-entry; repeat clears pay kill EXP + boss coins only; Dungeons 2 and 3 decided after play-testing) (D123, D126, D131).** Monster EXP and tuning live in the data.
- Quality has two levels: Low (no outline, no MSAA, 0.75 render scale) and Medium. Low is the default on integrated graphics and Medium when a known dedicated GPU is found, chosen once and saved (D73, D74).
- Audio buses: master 0 dB, effects -4, music -6 (D75).
- Saving is automatic and continuous; the game resumes at the last shrine.

## Look, camera, audio and technical limits

### Look

- **Decided:** hand-painted 2.5D that feels like a painting come alive: low-poly 3D chibi characters with painted textures, toon shading with 2 to 3 light bands, a rim light and an inverted-hull outline (Medium quality only), seen through one fixed orthographic camera. The reference is Lunarium; gameplay and feel also draw on Tera, MapleStory and Sea of Stars.
- **Decided:** permanent dusk with warm pools of light at shrines and lanterns, one lighting setup to paint and tune: one warm directional light from the upper left, blob shadows and a cool shade tint. Mist drifts across the island.
- **Decided:** the palette comes from the characters: silver hair, amber eyes, a crimson scarf, and an ivory surcoat with indigo and tan for the hero, who must stand apart from the cultists (D85); a red-trimmed dark cloak and white skull mask on the cultist; red and violet effects.
- **Built, to change:** the current floor is pale sandstone on a lavender gradient, too bright for the tone. The dark pass moves it to dusk colours, with warm light only on the hero's side, and adds a painted floor texture and backdrop.
- Effects use red and violet for slash trails, sparks, rings and damage numbers; crits are gold; telegraphs are a violet sector on the floor, and red for the boss's ground slam ring.

### Camera and scale

| Item | Value |
| --- | --- |
| Camera | One orthographic camera, pitch -30°, yaw 45°, view height 9.4 m, zooming in to 2.0 m; holding Alt turns it, and it swings back (D227). The floor reads as a 2:1 diamond (diamond isometric) |
| Resolution | 1920×1080 base, canvas\_items stretch, aspect keep, default window 1600×900; the 3D image never renders taller than 1080 |
| Scale | Hero 1.2 m (about 10.9% of screen height, about 118 px at 1080p), monster 1.15 m, 1 m tile grid |
| Readability | Walkable floors stay clean and low-noise so silhouettes and telegraphs read clearly |
| Budgets | Under 150 draw calls and 150k triangles; hero about 12k triangles, monster about 8k, boss 10 to 12k (Bell Warden `2.40 m`, D119), Shiori 8 to 10k, Old Haru about 8k, props about 2k (D78); see `docs/PERF_BUDGET.md` |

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

Everything not listed here is decided or marked as a proposal above. Most are proposals from the quest rework (its OD numbers) awaiting Lior.

### Story and quests

- [ ] How much does chapter 1 reveal about who the aunt was? (OD-2)
- [ ] Does Shiori appear at the later shrines after Tide Cave? (OD-6)
- [ ] Do shrines, boards and landmarks give quests, besides people? (OD-5)
- [ ] How far do the display renames go beyond "the Ward"? (OD-7)

### Items and combat

- [ ] What replaces the armour rewards of two Area 1 side quests? (OD-3, D67)
- [x] **Decided (Dec 21, OQ-1 / OQ-8, D120, D122):** Guardian's Roar (`R`, replaced Aggro Call) and Quickening (`Shift`) unlock at **Quest 2** with the full kit; later levels add small passive bonuses (exact per-level passive values still TBD).
- [ ] What does Shiori give at the Tide Cave shrine, now that the shield comes with the Guardian?
- [x] **Decided (Dec 21, OQ-12, D130):** hybrid weapon shop — story awakens the class weapon to Tier 2 at Boss 1, Old Haru sells Tier 3 reforging for `600–1,000` coins, the Duelist gets a buyable offhand charm for 6-slot parity, and Kintsugi mends carry forward (`1 → 2 → 3` slots).
- [ ] Damage multiples of the weapon hit for the Guardian and the Duelist.
- [x] **Decided (Dec 21, OQ-11, D129):** at Quest 2, the Ward gets a free trial bout of both kits (Guardian and Duelist), then the chosen class locks permanently for that playthrough.
- [x] **Decided (Dec 20–21, D110, OQ-9 / D120):** all Tide Cave Cinder Casters in Rooms 3–5 inflict Burn (`3%/s` for `4 s`; Shiori cleanses it).
- [ ] What each third-mend Gilded passive does.

### Production

- [ ] Clear the title Hakuyō (trademark, domain, Steam name) before any public page (D76). A web check found no game under that name; Hakuoki is a similar-sounding franchise.
- [ ] A cheaper outline for Medium quality, only after a re-measure on mains power (D74).
