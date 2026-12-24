# 3. Classes and skills

There are **two classes** (D115). Before the choice the hero fights bare-fisted; the arena calls that state the Wanderer.

| | Wanderer | Guardian | Duelist |
| --- | --- | --- | --- |
| Weapon | Fists | Guardian's Pike (1.10 m) and Kite Shield | Twin Blades, 0.496 m each |
| Idea | Learn spacing | Hold the ground, answer after the block | Never be where the blow lands |
| Defence | Roll | Guard, plus Step Back | Two Dashes, no block |
| Unlocks | Start | Quest 2, then by level | Quest 2, then by level |

**The choice:** at Pine Shore Shrine in Quest 2 you play both warriors' last night, each with its own kit, then lock one in for the whole playthrough (D129). Quest 2 gives the weapon, the basics and the evade; the skills then open by level (D172, below), and later levels add small passives, not yet designed.

![Astra's skill icons, on the skill bar (D144). Top row, Guardian: Thrust, Guard, Step Back, Shield Bash, Shieldquake, Breakthrough, Guardian's Roar. Bottom row, Duelist: Blade Combo, Dash, Leaping Slash, Crystal Flurry, Passing Cut, Blade Spiral, then the shared Quickening.](img/icons.jpg)

## Keys

The key plan is D140, changed by D171. **Built** (D171).

| Key | Wanderer | Guardian | Duelist |
| --- | --- | --- | --- |
| Left mouse | Fist Combo | Thrust | Blade Combo |
| Right mouse | Roll | Guard (hold) | Dash |
| Wheel click | – | Step Back | Leaping Slash |
| **Space** | – | **The suggested combo** | **The suggested combo** |
| X | – | Shield Bash (after a block) | – |
| Q | – | Shieldquake | Crystal Flurry |
| **C** (**Built**, D207) | – | Breakthrough | Passing Cut |
| E | – | Empty, kept for a skill to come | Empty, kept for a skill to come |
| R | – | Guardian's Roar | Blade Spiral |
| Shift | – | Quickening | Quickening |
| G | Potion | Potion | Potion |
| K | Skill window | Skill window | Skill window |
| I | Inventory | Inventory | Inventory |

The Dash is animated as a shoulder roll, and D140 calls it "the roll". Its name on screen stays Dash. It starts the combat stance only when he runs into a monster (**Built**, D185).

### Space, the combo button

**Built** (D171). When a combo opens, its skill lights up on the skill bar (**Built**, D208). Space casts that skill, exactly as its own key would. With nothing suggested, Space does nothing. Pressed up to 0.25 s too early, it waits for the suggestion.

| After | Guardian | Duelist |
| --- | --- | --- |
| A blocked hit (3 s) | Shield Bash | – |
| The third basic hit, or C (0.8 s) | Shieldquake, fast | Blade Spiral, at half its cooldown |
| Shield Bash's pike (0.8 s) | Shieldquake, fast | – |

The Roar and Crystal Flurry are never suggested. They still get their bonus in that window: Flurry comes out fast, and the Roar recharges in 4 s.

## The combo → fast Q rule

This is the heart of both classes: **finish the combo, then press Q.**

1. Swing the third basic hit, or finish the rush skill (C). A miss still counts.
2. Until **0.8 s** after that move ends, Q comes out fast: it skips its first 5 frames and plays at full speed.
3. In the same window, R recharges in **4 s** instead of 8. R itself never plays faster.

| Detail | Rule |
| --- | --- |
| What opens the window | The third basic hit from the moment it would land, even if it misses, or the last strike of the rush skill |
| Also, for the Guardian | Shield Bash's pike hit opens it too: a fast Q, and the Roar's 4 s cooldown (D141) |
| What doesn't | Blocking, the first two hits, any other skill |
| What uses it up | Casting Q or R |
| What cancels it | A new swing, raising the guard, evading, the class attack, or being hurt |
| Q outside the window | Slow: Shieldquake at 0.7×, Crystal Flurry at 0.6× |
| Duelist bonus | If the third hit **lands**, Crystal Flurry's cooldown is halved: the time left if it's already cooling down, or the whole of it if you cast it inside the window. Each cooldown is halved once at most (**Built**, D224) |

The combo itself is also forgiving. For 0.8 s after a swing ends, the next click continues the chain instead of restarting it (both classes, not the Wanderer). Clicks are remembered for 0.25 s. An evade can cut a swing's wind-up or recovery, never the hit itself.

The combo hint on screen is in [chapter 9](09-art-and-design-system.md).

## Basic attacks

Every basic attack hits all enemies in its arc. Damage is the arena value, before crits and defence.

| | Fist Combo | Thrust | Blade Combo |
| --- | --- | --- | --- |
| Damage 1 / 2 / 3 | 10 / 12 / 24 | 14 / 16 / 30 | 11 / 11 / 23 |
| Hits land at | 0.25 / 0.14 / 0.23 s | 0.22 / 0.20 / 0.32 s (D224) | 0.18 / 0.16 / 0.25 s (D173) |
| Arc | 90° | 70° | 150° |
| Reach | About 0.7 m | 1.10 m | 0.83 m |
| Pattern | Right, left, rising right | Three pike thrusts | Right, left, both blades |
| Pause after hit 3 | 0.25 s | 0.25 s | 0.25 s |

Times count from the start of each swing. All damage in this chapter is at level 1 with a first weapon. In the story it grows with level and weapon, **Built** (D193): 1.15× at level 2, 1.38× at level 4; see [chapter 5](05-progression.md).

## Guardian

| Skill | Key | What it does | Damage | Cooldown |
| --- | --- | --- | --- | --- |
| **Guard** | Right mouse, hold | Stand planted behind a 120° shield that follows the cursor. Stops everything, the red slam included | – | Guard meter |
| **Step Back** | Wheel click | Hop back 1.7 m facing the enemy, safe for 0.68 s, the whole move | – | 5 s |
| **Shield Bash** | X, or Space when suggested | Only as your first attack within 3 s of a blocked hit. The shield stuns for 0.6 s, then the pike pushes | 12, then 28 | 6 s |
| **Shieldquake** | Q | Leap 0.68 m and slam the rim. Everyone within 1.85 m is stunned for 1.5 s | **61** (D192) | 5 s |
| **Breakthrough** | C | Charge up to 3.6 m, stop at the first enemy, thrust three times | 9, 10, 13 | 5 s |
| **Guardian's Roar** | R | Shout that turns every enemy within 6 m on him for 6 s (**Built**, D228: it no longer hurts them) | – | 8 s, or 4 s in the window |

- Shield Bash's chance is used up by a thrust, Q, C or R, or by a broken guard. A Step Back or being hit doesn't use it up.
- The Roar turns enemies to face you, except one already winding up, so a warning you're watching never moves.
- Every skill's effect shows its real reach, **Built** (D202). Shieldquake is one gold shockwave, **Built** (D209); its version that breaks the ground is kept for a later upgrade of the skill. [Chapter 9](09-art-and-design-system.md) shows them all.
- Timing: the Roar's shout comes at 0.59 s. Shieldquake lands at 0.74 s when slow. Shield Bash strikes at 0.19 and 0.53 s.
- A hit staggers the Guardian for 40% less time than the Duelist (D173); see [chapter 4](04-combat-systems.md).
- **Q is the strongest thing a class does**, **Built** (D192). Straight after the third hit or C, Shieldquake deals 2.0 times the combo's damage per second and Crystal Flurry 1.7 times. On one ordinary foe they land 60 and 74 (27 and 50 before). Flurry gets less because a landed third hit halves its cooldown.

## Duelist

| Skill | Key | What it does | Damage | Cooldown |
| --- | --- | --- | --- | --- |
| **Dash** | Right mouse | Roll 1.9 m in 0.60 s, safe the whole way, through enemies | – | 2 charges, 4.5 s each |
| **Leaping Slash** | Wheel click | Jump on the spot: a cut all round in the air, then a landing hit within 1.7 m that pushes | 12, then 18 | 10 s |
| **Crystal Flurry** | Q | Ten rapid cuts, a drawn breath, then a wide crystal fan that **always crits** | 10 × 5, then **28** (D192) | 8 s, or half after a landed third hit |
| **Passing Cut** | C | Run up to 3.6 m, stop at the first enemy, cut twice. The first cut **marks** the nearest enemy it hits (**Built**, D228) | 10, then 14 | 3 s |
| **Blade Spiral** | R | Two full turns, both blades out. Hits everyone within 1.86 m four times | 4 × 12.1 | 8 s, or 4 s in the window |

- Leaping Slash hits at 0.58 s, lands at 0.73 s and ends at 1.20 s. It can't be hit until 0.85 s and doesn't spend a Dash charge.
- Flurry's fan reaches 1.85 m across 120°; the rapid cuts reach 1.42 m across 96°.
- Flurry's cuts were 2 each until D173: with 1 defence off every hit, each one showed as 1. A cast now takes 74 off an enemy with 1 defence, up from 30.25 (75.4 with the Tier 1 crit damage).
- Flurry's fan comes after a wind-up of 0.40 s, or 0.24 s when Q is fast.
- Blade Spiral's push comes with its last hit.
- Crystal Flurry leaves frost on the ground for 1.5 s where the fan burst, **Built** (D202).

## Quickening

**Built** (D122, D155); defensive moves left out is **Built** (D173). Both classes, on Shift, from level 5: +30% attack speed for 30 s. The 60 s cooldown starts when you press it, so it runs half the time at most. Entering a dungeon or respawning at a shrine resets it. So do dying and changing class.

| Faster (1.3×, so 23% shorter) | Unchanged |
| --- | --- |
| Basic combos, their lunges and the pause after hit 3 | Walking and running |
| Q, C and R of both classes | Step Back, Guard, Dash and Leaping Slash |
| Shield Bash | Every cooldown, guard refill |
| | The 0.8 s chain windows and Shield Bash's 3 s |

- Hits and damage per hit stay the same.
- While it runs, the weapon glows blue, and nothing else on the hero does: **Built** (D183, chapter 9).
- Pressing it interrupts nothing. The swing under way keeps its speed; the next one is faster. When it runs out, the same.

| Move, start to end | Normal | Quickened |
| --- | --- | --- |
| Thrust combo, with its pause | 1.63 s (**Built**, D224; it was 1.76) | 1.25 s |
| Blade Combo, with its pause | 1.37 s | 1.06 s |
| Shieldquake, slow / fast | 1.26 / 0.80 s | 0.97 / 0.62 s |
| Crystal Flurry, slow / fast | 2.09 / 1.17 s | 1.61 / 0.90 s |
| Breakthrough / Passing Cut, full range | 1.22 / 0.73 s | 0.94 / 0.56 s |
| Guardian's Roar / Blade Spiral | 1.18 / 1.13 s | 0.90 / 0.87 s |
| Shield Bash | 0.97 s | 0.75 s |

## Learning skills: the skill window

**Built** (D154). `K` opens a window with every skill of your class: its key, cooldown and one plain sentence. Skills you haven't earned are greyed out under a padlock, say what unlocks them (a level or a quest), and can't be cast. It is a list, not a tree. The arena has everything unlocked (D81), except Quickening on bare fists. Its look is in [chapter 9](09-art-and-design-system.md).

### Which skill opens when

**Built** (D172). The levels are Claude's picks, for playtest; each is one line in `scripts/core/skill_catalog.gd`.

| Opens at | Guardian | Duelist |
| --- | --- | --- |
| Quest 2 | Thrust, Guard, Step Back | Blade Combo, Dash |
| Level 2 | Shieldquake | Crystal Flurry |
| Level 3 | Shield Bash | Blade Spiral |
| Level 4 | Breakthrough | Passing Cut |
| Level 5 | Guardian's Roar, Quickening | Leaping Slash, Quickening |

A class skill also needs the class: it opens when you take up the weapon, before Quest 2 is handed in (D188). Region 1 ends at level 5 (D168), but the Warden is usually fought at level 4, so the level 5 skills come after him. The level-up banner names what just opened. The arena stays fully open; **F3 → Skill locks: By level** makes it follow the arena's own level.

The glyph-style layer planned here earlier is replaced by skill points and quest upgrades, below.

## Shared rules

| Rule | Value |
| --- | --- |
| Cancel a skill | The class's evade cuts short any skill in progress, if a charge is ready. So does Leaping Slash, but nothing cuts Leaping Slash short in the air |
| Can't be staggered or pushed during | Any skill, both classes, from start to end. The damage still lands. Basic attacks can still be interrupted (**Built**, D185) |
| Rushes | Stop at enemies and walls. Evades pass through enemies |
| What limits a skill | Its cooldown, and nothing else. There is no mana: no bar, no costs, none on gear or levels (**Built**, D223) |
| Aim | You swing the way you're facing. Skills go to the cursor (or crosshair) |

## How skills grow

**Built** (D226), except the quests. Level-ups and boss kills strengthen a skill's numbers. Only quests change what a skill does.

| Rule | Value |
| --- | --- |
| Skill points | 1 for every level after the first, and 1 for the first clear of each boss: 12 in Chapter 1 |
| Where they are spent | The `K` window: click a skill to add one. Right-click takes it back, outside a fight and for free |
| Most in one skill | 5, so 20% |
| A skill that hits | +4% damage a point, on every hit of it. The basic combo counts as one |
| Guard | +4% guard bar |
| Step Back, Dash | 4% shorter cooldown |
| Guardian's Roar | +8% taunt time |
| Quickening | +4% time |
| What a point never does | Change a skill, or open one |
| Real changes and upgrades | From quests only, **Planned** |

The Wanderer's skills take no points; what he earns waits until he has a weapon. In the arena each class has the same points to spend on its own skills. The percents are Claude's picks for playtest.

## Planned changes (agreed Dec 24)

Everything above this section is the game on `main`. None of this is in it yet. Ideas for later are under [Future (agreed)](12-roadmap.md).


### Role skills

**The base tiers are Built** (D228). The others are **Planned**; numbers not given here are to be tuned.

| Guardian's Roar | Effect | State |
| --- | --- | --- |
| Base | Every enemy within 6 m turns on the Guardian and stays on him for 6 s. No damage, no stagger. A "!" shows over each | **Built** |
| Middle tier | Also deals damage | **Planned** |
| Top tier | Also raises the defence of the party, or of the Guardian alone until parties exist | **Planned** |

**The Duelist's mark**, **Built**: the first cut of Passing Cut puts it on the nearest enemy it hits, and two small red blades show over him. For 8 s every hit on him, anyone's, ignores 10% of his defence, 5% on a boss. It is flat and never adds up: a second mark starts the 8 s again, and marking another enemy takes it off the first.

Today's monsters and the Warden have a defence of 1, so the mark adds about 0.1 damage a hit, 0.05 on the Warden. It starts to count when later monsters have more defence.

### Class balance

**Built** (D224). The Duelist's damage lead over the Guardian was 22 to 32% from level 3, by the balance audit's calculation. Three changes narrow it: one Crystal Flurry cooldown can no longer be halved twice, the pike combo is 9% faster, and Shield Bash's pike deals 28 instead of 20, so answering a block now beats the combo. Measured in the game, 40 s on a still target at level 4 in Tier 1 gear: Guardian 63.4 a second, Duelist 69.3, a lead of 9%. The Shield Bash is not in it, as nothing strikes him there. A small lead is meant: he has no shield. An automated test keeps it under 18%.

## Still being tuned

D140 marks several speeds and numbers as Claude's picks for playtesting, so expect them to move.
