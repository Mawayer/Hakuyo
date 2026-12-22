# 12. Roadmap and team

## Where the game is

**Combat is ahead; the world hasn't started.** The arena has both classes, the melee cultist, a full boss and a healer. Casters, summoners, shades and elites are coded, but only tests use them. Levels, loot, quests, saves and the island exist only as designs and previews.

## What's next

| Order | Work | State |
| --- | --- | --- |
| Done | **Playtest pass, D140:** new keys, heavier Guardian, stronger Duelist finishers | Merged Dec 22 in [PR 82](https://github.com/Mawayer/Hakuyo/pull/82). Needs Lior's playtest |
| Done | **Skill-bar icons and combo prompts** | Merged (D141, D144) |
| 1 | **The HUD in pack 38's look** | Built on `claude/hud-pack38` (D153). Needs a review and Lior's merge |
| 2 | **Skill window on `K`:** every class skill, locked ones greyed with what unlocks them | Built on `claude/skill-window` (D154). Needs a review and Lior's merge |
| 2 or 3 | **Quickening** on Shift, after or alongside the skill window | Built on `claude/quickening` (D155). Needs a review and Lior's merge. Still to come: its own sound |
| Later | **Glyph-style tweaks** in the skill window: small changes per skill | Decided in outline |

**Needed before the campaign uses the skill window:** which skill unlocks at which level or quest.

Also waiting, in no agreed order:

| Work | State |
| --- | --- |
| Kite Shield model instead of the round one | Astra 12 delivered |
| Fuller skill effects | Astra 20 delivered |
| Real models for the elite, shade, crab and cinder caster | Astra 16 delivered |
| Listening to the new sounds in the game, then music | Sounds Built, music planned |
| Dark look for the arena | Phase 2 |
| Dungeon rooms and packs in the real game | Data exists; only tests use it |
| Weapon ladder, rare drops and the boss chest with visible odds | Decided. Needs levels, loot and saves first (phase 4) |
| Armor, gloves and cosmetics (D146 to D152) | Decided. First wave of models: Tier 1 and 2 sets, Pine Cape, Ferry Hat |
| Tier 0 to 3 gear switch on the F3 panel (D151) | Decided, for testing armor in the arena |

### Reported from the Dec 22 call

Passed on by another session, not confirmed by Lior in writing. Treat as intentions.

| Item | Note |
| --- | --- |
| A new approach to voices | The current ones aren't liked |

## Phases

From the project plan. A phase starts when the previous gate passes. In practice, much of phase 3 was built early in the arena.

| # | Phase | Scope | Gate | State |
| --- | --- | --- | --- | --- |
| 0 | Combat proof | One hero, one enemy | Lior's hands-on check | Built; hands-on checks still open |
| 1 | Foundation | Commands, data tables, stable IDs, level 1 numbers | Tests pass, feel unchanged | Guard meter done, the rest not started |
| 2 | Dark look | Dusk palette, painted floor and backdrop | Matches the target at 60 FPS on Low | Not started |
| 3 | Combat depth | Packs, casters, skills, status effects, potions, boss | 6 enemies fun and smooth | Mostly built. Quickening is in review; potions and status icons missing |
| 4 | Systems | Levels, loot, coins, shop, shrines, saves, screens | Fight, loot, level, save, reload | Not started |
| 5 | Area 1 slice | Hub, Area 1, Tide Cave, levels 1 to 5 | Start to first boss in about 2.6 hours | Designed, previewed |
| 6 | Areas 2 and 3 | Two more areas, dungeons and bosses | Whole chapter in 8 to 9 hours | Framework only |
| 7 | Polish | Audio, accessibility, testing, title check | Release candidate | Not started |

Phase 5 is the checkpoint: it proves the whole loop before more content is made.

## Not in Chapter 1

Online play, trading, guilds, PvP, raids, voice acting, housing, mounts, gathering, fishing and controllers. **After Chapter 1:** the story's plain reveal, tank and damage companions, weapon elements, levels to 50.

## The team

| Who | Role | Writes in |
| --- | --- | --- |
| **Lior** | Owner. Decides every design question and is the only one who merges | Anywhere |
| **Claude** (Claude Code) | Runs the team, writes game code, applies deliveries | Its own worktree |
| **Neon** (Antigravity) | Critic, tester, QA, planner | `Deliverables/` |
| **Astra** (ChatGPT) | Animation, models, maps, effects | `Deliverables/astra/` |

### How a change reaches the game

1. One task, one branch, one worktree, started from the latest `main`.
2. The automatic tests pass (`tools/run_autotest.ps1`; 972 checks at the last merge).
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
| Low, integrated graphics, 1080p | 60 FPS | 155 average with 12 cultists, 93 at the 1% low |
| Medium, entry-level graphics card | 60 FPS | Not measured |

Measured Dec 13. Real scenery wasn't in those tests.
