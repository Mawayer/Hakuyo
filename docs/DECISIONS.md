# Decisions

One place to look up what has been decided. Add new entries at the bottom, numbered on from the last one. Never rewrite an old entry: a later one replaces it and says so.

- Only Lior decides open design questions. Each entry says who decided: **Lior**, or **Claude recommendation** (Lior can overrule it).
- The PR that applies a decision adds its entry.
- The design doc says how the game works now; this file says what was decided and when.

## D1 to D103 (Dec 13 and 14)

In [`AntigravityInbox/04_decisions.md`](../AntigravityInbox/04_decisions.md), with the reasons for D14 to D80 in [`09_open_questions_settled.md`](../AntigravityInbox/09_open_questions_settled.md). D14 to D80 and D83 are Claude recommendations; the others are Lior's.

Decisions made between D103 and D104 were not numbered. They are the **Decided** lines of [the design doc](Hakuyo-game-design.md) (the Guardian and Duelist classes among them).

## D104 and on

| # | Date | By | Decision |
| --- | --- | --- | --- |
| D104 | Dec 16 | Lior | Playtest notes: every basic attack is an area attack; the Guardian's guard is planted and turns with the cursor; rolls and the Step Back are invincible and pass through monsters; Breakthrough takes damage without stagger; a block makes the next Shieldquake faster, and without a block or combo it is slower; the Duelist's combo halves Twin Cross's cooldown. |
| D105 | Dec 16 | Lior | The Duelist's combat run swings its arms (Astra brief 09, option B). |
| D106 | Dec 16 | Lior | Names on screen: Wanderer (Fist Combo); Guardian (Guardian's Pike, Kite Shield; Thrust, Guard, Step Back, Shieldquake, Breakthrough); Duelist (Twin Blades; Blade Combo, Dash, Twin Cross, Passing Cut, Blade Spiral). Code ids keep the older words. |
| D107 | Dec 16 | Lior | Retire the sword-and-buckler hero, in small PRs. The unused Meshy clips in `hero.glb` stay until Astra has been asked. |
| D108 | Dec 16 | Lior (left the choice to Claude) | The Unwritten Crossing is removed together with the sword-and-buckler hero, with its ranged Crescent, art and sounds. The old `--autotest` and `--qa` suites go with them. |
| D109 | Dec 20 | Lior | The Duelist's Q is named **Crystal Flurry** (id `twin_cross`; it replaces Twin Cross, D106). Q comes out fast (skips its first 5 frames) only right after the last combo hit or after E, for all classes; the Guardian's block no longer counts, and Q has no slow speed. Q's cooldown reward moves to the 4th combo hit. |
| D110 | Dec 20 | Lior (picks made Dec 16, applied now) | Shiori: targetable with a Spirit Tether bar (at most 2 attackers; Boss 1 stays on the hero); at 0 Spirit she Reforms for 12 s (untargetable, no heals, instant refill on room clear). Guardian's Roar on R: 10 s cooldown, no MP. Tide Cave Casters in rooms 3 to 5 apply Burn (3%/s for 4 s). Tide Cave uses Dungeon Tier A+ stats in packs of 3 to 6 (7 with Shades). Arena hooks: `--shiori` and `N`. |
| D111 | Dec 21 | Lior | The Duelist takes Astra 30's attack poses (all eight clips, in the corrected version of cuts 1 to 3) and Astra 31's Frostleaf blade (appearance only). Timings, hit shapes and damage do not change. |
| D112 | Dec 21 | Lior | Shiori is **untouchable**: enemies never target or hit her. She has no Spirit bar, no 0-Spirit fade or Reform, no attacker cap, no flinch or evade, no hit barks and no Spirit Knit self-heal. Guardian's Roar is a plain taunt. This replaces the part of D110 about Shiori being targetable and her Spirit; the rest of D110 stands. Her healing of the hero is unchanged. The same change fixes her follow: she no longer backs away from the hero and no longer sticks at the arena edge (`Deliverables/design/shiori-follower/follow-fix.md`). From Astra pack 33 the heal leaves and the off-screen speech line are used; its Spirit-0 exit (`Spirit.res`, `SpiritFade.gdshader`) is not. |
