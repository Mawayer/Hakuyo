# 3. Classes and skills

There are **two classes** (D115). Before the choice the hero fights bare-fisted; the arena calls that state the Wanderer.

| | Wanderer | Guardian | Duelist |
| --- | --- | --- | --- |
| Weapon | Fists | Guardian's Pike (1.10 m) and Kite Shield | Twin Blades, 0.496 m each |
| Idea | Learn spacing | Hold the ground, answer after the block | Never be where the blow lands |
| Defence | Roll | Guard, plus Step Back | Two Dashes, no block |
| Unlocks | Start | Quest 2 | Quest 2 |

**The choice:** at Pine Shore Shrine in Quest 2 you try both kits in a free bout, then lock one in for the whole playthrough (D129). Today's rule unlocks the full kit at once (D120, D122), and later levels add small passives, not yet designed. The skill window below may change that.

![Astra's skill icons, on the skill bar (D144). Top row, Guardian: Thrust, Guard, Step Back, Shield Bash, Shieldquake, Breakthrough, Guardian's Roar. Bottom row, Duelist: Blade Combo, Dash, Leaping Slash, Crystal Flurry, Passing Cut, Blade Spiral, then the shared Quickening.](img/icons.jpg)

## Keys

The key plan is D140. **Built**, except where marked.

| Key | Wanderer | Guardian | Duelist |
| --- | --- | --- | --- |
| Left mouse | Fist Combo | Thrust | Blade Combo |
| Right mouse | – | Guard (hold) | Dash |
| Wheel click | – | Step Back | – |
| Space | Roll | Shield Bash (after a block) | Leaping Slash |
| Q | – | Shieldquake | Crystal Flurry |
| E | – | Breakthrough | Passing Cut |
| R | – | Guardian's Roar | Blade Spiral |
| Shift | – | Quickening | Quickening |
| K | Skill window | Skill window | Skill window |

The Dash is animated as a shoulder roll, and D140 calls it "the roll". Its name on screen stays Dash.

## The combo → fast Q rule

This is the heart of both classes: **finish the combo, then press Q.**

1. Swing the third basic hit, or finish E. A miss still counts.
2. Until **0.8 s** after that move ends, Q comes out fast: it skips its first 5 frames and plays at full speed.
3. In the same window, R recharges in **4 s** instead of 8. R itself never plays faster.

| Detail | Rule |
| --- | --- |
| What opens the window | The third basic hit from the moment it would land, even if it misses, or the last strike of E |
| Also, for the Guardian | Shield Bash's pike hit opens it for Q (D141) |
| What doesn't | Blocking, the first two hits, any other skill |
| What uses it up | Casting Q or R |
| What cancels it | A new swing, raising the guard, evading, the class attack, or being hurt |
| Q outside the window | Slow: Shieldquake at 0.7×, Crystal Flurry at 0.6× |
| Duelist bonus | If the third hit **lands**, Crystal Flurry's cooldown is halved: the time left if it's already cooling down, or the whole of it if you cast it inside the window |

The combo itself is also forgiving. For 0.8 s after a swing ends, the next click continues the chain instead of restarting it (both classes, not the Wanderer). Clicks are remembered for 0.25 s. An evade can cut a swing's wind-up or recovery, never the hit itself.

An on-screen prompt shows these chains (D141); see [chapter 9](09-art-and-design-system.md).

## Basic attacks

Every basic attack hits all enemies in its arc. Damage is the arena value, before crits and defence.

| | Fist Combo | Thrust | Blade Combo |
| --- | --- | --- | --- |
| Damage 1 / 2 / 3 | 10 / 12 / 24 | 14 / 16 / 30 | 11 / 11 / 23 |
| Hits land at | 0.25 / 0.14 / 0.23 s | 0.24 / 0.22 / 0.35 s | 0.23 / 0.22 / 0.33 s |
| Arc | 90° | 70° | 150° |
| Reach | About 0.7 m | 1.10 m | 0.83 m |
| Pattern | Right, left, rising right | Three pike thrusts | Right, left, both blades |
| Pause after hit 3 | 0.25 s | 0.25 s | 0.25 s |

Times count from the start of each swing. In the campaign, damage becomes a multiple of the weapon's hit. The fists are 0.7× / 0.85× / 1.7×; the class multiples are **Open**.

## Guardian

| Skill | Key | What it does | Damage | Cooldown |
| --- | --- | --- | --- | --- |
| **Guard** | Right mouse, hold | Stand planted behind a 120° shield that follows the cursor. Stops everything, the red slam included | – | Guard meter |
| **Step Back** | Wheel click | Hop back 1.42 m facing the enemy, safe for about 0.48 s | – | 5 s |
| **Shield Bash** | Space | Only as your first attack within 3 s of a blocked hit. The shield stuns for 0.6 s, then the pike pushes | 12, then 20 | 6 s |
| **Shieldquake** | Q | Leap 0.68 m and slam the rim. Everyone within 1.85 m is stunned for 1.5 s | 28 | 5 s |
| **Breakthrough** | E | Charge up to 3.6 m, stop at the first enemy, thrust three times | 9, 10, 13 | 5 s |
| **Guardian's Roar** | R | Shout that hits and taunts everyone within 6 m for 6 s | 16.8 | 8 s, or 4 s in the window |

- Shield Bash's chance is used up by a thrust, Q, E or R, or by a broken guard. A Step Back or being hit doesn't use it up.
- The Roar turns enemies to face you, except one already winding up, so a warning you're watching never moves.
- Timing: the Roar's shout comes at 0.59 s. Shieldquake lands at 0.74 s when slow. Shield Bash strikes at 0.19 and 0.53 s.
- No Guardian skill costs MP.

## Duelist

| Skill | Key | What it does | Damage | Cooldown |
| --- | --- | --- | --- | --- |
| **Dash** | Right mouse | Roll 1.5 m in 0.40 s, safe the whole way, through enemies | – | 2 charges, 4.5 s each |
| **Leaping Slash** | Space | Jump on the spot: a cut all round in the air, then a landing hit within 1.7 m that pushes | 12, then 18 | 10 s |
| **Crystal Flurry** | Q | Ten rapid cuts, a drawn breath, then a wide crystal fan that **always crits** | 10 × 2, then 17 | 8 s, or half after a landed third hit |
| **Passing Cut** | E | Run up to 3.6 m, stop at the first enemy, cut twice | 10, then 14 | 3 s |
| **Blade Spiral** | R | Two full turns, both blades out. Hits everyone within 1.86 m four times | 4 × 12.1 | 8 s, or 4 s in the window |

- Leaping Slash hits at 0.58 s, lands at 0.73 s and ends at 1.20 s. It can't be hit until 0.85 s and doesn't spend a Dash charge.
- Flurry's fan reaches 1.85 m across 120°; the rapid cuts reach 1.42 m across 96°.
- Flurry's fan comes after a wind-up of 0.40 s, or 0.24 s when Q is fast.
- Blade Spiral costs 9 MP and is the only skill that costs any. The push comes with its last hit.

## Quickening

**Merging** (D122, D155). Both classes, on Shift, from Quest 2: +30% attack speed for 30 s. The 60 s cooldown starts when you press it, so it runs half the time at most. Entering a dungeon or respawning at a shrine resets it. So do dying and changing class.

| Faster (1.3×, so 23% shorter) | Unchanged |
| --- | --- |
| Basic combos, their lunges and the pause after hit 3 | Walking and running |
| Q, E and R of both classes | Step Back and Dash |
| Shield Bash and Leaping Slash | Every cooldown, MP, guard refill |
| | The 0.8 s chain windows and Shield Bash's 3 s |

- Hits and damage per hit stay the same.
- Pressing it interrupts nothing. The swing under way keeps its speed; the next one is faster. When it runs out, the same.
- Leaping Slash's safe time shrinks with it (0.85 → 0.65 s), so it still ends just after the landing.

| Move, start to end | Normal | Quickened |
| --- | --- | --- |
| Thrust combo, with its pause | 1.76 s | 1.35 s |
| Blade Combo, with its pause | 1.72 s | 1.32 s |
| Shieldquake, slow / fast | 1.26 / 0.80 s | 0.97 / 0.62 s |
| Crystal Flurry, slow / fast | 2.09 / 1.17 s | 1.61 / 0.90 s |
| Breakthrough / Passing Cut, full range | 1.22 / 0.73 s | 0.94 / 0.56 s |
| Guardian's Roar / Blade Spiral | 1.18 / 1.13 s | 0.90 / 0.87 s |
| Shield Bash / Leaping Slash | 0.97 / 1.20 s | 0.75 / 0.92 s |

## Learning skills: the skill window

**Merging** (D154). `K` opens a window with every skill of your class: its key, cooldown, cost and one plain sentence. Skills you haven't earned are greyed out under a padlock, say what unlocks them (a level or a quest), and can't be cast. It is a list, not a tree. The arena has everything unlocked (D81), except Quickening on bare fists. Its look is in [chapter 9](09-art-and-design-system.md).

**Later:** a light glyph-style layer of small tweaks per skill, such as a shorter cooldown or an extra hit.

Which skill unlocks when is **Open**. Today's rule gives the whole kit at Quest 2, and changing it is one table (`scripts/core/skill_catalog.gd`); see [chapter 13](13-open-questions.md).

## Shared rules

| Rule | Value |
| --- | --- |
| Cancel a skill | The class's evade cuts short any skill in progress, if a charge is ready. So does Leaping Slash, but nothing cuts Leaping Slash short in the air |
| Can't be staggered during | Breakthrough, Passing Cut, Shieldquake, Roar and Shield Bash. The damage still lands |
| Rushes | Stop at enemies and walls. Evades pass through enemies |
| MP | 30 in the arena, +2 per second, +1 for each basic swing that hits |
| Aim | You swing the way you're facing. Skills go to the cursor (or crosshair) |

## Still being tuned

D140 marks several speeds and numbers as Claude's picks for playtesting, so expect them to move.
