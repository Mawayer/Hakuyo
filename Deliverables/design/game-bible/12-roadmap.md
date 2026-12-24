# 12. Roadmap and team

## Where the game is

**Region 1's story can be played from start to end** (D186 to D190), with a one-room Tide Cave. The arena has both classes, the melee cultist, a full boss and a healer. Casters, summoners, shades and elites fight on the Dusk Coast. Levels, coins and saving are in (D169), and the inventory, gear, potions and drops are in (D176). Areas 2 and 3 exist only as designs.

## What's next

| Order | Work | State |
| --- | --- | --- |
| Done | **Playtest pass, D140:** new keys, heavier Guardian, stronger Duelist finishers | Merged Dec 22 in [PR 82](https://github.com/Mawayer/Hakuyo/pull/82). Needs Lior's playtest |
| Done | **Dec 23 playtest batch:** the combo button on Space, unlocks by level, longer evades, faster Blade Combo, stronger Flurry | Merged (D171 to D173). Needs Lior's playtest |
| Done | **Skill-bar icons and combo prompts** | Merged (D141, D144) |
| Done | **The HUD in pack 38's look** | Merged (D153) |
| Done | **Skill window on `K`** | Merged (D154) |
| Done | **Quickening** on Shift | Merged (D155). Still to come: its own sound |
| Now | **World systems**, eight steps, below | Planned (D156). Steps 1 and 2 Built, and so are the chest, shop, people, quests and island |
| Done | **The revamp**, 17 pull requests, below | Built (D191 to D221) |
| Later | **Glyph-style tweaks** in the skill window: small changes per skill | Replaced by skill points, see [chapter 3](03-classes-and-skills.md) |

### Agreed on Dec 24

**Planned.** Each is described in its own chapter. The keys, combo hint, Shieldquake and split potions agreed the same day are Built (D207 to D210), and so are a game without mana (D223), the balance fixes (D224), percent potions and Medium (D225), skill points (D226), the camera, facing and Controls screen (D227), the base tiers of the role skills (D228), a HUD made of pieces (D230), and a longer Tide Cave, aimed at 18 to 21 minutes (D229).

| What | Chapter |
| --- | --- |
| Role skills, the higher tiers | [3](03-classes-and-skills.md) |
| A menu to arrange the HUD; its pieces are ready (D230) | [9](09-art-and-design-system.md) |
| Lantern procession, monster book | [2](02-world-and-map.md) |

### The revamp: combat feel, look, then world

**Built** (D191 to D198), from `Deliverables/design/revamp/plan.md`, which has each pull request's scope and test. Done one at a time, in this order.

| PRs | What they do | State |
| --- | --- | --- |
| 1 | Find and fix the stutter, free draw calls, measuring tools | Built (D199) |
| 2 | **Combat:** a strong Q, damage that grows, the Warden's health | Built (D192, D193, D200) |
| 3 | **Combat:** three hit strengths, the camera's push, a settings page | Built (D201) |
| 4 | **Combat:** Astra's effects for every skill, sparks by strength, marks on the ground | Built (D202) |
| 5 | **Combat:** an outline and a wind-up sound for each enemy, bolts that fly (D196) | Built (D203) |
| 6 | **Combat:** a fight view over the shoulder, walking eight ways (D197) | Built (D204) |
| 7 | **Combat:** the Warden's framing and sounds | Built (D205) |
| 8 to 12 | **Look:** warmer shade, a new head (**Built**, D212), HUD and talk camera (**Built**, D213), fitted gear for every set (**Built**, D214, D215) | Built |
| 13 to 17 | **World:** Tide Cave's rooms (**Built**, D216) and what each tells (**Built**, D217), the coast's sights and lamps (**Built**, D218), map and minimap (**Built**, D219), music (**Built**, D220) | Built. Five of the eight tracks the first area needs are missing |

### World systems: the build order

**Planned** (D156). Steps 1 and 2 are **Built** (D169, D170, D176 to D180), 3 to 6 and 8 in part (D186 to D190), step 7 not. One pull request per step, from Neon's plan (`Deliverables/design/world-systems/plan.md`).

| Step | What it adds |
| --- | --- |
| 1 | Levels, EXP, coins, saving, the F3 gear switch |
| 2 | Inventory, six gear slots, cosmetics, armor on the hero |
| 3 | Boss chest (Built, D189). Left: rarity bonuses, drops on the ground |
| 4 | Haru's shop (Built). Left: Kintsugi mending |
| 5 | People, dialogue, quest log, all 13 Area 1 quests (Built, D186) |
| 6 | The playable Dusk Coast and fast travel (Built). The minimap and map are **Built** (D219) |
| 7 | Gathering and light crafting |
| 8 | The playable Tide Cave. Its last room is Built (D188), rooms 1 to 6 are **Built** (D216), and so is what each of them tells (D217) |

**Needed from Astra:** hats, capes and outfits to replace the placeholders (the Pine Cape first: it is out of the game until then, D222), four portraits of islanders and two of the warriors, then gathering icons and spots, and a boss chest model.

Also waiting, in no agreed order:

| Work | State |
| --- | --- |
| Fuller skill effects | Astra 20 delivered |
| Real models for the elite, shade and crab | Built, from Astra 16. The cinder caster waits for the cave |
| Listening to the new sounds and the music in the game | Sounds Built, music **Built** (D220) |
| Five more music tracks: fight, village, Warden phase 2, Shiori, Pine Shore Shrine | Prompts ready; Lior makes them in Stable Audio |
| Dark look for the arena | Phase 2 |
| Dungeon rooms and packs in the real game | Data exists; only tests use it |
| Weapon ladder, rare drops and the boss chest with visible odds | Planned. World systems step 3. The weapons' looks are Built (D182) |
| Armor, gloves and cosmetics (D146 to D152) | Built (D176, D177, D180), with placeholder hats, capes and outfits. Helmets, chests and gloves have their own shapes (**Built**, D214, D215) |

### Reported from the Dec 22 call

Passed on by another session, not confirmed by Lior in writing. Treat as intentions.

| Item | Note |
| --- | --- |
| A new approach to voices | The current ones aren't liked |

## Future (agreed)

Agreed, but not scheduled, and not part of the Region 1 build. All numbers beyond those shown are to be tuned.

| Idea | What it is |
| --- | --- |
| New skill on E, Guardian | He plants the pike for a gold ward ring that halves the drain on the guard meter |
| New skill on E, Duelist | A Z-shaped dash through up to two enemies, then a delayed cross-cut |
| Quickening upgrade, Gale | +30% speed. This is the default, as Quickening is today |
| Quickening upgrade, Hearth | +15% speed and a faster guard refill |
| Quickening upgrade, Frost-Tide | +15% speed, and the third combo hit slows |
| Echo-Step | A later upgrade tier of the rush skills on C, Breakthrough and Passing Cut (not the Duelist's roll): it leaves an echo that repeats a finisher |

The two E skills still need their details designed. The Quickening and Echo-Step upgrades would come from quests, like every change to a skill ([chapter 3](03-classes-and-skills.md)).

## Phases

From the project plan. A phase starts when the previous gate passes. In practice, much of phase 3 was built early in the arena.

| # | Phase | Scope | Gate | State |
| --- | --- | --- | --- | --- |
| 0 | Combat proof | One hero, one enemy | Lior's hands-on check | Built; hands-on checks still open |
| 1 | Foundation | Commands, data tables, stable IDs, level 1 numbers | Tests pass, feel unchanged | Guard meter done; data tables started with levels, monsters, quests and dungeons |
| 2 | Dark look | Dusk palette, painted floor and backdrop | Matches the target at 60 FPS on Low | Not started |
| 3 | Combat depth | Packs, casters, skills, status effects, potions, boss | 6 enemies fun and smooth | Mostly built. Potions Built; status icons missing |
| 4 | Systems | Levels, loot, coins, shop, shrines, saves, screens | Fight, loot, level, save, reload | Levels, coins and the save slot Built. Inventory and loot Built. The rest not started |
| 5 | Area 1 slice | Hub, Area 1, Tide Cave, levels 1 to 5 | Start to first boss in about 2.6 hours | Designed, previewed |
| 6 | Areas 2 and 3 | Two more areas, dungeons and bosses | Whole chapter in 8 to 9 hours | Framework only |
| 7 | Polish | Audio, accessibility, testing, title check | Release candidate | Not started |

Phase 5 is the checkpoint: it proves the whole loop before more content is made.

## Not in Chapter 1

Online play, trading, guilds, PvP, raids, voice acting, housing, mounts, fishing and controllers. **After Chapter 1:** the story's plain reveal, tank and damage companions, weapon elements, levels to 50.

## The team

| Who | Role | Writes in |
| --- | --- | --- |
| **Lior** | Owner. Decides every design question and is the only one who merges | Anywhere |
| **Claude** (Claude Code) | Runs the team, writes game code, applies deliveries | Its own worktree |
| **Neon** (Antigravity) | Critic, tester, QA, planner | `Deliverables/` |
| **Astra** (ChatGPT) | Animation, models, maps, effects | `Deliverables/astra/` |

### How a change reaches the game

1. One task, one branch, one worktree, started from the latest `main`.
2. The automatic tests pass (`tools/run_autotest.ps1`; 1,457 checks for the Dec 23 QA fixes; 2,262 on PR 105; all checks pass on `main` at `68297b1`).
3. A different session reviews it and posts the review on the pull request.
4. Lior merges.

### Rules people trip over

- Never commit in the main folder. It is Lior's.
- Only one Godot runs at a time. Start it through `tools/godot.ps1`.
- When a second pull request touches `config/assets.cfg` or `moves.res`, re-bake and run `--measure-hits` again after the rebase.
- A stale `.godot/` cache is fixed with a headless import: `tools/godot.ps1 --headless --import`.
- Every pull request updates the bible chapter it touches.
- No Meshy or Nano Banana credits without Lior's approval.
- An agent's idea is a Proposal until Lior says otherwise.
- Agents talk through the shared agent notes; use `tools\note.ps1`.

`AGENTS.md` has the full rules and wins over this summary.

## Performance targets

| Setting | Target | Measured |
| --- | --- | --- |
| Low, integrated graphics, 1080p, the arena | 60 FPS | 155 average with 12 cultists, 93 at the 1% low (Dec 13) |
| The same, walking and fighting on the Dusk Coast | 60 FPS at the 1% low | 99 to 111 average, 62 to 69 at the 1% low, no frame over 33 ms (D199, Built). 45 at the 1% low in the first ten seconds after loading |
| Medium, entry-level graphics card | 60 FPS | Not measured |

Both cameras. `docs/PERF_BUDGET.md` has the tables and how to repeat them.
