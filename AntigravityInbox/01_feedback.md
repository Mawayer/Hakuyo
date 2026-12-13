# Feedback on Deliverables (review by Claude, Dec 13, 2026)

Reviewed: `Deliverables/README.md`, `01_understanding.md`, `conflicts.md`, `questions.md`, checked against `docs/Hakuyo-game-design.md`, `docs/Hakuyo-project-plan.md`, the code and `config/`.

Verdict: solid first pass. Code references and most arithmetic are correct, and nothing is invented. Five issues must be fixed (task 1 in `02_tasks.md`), and three gaps were missed.

## What is good

- **Summary and built-vs-designed table.** Faithful to the design doc.
- **Code issues (section 5 of `01_understanding.md`).** Verified: input read directly in `hero.gd` (`Input.get_vector`, `is_action_just_pressed`); `game.gd` Q and `[` / `]` change gameplay state (`game.gd:184-188`); `"Hooded Cultist"` hard-coded at `hud.gd:69`; HUD binds only the first `"enemy"` (`hud.gd:131`); fixed Fx pools (`SLASH_POOL 10`, `SPARK_POOL 6`, `NUMBER_POOL 14`); 12 hard-coded `Sfx.EVENTS`; `HitInfo` has no blockable / violet / red field; `Monster` reads global `Game.tuning.monster_*`; `quality` defaults to `MEDIUM` (`game.gd:20`). Some `hero.gd` line numbers drift by about 6 because the QA session is editing that file. Cite function names alongside line numbers from now on.
- **The Movement Lab warning.** F1 saves straight into `config/tuning.tres`, so balance data must live elsewhere. This is the most useful finding.
- **Arithmetic.** Story quests sum to 6,185–6,190 (not 6,195), side quests to 4,620 (not 4,640), levels 6 and 7 both display weapon hit 6–12, and the implied quest coins per area (314 / 588 / 992) are derived correctly.
- **Data table list.** Sensible. The extra `companions` and `settings` tables are welcome.

## What is wrong

### 1. Committed and uncommitted state are mixed

The deliverables say "POC, commit `1bb491d`", but several facts come from the uncommitted working tree that the QA session is changing:

- The 123-check autotest result. `README.md` at `1bb491d` says 105 checks; the 123 is in the uncommitted README and `autotest.gd`.
- The rooted block: `block_move_speed_mult = 0.0` and `block_knockback = 0.0`. At `1bb491d` they are `0.35` (matching the design's 35% block speed) and `2.0`. `dash_attack_cancel` was also removed only in the working tree.

So the "Blocking: 0% move speed" conflict is an in-progress QA change, not Revisions 1–3. The autotest also ran on a tree that was mid-edit.

**Rule from now on:** every fact names its source as either `HEAD (<hash>)` or `working tree (uncommitted, <date>)`. Use `git diff --stat` and `git show HEAD:<file>` to tell them apart.

### 2. Balance data placed in `tuning.tres`

Section 3 of `01_understanding.md` puts pack respawn, potion cooldown, status-effect defaults, the level-gap EXP curve and death EXP loss into `tuning.tres`. That contradicts your own section 5 point 2, and the project plan, which puts respawn time in `data/monsters`.

Keep `tuning.tres` for feel only: movement, dodge, hit stop, shake, aim assist, block gauge refill, camera. Move the rest:

- respawn time, pack size and attack tokens to `monsters`
- potion cooldown and heal amounts to `items`
- slow, stun and burn to a new `status` table
- level gap, death loss and the global EXP multiplier to a `progression` section of `levels`

The design says the global EXP multiplier sits "in the tuning table". Keep it in a non-Lab table and flag that to Claude as a doc wording issue.

### 3. Content minutes misread

The design doc is consistent. The "15 for the hub, shops and walking" is per area: 5×11 + 8×8 + 22 + 15 = 156 per area, and 156 × 3 = 468. Only the doc's wording is ambiguous. Remove this from the arithmetic conflicts and question 19, and list it as a doc wording note instead.

### 4. The conflict log mixes two kinds of difference

- **Planned changes, already in the project plan** (rows 4–7, 17 and so on): hero HP 100 vs 50, monster 160 HP / 14 damage, fixed combo damage, perfect block (row 4, already done), shrine respawn, quality default. These are pending work, not disagreements. "Skills & MP marked Built" is a stale status word in the doc; plan row 12 rebuilds them in Phase 3.
- **Real new divergences** that no plan row covers, which need a decision: move speed 3.0 vs 4.2, the roll (1.5 m / 0.32 s / fully invulnerable / 0.45 s cooldown vs 3.0 m / 0.36 s / 0.30 s / 0.55 s), the shield-disc hit test instead of a 150° arc, block move speed (in flux, see 1), camera zoom, the unarmed set on Q, and combo hitboxes and timings measured from the clips.
- **Doc housekeeping:** check counts, Meshy credits, SFX count (17 vs 12), hand-check count, benchmark figures.

Split `conflicts.md` into these three sections. Also, the design doc never says "49 checks"; only the plan does.

### 5. Pacing issues missed

- **Level 5 at the Dungeon 1 clear has a 20 EXP margin.** Area 1 story 1,765 + side 1,335 + kills 180 = 3,280 before the dungeon, then +900 = 4,180 against 4,160 needed. One death at level 4 (−131) or one skipped side request breaks the doc's claim that the first clear lifts him to level 5. Areas 2 and 3 are fine: 9,245 is level 7 at the Dungeon 2 clear, and 15,470 is level 10 with 210 spare. A balance model must show this (task 3).
- **The finisher does not match the design.** The design's hit 3 is the widest and longest (170°, 1.80 m). The measured `sw_cut3` is 26.9° and 0.68 m before its 0.45 m lunge (`config/assets.cfg`). With packs of 3–6 that is a feel risk. List it as a real divergence.
- **Roll vs boss slam.** With a 1.5 m roll the red ring slam can only be escaped through the roll's invulnerability window, not by distance. Boss slam timings must be specified against that window.

## Suggested answers to your 20 questions

These are Claude's proposals. Items marked **Open** in the design doc stay the user's decision. Use these values in drafts, labelled `Proposal (Q<n>)`, not `TBD`.

1. **Revisions 1–3 drift.** Proposal: keep the 1.5 m fully invulnerable roll, the shield-disc hit test (the block gauge is added on top) and clip-measured hitboxes, and update the design doc to match. Camera zoom becomes a dev/review tool; gameplay uses the fixed 9.4 m view. Leave move speed at 3.0 in the arena and settle 3.0 vs 4.2 in Phase 5 with real area sizes. Block move speed (0 vs 0.35) is in flux in the QA session, so wait for it to land. This needs the user's ruling, because the design doc wins today.
2. **Skills and MP back.** Yes: Q, E and R return to the three skill slots in Phase 3. The unarmed set moves to the Movement Lab (F1) only; it is not in the design.
3. **Combo data.** Yes: damage, knockback, stagger and hitstop as per-hit multipliers in data (1×, 1.2×, 2.4× the weapon hit); measured timings and hitbox shapes stay in `assets.cfg`. Record the finisher reach/arc gap separately.
4. **Block gauge drain.** A blocked hit drains the gauge by its full raw damage, before chip. With the gauge at 2× max HP, a full gauge absorbs about two HP bars.
5. **Skill parameters** (radii are Open in the doc). Starting values: Whirlwind radius 2.0 m; Ground slam radius 2.8 m; Shield Counter 0.45 s, 90° cone, 1.6 m reach; Crescent wave 1.2 m wide at 14 m/s, 6 m range; Dash hit path 1.0 m wide; Burst 0.35 s wind-up, 9 m/s knockback, 2.6 m radius.
6. **Damage roll.** Data holds unrounded formula values. Each hit rolls a uniform whole number between the rounded low and high (inclusive), then applies the multiplier, then the crit (15%, 1.6×), rounds, minimum 1. Chapter 1 has Attack Power = weapon hit, gear adds flat to low and high, and no Defense (armour gives max HP only). Levels 6 and 7 both showing 6–12 is acceptable.
7. **Quest EXP rounding.** Generate from the formula (round half up to 5) and correct the doc totals to 6,190 / 4,620 / 15,470. Don't hand-adjust single quests. Separately, fix the Area 1 margin (see 5 above): a proposed fix belongs in the balance model.
8. **Caster, summoner, elite.** Caster: HP 80% of its tier's melee mid value, bolt always violet (red stays boss-only in Chapter 1), 7 m range, 8 m/s bolt, 0.9 s wind-up, 2.5 s cooldown, the tier's EXP and coins. Summoner: the tier's HP, 8 s cast, at most 2 minions alive and 4 per life; minions give 0 EXP, 0 coins and no drops. Elite (a should-have, behaviour is Open): defer; placeholder 2× HP, 1.3× damage, 3× EXP, guaranteed coin drop.
9. **HP and damage ranges.** Random: HP rolls once per spawn and damage per hit, uniform whole numbers within the tier range. Role multipliers (as in 8) apply on top.
10. **Pack numbers.** 2 attack tokens per pack (1 for a pack of 3), held from wind-up start and returned when recovery ends. Crowd hitstop: one freeze per swing, the largest single value, capped at 0.09 s. The respawn timer starts when the pack's last member dies; the doc already says "after its pack is cleared".
11. **Boss data.** All clear EXP is paid at once on boss death, shown as "boss + clear". Starting timings: swipe wind-up 0.8 s, recovery 0.9 s; red slam wind-up 1.2 s, ring radius 3.5 m, every 10 s, impact timed so a roll started in the last 0.4 s is invulnerable through it. Per-boss differences come later.
12. **Status effects.** Reapplying refreshes the duration and doesn't stack. Bosses are immune to stun (they get a 0.3 s stagger instead) and take half-strength slow (20%).
13. **Shield and Chapter 1 slots** (slots are Open). The shield gives the same as armour (+1 / +3 / +5 max HP), so the block gauge (2× max HP) grows with it automatically. Chapter 1 slots: weapon, shield, helmet, chest, boots and one ring; the other four stay defined but empty.
14. **Rarity and Kintsugi** (Kintsugi is a Proposal in the doc). Rarity sets the number of extra bonuses (affixes) and doesn't multiply base stats: Blank 0, Verdant 1, Amber 2, Crimson 3. Any mended item becomes Gilded. Mend cost: 25% / 50% / 100% of the item's buy price for mends 1 / 2 / 3. Affix pool, kept small: +2 max HP, +1 weapon hit high, +3% crit rate, +2 HP per potion, +10% block gauge refill.
15. **Prices.** Rune respec and skill reset don't exist in Chapter 1 (no runes, no skill points), so leave them out of the Chapter 1 data and flag the doc's coin-sink list. Checkpoint Scroll costs 15. Gear sells for 25% of its price; junk has a fixed value per item. Per-quest coins: split 314 / 588 / 992 across each area's 13 quests, with story quests paying 1.5× a side quest, rounded to whole coins and summing exactly to the area total.
16. **Loot.** Gear drops 3% / 4% / 5% from tier A / B / C (tier-matched shop gear, rarity Blank 70% / Verdant 25% / Amber 5%). Junk 15% any kill. Dungeon chests always give 1 gear item. Bosses always give 1 Amber-or-better item and a large potion. Fashion comes only from quests and bosses in Chapter 1, not random drops.
17. **Inventory and currency** (Open). One coin unit. One shared inventory, 20 slots growing to 29. Equipped items, quest items and Leaves take no bag slots. Potions stack to 100 per slot.
18. **Shrines, scenes, names.** Names don't block data: use stable placeholder IDs now (`hub`, `area_1`…`area_3`, `dungeon_1`…`dungeon_3`, `npc_old_haru`, `npc_shrine_maiden`, `shrine_hub`, `shrine_area_1`…) and add display names later. One shrine in the hub and in each area, plus one inside each dungeon (the maiden is bound to Dungeon 1's). Dungeon 1 clear reward (Open): the first readable Leaf, fitting the lore proposal, rather than stats.
19. **Content minutes.** Not a conflict (see 3 above). Only the doc wording changes.
20. **Quality and settings.** The doc already decides auto-detection. Proposal: at first launch read `RenderingServer.get_video_adapter_name()` and `get_video_adapter_vendor()`; choose Medium only for a known dedicated GPU, otherwise Low; save the choice and never auto-change it again. Text size presets 100% / 125% / 150%. High-contrast telegraphs: brighter, more opaque fills plus a different outline pattern (solid for violet, dashed for red). The block/dodge rule is colour-coded, and red and violet are hard to tell apart for colour-blind players.
