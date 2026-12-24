# Critique of the plan, and what changed

A fresh sub-agent that had not seen the reasoning checked `plan.md` against the sources, code, measurements and pictures. It raised 20 points. I checked the main ones in the code and re-measured two of them.

## Changed

| # | Finding | Change |
|---|---|---|
| 1 | The Warden's health assumed level 5 and a tier 2 weapon. The first fight is at level 4, and that weapon is its reward. | Recalculated: 2,900, not 3,000. Level 4 row redone. |
| 2 | A finished combo halves Flurry's cooldown, so it comes about twice as often as I had assumed. | Flurry 74, not 88. The Duelist's lead stays about 7% instead of 16%. |
| 3 | I had invented the damage growth. Lior already approved a weapon ladder (D142), and the level table holds unused weapon ranges. | Growth now comes from those numbers. The +15% awakening (D117) is included. |
| 4 | The draw-call sum used savings that came later or belonged to no PR. | Shadow merging moved into PR 1. The sum is shown per PR. New enemy heads are built into the models, so they add no draws. |
| 5 | I blamed camps for the stutter, but it also happens where no enemy is awake, and iso was always measured first. | Re-measured with TERA first. The plan now says the cause is unknown. |
| 6 | The "region walk" teleports between spots. | Renamed. A real walked route is part of PR 1. |
| 7 | Missing: game references, what doesn't work per area, Shiori, cave light, quests, rarity leaves. | Added. |
| 8 | A stronger Shieldquake kills low-level cultists outright, and kills have no freeze. | Shown in the table. Q gets a 67 ms freeze on a kill. |
| 9 | Breakthrough had no hit strength, and combo freezes were cut without saying so. | Added. The combos keep today's freeze. |
| 10 | Other skills also deal less than the combo. | The plan says this is left as is, and why. |
| 11 | PR 2 missed files, two tests, two chapters and Lior's decision D128. | Added, and D128 is marked as a change. |
| 12 | Damage figures mixed raw and landed values. | Both are given. |
| 13 | The TERA camera result needed an angle the player controls with the mouse. | Re-measured at the player's own angle. New setup and targets, with the 0.9 m figure and an outline for hidden enemies. |
| 14 | There is no settings screen. | A small one is part of PR 3. |
| 15 | Some checks could not be done with the named tool. | Tools and pass rules corrected. |
| 16 | More shared files than `hero.gd`. | Phases 0 and 1 are now strictly one after another. |
| 17 | The worn-gear limits change without saying so. | Stated in decision 5. |
| 18 | The F key is taken. | Z, which is free. |
| 19 | Small overstatements. | Corrected. |
| 20 | Map and minimap were already decided. | D121 and D164 cited. |

## Rejected, in part

- **8, letting Q's damage fall so it doesn't kill in one cast.** Lior asked for "explosive and very strong", and it only kills outright at levels 1 and 2.
- **16, waiting with the warm shade until the new head exists.** It is small, helps at once, and the marking comes from a script that PR 9 can run again.
- **19, "base damage never grows".** I kept the point but wrote "base", because gear does add critical hits.

## Not verified by anyone

- That each enemy shadow costs one draw call. The code has one shadow mesh per enemy; PR 1 measures the saving.
- The 15 to 20 minute length for Tide Cave. It is an estimate.
- How any of this feels to play. All timings and captures were automated.
