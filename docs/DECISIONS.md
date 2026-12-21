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
| D113 | Dec 21 | Lior (voice call) | Combat tuning pass, for playtest. Q fast entry and the combo continue for **0.8 s** (Q was 0.35 s; a swing now keeps its combo after it ends, Guardian and Duelist). **Space cancels any skill** in progress (Q, E, R, Guardian's Roar) into the Roll, Dash or Step Back, if a charge is ready. Guardian Step Back keeps its 0.48 s and recharges in **4 s** (was 1.5 s). Monsters push apart and ring the hero. Guardian's Roar has a slow wind-up (shout at 0.5 s), a larger shockwave and turns every enemy in range to the hero. Blade Spiral: radius **1.86 m** (+20%), two turns, each enemy hit twice. Blade Spiral and Roar cool down for **8 s**, or **4 s** within 0.8 s after E or a last combo hit. The Guardian's block stops every boss attack, the red Bell Slam included (it replaces the unblockable slam of the Boss 1 design; the slam stays red and still lands through the post-hit invulnerability). Nothing the player does staggers a boss (replaces the Bell Warden's D55 short stagger; D55's slow resistance stands). Duelist roll recharge **4.5 s** (was 2.25 s). Every monster attack winds up **0.1 s** longer. |
| D114 | Dec 21 | Lior | Astra 34 is applied: the Duelist's new sword grip (drawn pair only), four cuts swung from above, the two-beat Passing Cut, two grounded Blade Spiral turns and the Guardian's Roar wind-up (plant F17, shout F30, finish F60). Clip lengths and every hit frame stay as they were. The Passing Cut now strikes twice, left blade on F5 and right blade on F13 after the stop, sharing its former 24 damage as 10 + 14; the push and stagger come with the second beat. The Blade Spiral's push comes with its second turn, so an enemy at the edge is still in reach for the second hit. The Roar leaves an enemy that is already winding up alone. |
