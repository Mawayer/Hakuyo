# 0. Start here

Hakuyō is a single-player chibi action RPG for Windows, set on a Japan-inspired island where it is always dusk. You wash ashore with nothing but your fists, take up the weapon of a fallen warrior, and relight the island's shrines while masked cultists walk their old circuits around you. It should feel like a painting come alive, and fighting comes before everything else.

This is the reference for the whole game. Read this page, then the chapter you need.

## The game in one minute

| | |
| --- | --- |
| Title / code name | Hakuyō, repo `Mawayer/Hakuyo`. The Godot project is the project folder |
| Genre | 2.5D action RPG, single-player, built so online play stays possible later |
| Hero | The Ward. The player names him |
| Classes | Two: **Guardian** (pike and shield) and **Duelist** (twin blades). Everyone starts bare-fisted |
| Chapter 1 | One island: a hub, 3 areas, 3 dungeons, 15 story quests, 24 side requests, 8 to 9 hours, level cap 10 |
| Tone | Eerie and grieving, with dry humour. Never grim-dark |
| Engine | Godot 4.8, GL Compatibility renderer, GDScript, mouse and keyboard only |
| The hook | You came to find out who your aunt was. Someone on this island has been ringing a bell for your boat since before you were born |
| What you can play today | The combat arena: both classes, the first boss and the healer. The Dusk Coast from the wreck to the Sea-Gate, with its people, shop and all 13 quests, in `run_story.bat` (D186 to D190) |
| What doesn't exist yet | Areas 2 and 3, the seven rooms of Tide Cave (only its last is playable), the map, mending, gathering, music. Levels, coins and saving are in (D169); so are the inventory, gear and potions (D176) |

## The six pillars

They settle every trade-off, in this order.

1. **Combat feel comes first.** Every system is judged by whether it makes fighting better.
2. **Single-player now, MMO-ready by design.** Nothing online is built, but nothing blocks it.
3. **Small numbers, slow growth.** A first hit deals 3 to 7.
4. **Quests and dungeons drive levelling,** not grinding.
5. **A darker tone with chibi proportions.**
6. **It runs on a normal PC.** The Low setting holds 60 FPS on integrated graphics.

## How to read the numbers

Every feature carries one of these labels.

| Label | Meaning |
| --- | --- |
| **Built** | In the game on `main`. You can play it, unless the text says only tests reach it |
| **Merging** | Decided and coded, on a branch that isn't merged yet |
| **Planned** | Agreed, not built yet. A number that isn't agreed reads *to be tuned*. D14 to D80 are Claude's recommendations, which Lior may overrule |
| **Proposal** | Suggested by an agent. Not approved |
| **Open** | Needs a decision |

- `D140` and similar are entries in the decision log. The newer one wins, with one exception: D1 to D13 are Lior's own and beat D14 to D80. An entry marked Proposed, such as D116, isn't settled.
- **This bible shows the newest decision as the current value.**
- `F12` means frame 12 of an animation at 60 frames per second, so 12 frames is 0.20 s. The keyboard keys F1 to F12 appear only in [chapter 8](08-camera-and-controls.md).
- **Arena values and campaign values differ.** The arena is a test bed: the hero has 100 HP and a cultist 160. The campaign starts at 50 HP against a level 1 cultist's 48. Tables say which is which.

## Chapters

| # | Chapter | Answers |
| --- | --- | --- |
| 1 | [Story and lore](01-story-and-lore.md) | What happened here, who everyone is, what may be revealed when |
| 2 | [World, map and quests](02-world-and-map.md) | Where things are, who gives what |
| 3 | [Classes and skills](03-classes-and-skills.md) | Every skill, key, combo and the combo → fast Q rule |
| 4 | [Combat systems](04-combat-systems.md) | Damage, guard, crits, i-frames, monsters, the boss |
| 5 | [Progression](05-progression.md) | Levels, weapons, drops, upgrades, money |
| 6 | [Dungeons and difficulty](06-dungeons-and-difficulty.md) | Tide Cave room by room, Easy and Hard |
| 7 | [Shiori](07-shiori.md) | The healer companion |
| 8 | [Camera and controls](08-camera-and-controls.md) | Both cameras, every key |
| 9 | [Art and design system](09-art-and-design-system.md) | Colours, UI, icons, effects, proportions |
| 10 | [Animation](10-animation.md) | How attacks should move and feel |
| 11 | [Audio](11-audio.md) | Sound identity, music plan |
| 12 | [Roadmap and team](12-roadmap.md) | Phases, what's next, who does what |
| 13 | [Open questions and conflicts](13-open-questions.md) | What nobody has decided, and where documents disagree |

## Glossary

| Term | Meaning |
| --- | --- |
| The Ward | The hero |
| Wanderer | The hero before choosing a class. A starting state, not a third class |
| Walkers | What the islanders call the cultists |
| The weather | What the islanders call the bell until Quest 3 is done: nobody talks about it |
| The toll | The Warden's bell, heard across the island. Walkers stop and bow, and the sea draws back for a moment |
| Tides | How the island counts time: one toll, one tide |
| The Bookmark | A jade leaf Shiori gives you in Tide Cave, so her words can reach you elsewhere. Waits for the seven-room cave |
| Leaf | A recovered fragment of the island's erased memories |
| Blank Years | The erased era the Leaves restore |
| The Unwritten | Internal name for the thing that eats names and memory. Never spoken in Chapter 1 |
| Shrine | Checkpoint, respawn point and mending altar. No enemies |
| Kintsugi | Mending gear with gold for bonuses. Separate from the light crafting (D161) |
| Tier A, B, C | Monster strength in areas 1, 2 and 3 |
| Tier 1, 2, 3 | Gear strength: Driftwood, Cedar, Shrine-Iron |
| Violet / red | Violet attacks are the cult's magic. Red is older, heavier corruption |
| Evade | The class's dodge: Roll, Step Back or Dash |
| i-frames | Moments when nothing can hit you |
| Hit-stop | The tiny freeze when a blow lands |
| Telegraph | The floor marking that shows where an attack will land |

## Names in the code

The code kept older words. Use the left column in anything a player or teammate reads.

| On screen | In code |
| --- | --- |
| Wanderer / Guardian / Duelist | `FISTS` / `LANCER` / `SWORDSMAN` |
| Guardian clips / Duelist clips | `knight_*` / `twin_*` |
| Shieldquake | `knight_aegis` |
| Crystal Flurry | `twin_cross` |
| Blade Spiral | `twin_spin` |
| Leaping Slash / Shield Bash | `twin_leap` / `knight_bash` |
| Q / E / R actions | `crescent` / `counter` / `skill_r` |
| Combo button, Shield Bash, Leaping Slash actions | `combo` / `shield_bash` / `leaping_slash` |

## Sources and upkeep

| Question | Look in |
| --- | --- |
| What was decided last? | `docs/DECISIONS.md` (D104 on), then `AntigravityInbox/04_decisions.md` (up to D103) |
| What is the design? | `docs/Hakuyo-game-design.md` |
| What number does the game use? | `config/tuning.tres`, `FLOW_DEFAULTS` in `scripts/actors/hero.gd`, `config/*.cfg` |
| How do agents work here? | `AGENTS.md`, `docs/WORKFLOW.md` |

**Snapshot:** Dec 24, 2026. `main` at `fedc1f0` (PR 105, decision D205). PRs 106 to 109 (D206 to D210) are open. What was agreed on Dec 24 is marked **Planned** in the chapter it belongs to; later ideas are under [Future (agreed)](12-roadmap.md), and the bugs the balance audit found are in [chapter 13](13-open-questions.md).

To update: edit the chapter, then run `python build.py` in this folder to rebuild `bible.html`. **Every PR updates the chapter it touches.** When a decision changes a number, change it in its one home chapter and remove the old value. When a branch merges, change its **Merging** labels to **Built**.

The bible describes the game; it doesn't decide anything. If it disagrees with the decision log on anything else, the log wins.
