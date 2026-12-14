# Phase 3 design: three bosses that play differently

> **Status: Proposal (Claude, Dec 14, 2026).** Nothing here is built or decided unless it cites a decision number (`D…`, in `AntigravityInbox/04_decisions.md`). All new numbers are starting values to play-test. Lior's calls are listed in §7.

## 1. What is already fixed

| Rule | Source |
| --- | --- |
| Bosses: Bell Warden (Tide Cave), Lantern Abbot (Sunken Temple), Many-Masked (Blank Sanctum). Bosses 2 and 3 are recolours of boss 1's mesh and rig with new masks and props | D27, D29 |
| Level, HP, swipe, slam: 4 / 1,800 / 8 to 12 / 22 · 7 / 3,000 / 11 to 16 / 30 · 9 / 4,800 / 13 to 19 / 34 | design doc |
| Swipe 0.8 s wind-up, 0.9 s recovery. Red slam 1.2 s wind-up, 10 s cooldown, 3.5 m radius, all three | D53, D54 |
| Violet can be blocked. Red must be dodged | D24 |
| Bosses take a 0.3 s stagger instead of a stun, and half-strength slow | D55 |
| Guard meter equals max HP; a blocked hit takes its post-Defense damage from it | D89, D90 |
| Tall proportions are deliberate horror; the meshes stay | D96 |
| The Bell Warden was Shiori's fellow keeper; she says one line after the fight | D97 |
| Boss 3 takes the sword away; braziers are boss 2's set piece | D102 |
| Shiori is in Tide Cave only, so bosses 2 and 3 are fought solo | design doc |

## 2. The guard meter against bosses

With the buckler the hero has 5 Defense (1 base + 4 shield), and max HP at levels 4, 7 and 9 is about 75, 98 and 114 before armour.

| Boss | Blocked swipe takes | Blocked swipes to break guard | Slam, after Defense |
| --- | --- | --- | --- |
| Bell Warden | 3 to 7 | about 15 | 17 (23% of HP) |
| Lantern Abbot | 6 to 11 | about 11 | 25 (26%) |
| Many-Masked | 8 to 14 | about 10 | 29 (25%) |

So single swipes hardly threaten the guard: a player can hold block through every violet attack and only dodge the slam. Each boss below therefore needs one thing that punishes standing still with the shield up, and each uses a different one.

**Check before Phase 2 balance:** the design doc sizes the slam at "about 30% of HP". That holds before Defense; D90 takes Defense off every hit, which brings it down to 23 to 26%.

## 3. The three fights

| | Bell Warden | Lantern Abbot | Many-Masked |
| --- | --- | --- | --- |
| Tests | Reading violet against red | Holding ground and moving between safe spots | Target priority, and fighting without the sword |
| Block | The answer to most attacks | Answers the bolts, if you face them | Works, but Shades get behind you |
| What punishes turtling | The rising tide | His snuffing of the braziers | Shades from several sides |
| Help | Shiori, potions | Braziers, potions | Potions |
| Feel | A slow, heavy duel | A wide dark hall | A crowded, changing finale |

### 3.1 Bell Warden: the lesson

The first boss, met just after Shiori gives the buckler. Skills available at level 4: Crescent, Dash, Whirlwind, Shield Counter.

| Attack | Colour | Pattern |
| --- | --- | --- |
| Swipe | Violet | The base swipe (`swipe_attack`) |
| Double toll | Violet | `swipe_attack` then `swipe_alt`, the second 0.45 s after the first. Teaches holding block, not tapping it |
| Red slam | Red | As fixed above. After it he is open for 1.5 s: the main damage window |

**Set piece, the creeping tide (from 50% HP):** red water floods inward from the edge of the hall over 20 s until a circle about 9 m across is left. Standing in it costs 4% of max HP a second. It uses the red rule the player has just learned and ends circle-strafing at long range.

**Burn:** 2% of max HP a second for 4 s on the slam only (OD-8, still open). That makes a slam about 31% of HP if not cleansed, and Shiori's cleanse cuts it short.

**After the fight:** Shiori's one line (D97).

**New work:** the tide plane and its shader, burn. The model already has `idle`, `walk`, `run`, `swipe_attack`, `swipe_alt`, `red_slam`, `hurt` and `death`, so no new clips are needed.

### 3.2 Lantern Abbot: the dark hall

Solo, at level 7. No healer, so the braziers are what the arena gives back.

| Attack | Colour | Pattern |
| --- | --- | --- |
| Lantern fan | Violet | Three bolts spread about 25° apart. Blocking stops the ones that reach the shield; stepping between them avoids all |
| Swipe | Violet | Only when the hero is inside 2.5 m; he then drifts back toward the darkest brazier |
| Red slam | Red | As fixed above |

**Set piece, four braziers (D102):** every 20 s he walks to a lit brazier and snuffs it, with a 2 s tell. The hero relights one with a finisher or a skill. A lit brazier gives a 4 m warm pool in which the guard meter refills twice as fast and burn and slow don't stick. With all four out, his fan has five bolts. Hitting him during the snuffing tell cancels it.

This rewards going to him at the right moment and choosing where to stand, which the first boss never asks.

**Guard:** the brazier should be the only extra source of guard refill in the chapter. That is why §6 gives Aggro Call no refill.

**New work:** the brazier prop (unlit, lit, snuffed), bolt projectile, warm-pool effect, a cast clip. The cultist caster has `cast_bolt`; try transferring it to the boss rig before paying for a new one (not tested).

### 3.3 Many-Masked: the exam

Solo, at level 9, with Burst. Three masks, changed at 66% and 33% HP, each with a 2 s transition in which he can't be hurt.

| Mask | What he does | What it recalls |
| --- | --- | --- |
| First (100 to 66%) | Swipe, double toll, red slam | The Warden |
| Second (66 to 33%) | Lantern fan, and a red slam that also slows the hero for 3 s | The Abbot |
| Third (below 33%) | Takes the sword, then calls Bound Shades | New |

**Set piece, the taken sword (D102):** at 33% the sword tears from the hero's hand and stands in the floor at the far side of the hall. For 12 s he fights with fists (0.7×, 0.85× and 1.7×), while up to two Bound Shades at a time come at him. The sword returns after 12 s, or at once if he reaches it and presses **F**. The buckler, the block and Shield Counter stay. Crescent is locked without the sword (D83). The phase happens once.

**Punch targets:** Shades at 40% of tier C HP (D50) should fall to one fist combo, and the boss needs no damage check during the phase.

**Build notes**
- Use `Game.gear().unequip` and `equip` (D91), and **lock the equipment screen (I) and F10** for the phase, or the player simply puts the sword back.
- Give the sword back if the hero dies, the boss resets or the scene reloads.
- Never count the phase as losing the item: `owns()` stays true.

**New work:** two mask props, the sword-in-floor object, the lock, Shades. No new boss clips beyond the Abbot's cast.

## 4. Phase 3 scope

The plan's Phase 3 has one boss test (row 15). Build it as the Bell Warden's kit without the tide: swipe, double toll, red slam, stagger per D55, a boss HP bar. Add the tide with Tide Cave (Phase 5) and the other two bosses in Phase 6.

Performance: the planned boss fight with a maiden and minions was measured within budget (`docs/PERF_BUDGET.md`). Braziers, bolts and the tide are new effects and need a re-run.

## 5. The current boss model: keep it, change the hands

**Recommendation: keep it.** It matches the concept in silhouette, robes, rope and horned skull mask, it is rigged and animated, and it is 11,000 triangles.

- **Small head:** keep. It comes from the tall proportions that D96 decided to keep.
- **Fingered gloves: change.** The concept and the brief ask for big mitten gauntlets, and the design doc says the cultists show only mitten-like hands. The model has five separate fingers, which also read as thin noise from above. Merge the fingers into a mitten with one thumb in Blender and repaint that part of the texture. The hands follow the hand bone, so the rig and clips should not need changes. **0 Meshy credits.**
- **Check in game first:** I judged from the preview renders only. View him at the game camera (9.4 m) beside the hero. If the mask doesn't read, brighten the mask and horns before changing any geometry.

**Not recommended:** a new generation (about 53 credits at the asset brief's estimate). It risks a different look and would throw away working clips.

## 6. Proposals: side quest rewards and Aggro Call

### Side quests 6 and 8 in Area 1 (OD-3)

| Quest | Proposal | Shop value |
| --- | --- | --- |
| `quest_side_a1_06`, Silent Ferry Bell | 2 × Checkpoint Scroll + 1 × Medium HP Potion | 40 coins |
| `quest_side_a1_08`, Before the Gate Closes | the pine cape (D60) + 1 × Large and 2 × Medium HP Potion | 40 coins, plus the cape |

They need no new item types, give no armour (D88), and the second works as a kit before the boss.

### Aggro Call (OD-4)

**Proposal: unlock at level 7.** It pulls every monster within 10 m, and interrupts casters and summoners that are winding up there. MP 7 and cooldown 12 s as in the design doc.

- Level 7 currently teaches nothing.
- The interrupt gives it a use when playing alone; a pure pull mostly helps a party.
- No guard refill, so the braziers keep that role.
- Against a lone boss it does nothing. In the last fight it gathers the Shades for Ground Slam or Whirlwind.

Renaming it "Bell Call" belongs to OD-7 and is not proposed here.

## 7. For Lior to decide

1. The three fight concepts: the tide, the snuffed braziers, the taken sword.
2. Burn on the Bell Warden's slam at 2% a second (OD-8).
3. Slam damage: leave it at 23 to 26% after Defense, or raise it to reach 30%.
4. Keep the boss model and merge the fingers into mittens.
5. Rewards for side quests 6 and 8 (§6).
6. Aggro Call at level 7 with the interrupt (§6).
7. During the sword phase, do Dash, Whirlwind, Ground Slam and Burst still work with fists? Proposal: yes; only Crescent is locked.
