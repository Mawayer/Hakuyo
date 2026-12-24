# 4. Combat systems

Everything here is **Built** in the arena unless marked.

## Damage

**Damage = the hit's number × growth × crit − defence**, never below 30% of the hit before defence (**Built**, D224), and never below 1. The hero's and monsters' hits are fixed; only the boss rolls. The roll on every hit that D48 planned for the campaign is dropped, **Built** (D200).

| Value | Hero | Monster |
| --- | --- | --- |
| Crit chance | 3% | 3% |
| Crit damage | 1.25× | 1.25× |
| Defence | 1, or 4 with a shield | 1 |

**Built** (D147, D177, D224): the Guardian's shield gives 2 and his Tier 1 Armor 1, so his total in the story is 4. In the arena a shield brings the total to at least 4 without armor. The shield used to give 3, and small hits on him fell to 1. Worn gear also raises max HP, crit and the guard meter; the numbers are in [chapter 5](05-progression.md).

A potion heals half its amount at once and the other half over 5 s, and all of them share a 15 s wait, **Built** (D210). A hit doesn't stop the second half; death does. The Seafoam Draught also puts out Burn, at once.

Defence counts on every hit, so many small hits lose more than one big hit. Crystal Flurry's last hit always crits. That is why Flurry's rapid cuts of 2 showed as 1 each; they deal 5 now, 4 after defence (D192, **Built**).

Growth comes from the hero's level and weapon (D193, **Built**, [chapter 5](05-progression.md)). Combo hits it takes to fell a cultist of your own level:

| Level | Cultist HP | Guardian | Duelist | One Shieldquake |
| --- | --- | --- | --- | --- |
| 1 | 48 | 3 | 4 | 60, falls |
| 2 | 62 | 3 (was 4) | 5 | 69, falls |
| 3 | 78 | 4 (was 5) | 6 | 74 |
| 4 | 95 | 4 (was 6) | 6 (was 8) | 84 |

**Planned** (agreed Dec 24):

| What | On `main` | Planned |
| --- | --- | --- |
| Potions | Heal a flat amount, half at once and half over 5 s; 15 s wait (D210) | Small 30% of max HP, medium 40%, large 50%, Seafoam Draught 40% |

The two halves and the 15 s wait are **Built** (D210). Healing by percent isn't.

## Guard meter

Only the Guardian has one. A blocked hit costs no HP; its damage comes off the meter instead.

| Rule | Value |
| --- | --- |
| Size | Same as max HP with the Tier 1 shield. Later shields raise it, see [chapter 5](05-progression.md) |
| Cover | 120° in front. Hits from outside it land in full |
| Starts refilling | 2 s after you lower the shield |
| Full again | 4 s later |
| When it empties | Guard breaks: 0.5 s stagger |
| Can block again | At 30% |

There is no timed perfect block and no parry. Any blocked hit opens Shield Bash for 3 s and puts it on the combo button (D171).

## Staying safe

| Source | Safe for | Against the red slam |
| --- | --- | --- |
| Wanderer's Roll | 0.40 s, the whole move | Works |
| Duelist's Dash | 0.60 s, the whole move (**Built**, D173) | Works |
| Step Back | 0.68 s, the whole move (**Built**, D173) | Works |
| Leaping Slash | 0.85 s | Works |
| Just after being hit | 0.8 s | **Doesn't work** |
| Guardian's raised shield | While it holds | Works, and drains the meter |

Being hit staggers the hero for 0.32 s, or longer if the hit says so (0.45 s for the red slam). The Guardian is staggered as often but only 0.6× as long: 0.19 s, and 0.27 s for the red slam (**Built**, D173). Neither has super armour in basic attacks, but no skill can be staggered (**Built**, D185). You can evade out of the last 40% of it, but not out of a broken guard.

## How hard a hit feels

**Built** (D201). Every hit of the hero's has one of three strengths. Damage, reach and stagger are separate.

| Strength | Hits | Freeze on screen | Camera push | Zoom |
| --- | --- | --- | --- | --- |
| Light | First two combo hits, Blade Spiral, first Passing Cut, first two of Breakthrough | About 50 ms (Guardian's combo up to 80) | 3.5 px | None |
| Heavy | Last combo hit, second Passing Cut, last of Breakthrough, Shield Bash, Roar, Leaping Slash | About 85 ms | 9 px | 3.5% |
| Explosive | Shieldquake, Crystal Flurry's fan | About 115 ms, 67 ms on a kill | 18 px | 5% |

- The camera moves the way the blow goes, and down for Shieldquake, the Roar and Leaping Slash's landing. Pixels are counted on a 1080-line screen and are the same in both cameras.
- Only an explosive kill freezes the game. Any other kill pauses nothing.
- Crystal Flurry's ten quick cuts have no strength: no freeze, push or zoom.
- A hit lights the edge of whoever it struck for 0.05 s, so the pose stays readable.
- Hits **on** the hero shake the camera instead of pushing it.
- **New hits pick a strength** (`HitInfo.land_as()`), never their own numbers. They live in `scripts/actors/impact.gd`, and `tools/perf/feel_probe.gd` measures them.

## Status effects

| Effect | Rule | State |
| --- | --- | --- |
| Slow | 40% for 3 s. Half as strong on bosses | Planned. Nothing applies it yet |
| Stun | 1.5 s from Shieldquake, 0.6 s from Shield Bash | Built |
| Burn | 3% of max HP per second for 4 s. Shiori cleanses it | Coded. Only cinder casters cause it, and only tests spawn those |

Applying one again refreshes it; it never stacks. The Burn badge is Built; icons for slow and stun are Planned.

## Aim and targeting

- No lock-on.
- Basic attacks get a little aim help on enemies within 3 m: up to 15° over the shoulder, or 25° in the default camera's full mouse-aim mode. The default mode has none.
- Area skills respect solid cover.

## Movement

2.1 m/s in combat. The hero reaches full speed and stops in under 0.1 s, and turns at 720° per second. No jumping. He keeps his weapon drawn for 5 s after the last action.

**Combat stance: Built** (D185). It starts when he attacks, uses a skill, blocks, uses Step Back or Quickening, or is hit. A monster coming close or winding up doesn't start it, and neither does a boss's move. The Duelist's Dash starts it only when he runs into a living monster, so he can also use it to hurry. The Wanderer's Roll never does.

## Monsters

**In the arena you only meet the cultist, unless you spawn others.** The `T` spawner makes the real caster and summoner (**Built**, D203), though that summoner calls no shades; its "Dungeon Boss" is a stand-in that swipes like a cultist. All kinds below but the cinder caster meet you on the Dusk Coast (D186).

![Astra's Region 1 monsters: Breaker Crab, Tide Cultist, Tide Caster, Cinder Caster, Tide Summoner, Bound Shade, Tide Elite and the Bell Warden.](img/monsters.jpg)

| Monster | Height | What it does | In the game |
| --- | --- | --- | --- |
| **Tide Cultist** | 1.15 m | Chases, crouches with a glowing raised fist, lunges | Built |
| **Tide Caster** | 1.15 m, 1.4 m with his tall split hood | Throws a violet bolt | Built, on the island. Hood and flying bolt **Built** (D196, D203) |
| **Cinder Caster** | 1.15 m | An orange bolt that burns. Tide Cave rooms 3 to 5 | Coded, tests only, on the caster model |
| **Tide Summoner** | 1.15 m, 1.5 m with his bell frame | Calls Bound Shades: 2 at a time, 4 in its life. Throws bolts too | Built, on the island. Bell frame **Built** (D196) |
| **Bound Shade** | 1.15 m in Astra's model | Fast and weak. No EXP or coins | Built, on the island |
| **Tide Elite** | 1.38 m | Only third hits and skills stagger it. Triple EXP | Built, on the island |
| **Breaker Crab** | 0.72 m | Wide claw snap. A wild animal, so no white leaf | Built, on the island |

### How a cultist fights

| Step | Value |
| --- | --- |
| Notices you | Within 7 m, then a 0.45 s pause |
| Chases | 2.1 m/s |
| Winds up | **0.8 s**: crouched, left fist raised, violet light growing |
| Strikes | Lunges up to 1.1 m, hand reaches 0.93 m from where it began |
| Danger area | From 30° on one side to 45° on its left |
| Recovers | 0.75 s, then 0.5 s before the next attack |
| After being staggered | Immune to stagger for 0.6 s, except from third hits, Shieldquake, Shield Bash and Blade Spiral |
| After spawning | Can't be hurt for 1 s |

The body is the warning; the floor marking confirms it.

**In a group:** cultists push apart and spread around you. In dungeon packs only 1 or 2 may attack at the same time; in the arena all of them can. Never more than 12 enemies at once.

### How a caster fights

**Built** (D203). ![The caster's tall split hood and the summoner's bell frame; their lanes, and their bolts in flight.](img/cultists.jpg)

| Step | Value |
| --- | --- |
| Throws from | Up to 5.8 m away |
| Winds up | 0.8 s. The floor shows the lane the bolt will fly down, 7 m long and 0.7 m wide; it turns with you until he throws |
| The bolt | 9 m/s, straight: 0.57 s to reach you at 5.8 m. A step aside is enough |
| What stops it | A raised shield, a wall or a pillar, and the caster's death. A dodge goes through it |

A bolt never throws its caster back when it is blocked, as a blocked swipe does with a cultist.

### Health and damage by place

**On the island** (Built), each camp has a level from 1 to 4:

| Cultist | Level 1 | Level 2 | Level 3 | Level 4 |
| --- | --- | --- | --- | --- |
| HP | 48 | 62 | 78 | 95 |
| Damage | 5 to 7 | 6 to 8 | 7 to 10 | 9 to 12 |

The other kinds take a share of the cultist's at the camp's level.

| Kind, on the island | HP | Damage |
| --- | --- | --- |
| Caster | 0.79× | 1.0× |
| Summoner | 1.05× | 0.9× |
| Breaker Crab | 0.8× | 0.9× |
| Elite | 2.0× | 1.3× |
| Bound Shade | 0.42× | 0.6× |

| | Arena test values | Tide Cave (level 4) |
| --- | --- | --- |
| Cultist | 160 HP / 14 | 95 / 9 to 12 |
| Caster | 110 / 11 to 14 | 75 / 8 to 10 |
| Summoner | 150 / 10 to 13 | 100 / 7 to 9 |
| Bound Shade | 60 / 7 to 10 | 40 / 5 to 7 |
| Elite | 280 / 17 to 21 | 190 / 12 to 15 |

In the arena the cultist has 160 HP; the spawner's caster has 128, its summoner 160 and its boss stand-in 800. The test packs' cultist has 140 HP and hits for 13 to 17.

**Planned:** Tier B monsters (level 5) with 50 to 70 HP, hitting for 6 to 9, and Tier C (level 8) with 100 to 140 HP, hitting for 10 to 14. Tier B is weaker than the island's level 3 and 4 camps, so both need new numbers, to be tuned.

## Boss: the Bell Warden

2.40 m tall, bare clawed gauntlets, in a 16 × 16 m arena. **Built in the arena** (`B`).

| | Campaign | Arena test | Hard |
| --- | --- | --- | --- |
| HP | 4,200 | 2,700 | 6,720 |

**Built** (D224; changes D128 and D192): the story's HP went from 1,800 to 2,900 with the hero's damage, and to 4,200 so the fight lasts 2 to 3 minutes. Hard is 1.6 times Easy. His size, reach and timing are as they were. Medium is **Planned**.

| Attack | Warning | Damage | Shape | Rest after | Cooldown |
| --- | --- | --- | --- | --- | --- |
| Claw Sweep | 0.90 s | 8 to 12 | 2.0 m, 135° | 0.90 s | 1.5 s |
| Twin Toll Reap (from 75% HP) | 0.95 s, second +0.55 s | 8 to 10, then 12 to 15 | 2.1 m, 150°, then 2.3 m, 190° | 1.15 s | 5 s |
| Sea-Gate Lunge | 1.00 s | 11 to 14 | Lane 1.4 × 4.2 m | 1.00 s | 6.5 s |
| **Crimson Bell Slam** (red) | 1.30 s | 22 | Ring, 4.42 m | 1.20 s | 10 s, then 8 s in phase 2 |
| Echoing Toll (phase 2) | 1.05 s, echo +1.30 s | 9 to 11 each | Rings of 2.8 and 2.2 m | 2.15 s from the first strike: he stays planted through the echo | 11 s |

| Rule | Value |
| --- | --- |
| Phase 2 | At 45% HP. A harmless bell wave pushes you back and your weapon awakens for +15% damage (in the story only on the first clear, D224). It takes 2.2 s; he can't be hurt for 2.0 s |
| Speed | 1.8 m/s, then 2.0 |
| Stagger | Nothing the player does staggers a boss |
| Ring attacks | At least 2.5 s apart |
| Escaping the slam | You can't outrun it from close up. Evade through it, or block as the Guardian |

He is slow, heavy and fair: every attack is readable, and none can be interrupted.

**You can hear which blow it is** (**Built**, D205): every one winds up with his bell, and each lands with a sound of its own ([chapter 11](11-audio.md)). The isometric view keeps the two of you and his warnings on the screen ([chapter 8](08-camera-and-controls.md)).

### In the story

**Built** (D186, D188). At the Sea-Gate he has the campaign's HP, or on Hard 1.6 times that and 35% more damage. The first time he reaches zero he kneels instead of falling, until you tell him the boat is in ([chapter 6](06-dungeons-and-difficulty.md)). Outdoors his bell makes every walker stop and bow ([chapter 2](02-world-and-map.md)).

### Later bosses

| Boss | Level | HP | Swipe | Red slam |
| --- | --- | --- | --- | --- |
| Lantern Abbot | 7 | 8,000 | 11 to 16 | 30 |
| Many-Masked | 9 | 11,000 | 13 to 19 | 34 |

**Planned.** The HP is the balance audit's, for the damage a hero deals at that level (D224); the rest is first-model numbers. Boss fights should last 2.5 to 4 minutes, and a red slam should cost about 30% of the hero's HP.
