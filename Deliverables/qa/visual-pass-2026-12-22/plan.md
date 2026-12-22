# Visual pass, 22 December 2026: what is weakest and what gets built

State recorded: `main` at 3a711b3, arena, real gameplay filmed by `tools/visual_film.gd` in the normal
(iso), TERA and a close camera. The close camera exists only in the film tool, to judge poses.

How to read the numbers: *planted-foot slide* is how fast the foot on the floor moves while the body
travels (0 = perfect, equal to the body's speed = pure gliding). *Pop* is the largest turn of one bone
within one 1/120 s tick. Both are measured on the live character, not on the clip.

## Ranking (worst first)

| # | What | Evidence | Before |
|---|---|---|---|
| 1 | **Cultist wind-up can't be read.** For 0.8 s he stands almost as in idle; only the floor shape warns. | Wind-up is the clip's first 0.2 s stretched four times | [close](before/attack_close.gif), [iso](before/attack_iso.gif) |
| 2 | **Shiori glides.** Toes never come nearer than 13 cm to the floor, she trails behind the hero and turns her back on him while moving. | lowest toe 0.136 m; walk and run are the same float clip | [close](before/shiori_close.gif), [iso](before/shiori_iso.gif) |
| 3 | **Hits are hidden by a full white flash.** The frame that should show the reaction is a blank silhouette, on the hero too. | `flash` mixes to pure white over the whole model | [close](before/hit_close.gif), [hero](before/hero_hurt.gif) |
| 4 | **The cultist's strike slides.** He travels 1.1 m in 0.14 s on standing feet. | slide 4.18 m/s at 4.26 m/s body speed | [close](before/attack_close.gif) |
| 5 | **After an attack, everything freezes.** Cultist recovery and idle are a held frame with a small scale "breath". | idle clip plays at speed 0 | [close](before/attack_close.gif) |
| 6 | **The Bell Warden glides and hangs.** The robe hides his feet, so his stiff body is what reads as gliding; claw and slam snap to idle right after the hit. | claw: pose unchanged 47-50% of the time, pop 22 degrees | [claw](before/warden_claw.gif), [slam](before/warden_slam.gif), [walk](before/warden_walk.gif) |
| 7 | **Casters and summoners shuffle.** Walk and run are blended out of step. | slide 1.09 at 1.03 m/s, 1.24 at 1.24 m/s; `loco_phase` missing | [iso](before/casters_iso.gif) |
| 8 | **Hit reaction has no direction and pops.** The same small bow from every side. | pop 23-25 degrees; death pop 31 | [hit](before/hit_close.gif), [death](before/death_iso.gif) |
| 9 | **Hero start and stop.** Good in steady motion, but the arms snap when setting off and the feet slip during starts. | pop 26 degrees, average slide 1.1 m/s at 1.8 m/s | [close](before/hero_walk.gif) |

## Build order: one PR per area

1. **Shiori on her feet** (2). Walk, run and stance on the floor, a place at the hero's side, eyes on him.
   Brings the clip baker the next PRs use.
2. **Cultist attack** (1, 4, 5, 7). Real wind-up, a stepping strike, a follow-through and a living idle.
   The damage tick and reach stay where they are.
3. **Hits** (3, 8). A flash that keeps the pose visible, a reaction away from the blow, no pops into hurt or death.
4. **Bell Warden** (6). Weight in the walk, claw and slam that follow through.
5. **Hero start, stop, hurt** (9). After the class-attacks PR is merged, because it also edits `hero.gd`.

## Done

**1. Shiori** ([close](after/shiori_close.gif), [iso](after/shiori_iso.gif), [TERA](after/shiori_tera.gif), [heal](after/shiori_heal.gif); before: [heal](before/shiori_heal.gif)).

| | Before | After |
|---|---|---|
| Lowest toe above the floor | 0.136 m | 0.02 m |
| Planted-foot slide while walking straight | floats | 0.14-0.34 m/s (measured before the last tweaks) |
| The same, averaged over a take full of turns and stops | floats | 0.74-0.80 m/s at 1.37 m/s |
| Heal | arms up, cut off before they open | one gesture, arms open on the frame the heal lands |

Still visible: her feet slip for a moment when she changes direction, wide steps open the skirt's hem,
and she can cross in front of him when he turns straight back.

**2. Cultist attack** ([iso](after/attack_iso.gif), [TERA](after/attack_tera.gif), [close](after/attack_close.gif), [casters](after/casters_iso.gif), [pack](after/pack_iso.gif); before: [iso](before/attack_iso.gif), [TERA](before/attack_tera.gif), [close](before/attack_close.gif), [casters](before/casters_iso.gif), filmed again at the same zoom).

| | Before | After |
|---|---|---|
| Wind-up (0.8 s) | stands as in idle | crouches, left fist up, a violet light growing in it |
| Foot slide in the attack take, iso / close | 4.14 / 3.93 m/s | 2.47 / 2.15 m/s |
| Foot slide while chasing 10-45 degrees off his facing | 0.70 m/s | 0.38 m/s |
| Where he looks as the hand hits | 127 degrees away from the hero | 50 degrees, and turning back |
| Recovery and stance | a held frame | bent over from the swing, then a low swaying stance |
| Largest turn of a bone in one tick, attack take | 14 degrees | 24 degrees (his leg, in the hop of the strike) |

Still visible: his feet slip in the first and last step of a walk, and after the lunge his hood covers part of the hero for about a second.

## Not in this pass

The hero's attacks, skills and combat timings (another session), new models, and anything that costs credits.

**3. Hits** (cultist [iso](after/hit_iso.gif), [close](after/hit_close.gif), [death](after/death_close.gif); hero [iso](after/hero_hurt_iso.gif), [close](after/hero_hurt_close.gif); before: [iso](before/hit_iso.gif), [close](before/hit_close.gif), [death](before/death_close.gif), [hero iso](before/hero_hurt_iso.gif), [hero close](before/hero_hurt_close.gif)).

| | Before | After |
|---|---|---|
| Hit flash | a blank white shape | lit up from the edges in, folds and pose stay readable |
| Reaction | the same small bow from every side, toward a frontal blow | the body bends away from the blow, then swings back |
| Largest turn of a bone in one tick: cultist hit / death / hero hit | 21 / 31 / 29 degrees | 20 / 11 / 21 degrees |

Every blow shows on the body, also one that doesn't stagger, except during the strike itself, so the hand still goes where it was measured.
Still visible: the hero's flash is close to white in the normal camera, because his hair and coat are light.

**4. Bell Warden** (walk [close](after/warden_walk_close.gif), [iso](after/warden_walk_iso.gif); claw [close](after/warden_claw_close.gif), [iso](after/warden_claw_iso.gif); slam [close](after/warden_slam_close.gif), [iso](after/warden_slam_iso.gif); before: walk [close](before/warden_walk_close.gif), [iso](before/warden_walk_iso.gif), claw [close](before/warden_claw_close.gif), [iso](before/warden_claw_iso.gif), slam [close](before/warden_slam_close.gif), [iso](before/warden_slam_iso.gif)).

| | Before | After |
|---|---|---|
| Chase | mostly the run clip in slow motion on a stiff body | a walk: drops onto each foot, rolls over it, swings the other shoulder; dust and a faint tremor per step |
| Turning on the spot | pivots like a statue | takes steps |
| Claw | an arm swings, then he snaps to standing | rears back, throws his body through the hit, hangs, straightens up |
| Slam | snaps up right after the hit | stays down and rises through his recovery |
| Pose unchanged in the claw / slam take | 47-50% / 32-33% | 21-23% / 10-11% |

Still visible: his feet slide under the robe as much as before (about 1.6 m/s, hidden by the hem), and after the claw he hangs close over the hero.

**5. Hero start, stop and turning back** ([close](after/hero_walk_close.gif), [iso](after/hero_walk_iso.gif); before: [close](before/hero_walk_close.gif), [iso](before/hero_walk_iso.gif)).

Largest turn of one bone in one tick (1/120 s), from a deterministic probe that has since been removed; steady running is 11-12 degrees.

| | Before | After |
|---|---|---|
| Setting off | 26 | 13 |
| Turning back on himself (12 stride phases, 0-12 ticks between the keys) | 32 | 14 |

Also new: his chest tips with the momentum on a start, a stop and a turn-back, and he settles into the stance over 0.2 s. Speed, acceleration and every attack are unchanged.

Still visible: his feet slip while he sets off and stops, as before (about 1.1 m/s on average). He reaches full speed in 0.07 s, faster than any step; only slower acceleration would cure it, and that would change how the controls feel.
