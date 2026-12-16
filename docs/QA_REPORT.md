# ChibiValley QA / UAT report: hero, monster, combat

> Historical record. The `--qa` harness and `--autotest` described here were removed in December 2026 (DECISIONS.md D108).

Date: 2026-12-13. Build: revision 3 (`8af4a21`) plus the fixes in this report.

## How it was tested

**New `--qa` mode** (`scripts/core/qa_run.gd`):

```
run_game.bat -- --qa                              all scenarios + 60 s soak + 30 s monkey
run_game.bat -- --qa --qa-only=moves,telegraph    just some scenarios
run_game.bat -- --qa --qa-soak=600 --qa-monkey=300
run_game.bat -- --qa --qa-only=film --qa-film=<dir>   film the UAT sequences (PNG frames)
run_game.bat -- --qa --qa-only=gaitcal            measure the gait clips' ground speeds
```

It drives the real game: real inputs, real AI, real physics at 120 Hz. Checkers run on every physics tick. Results go to `qa_last.txt`: every finding with its severity, how often it happened, and the state of both actors at the worst moment.

**Per-tick invariants (hero and monster):**
- no NaN; inside the arena; no position pops;
- bodies don't overlap except mid-roll;
- no stuck states; `time_scale` recovers;
- HP stays in range; no damage while invulnerable;
- one hit per swing or swipe;
- sword in the hand or on the back, never both.

**Animation detectors** (bone positions in actor space, every tick):
- pops: one-tick jumps far above the bone's normal speed;
- self-clipping: blade against head and torso, shield against torso and head, hands against head;
- planted-foot sliding, feet sinking, both feet off the floor.

**Coverage**

| Area | Scenario | What it does |
|---|---|---|
| Hero moves | `moves` | Each cut, punch, block + recoil and roll alone: closest blade / shield / hand to own head and body, foot slide |
| Transitions | `transitions` | Every pair: move, attack (chains), roll cancel, block in/out, hurt in/out, calm↔combat, draw / sheath |
| Inputs | `inputs` | Attack / roll / block pressed at 10 points of each attack, plus block, roll and hurt (109 trials) against the cancel rules. Also mashing, block + attack held, inputs while dead |
| Blocking | `block_matrix` | Real monster swipes at a blocking hero: 2 distances × 3 spots × 8 facings. Result checked against the hand's path vs. the shield disc |
| Roll | `roll` | I-frames first and last tick, rolling into / through the monster, into walls and corners |
| Hits | `hits` | Each sword cut and punch vs. the monster at 12 angles × 3 distances. Hit ⇔ the swept blade really touched. Also stagger lock and combo counter reset |
| Floor warning | `telegraph` | Hero standing on a 13 × 7 grid around a real swipe: hit outside the warning = bug |
| Monster AI | `ai` | Corners, hero behind it, turning jitter, chase |
| Death | `death` | Hero dying in each state, then restart |
| Frame rate | `fps` | Roll distance, combo hits and block result at 20 / 30 / 60 / 144 fps / uncapped |
| Soak | `soak`, `monkey` | 10 min autopilot + 5 min seeded random input (god mode off: dies and restarts). Node, orphan, object and memory counts every 30 s |
| Visual UAT | `film` | 7 real-time sequences at the closest zoom, before vs. after (`docs/qa/*.gif`) |

## Results in short

- Stability: 10 min autopilot plus 5 min random input. Node count flat (347), 0 orphans, object count ±4, memory flat (74.1–74.2 MB). No stuck states, NaN or out-of-arena positions. Hit stop always recovered; no damage while invulnerable.
- Bugs open: 0. 11 issues fixed (3 bugs, 8 glitches), each with a regression check (6 new autotest checks; the rest in `--qa`). Open design points are listed below for your decision.

- Floor warning: 0 hits from outside it (59 hits inside, 6 cells at the far edge warned but not reached).
- Inputs: 109 timing trials, 0 eaten, 0 illegal.
- Frame rate: identical outcomes at 20 / 30 / 60 / 144 fps and uncapped (roll 1.54 m, 3 combo hits, swipe blocked).
- Stagger lock: none. With the hero attacking non-stop for 12 s, the monster is in hurt 61% of the time and still attacks 9 times.

## Findings

Severity:
- **bug**: wrong outcome;
- **glitch**: visible animation fault;
- **design**: works as built, but is a weak point.

### Fixed

| # | Severity | Finding | Evidence / repro | Fix | Regression check |
|---|---|---|---|---|---|
| 1 | glitch | Pose baker: body offsets (hips drop / step, twist, lean, head, feet) were missing from a move's first key. They jumped in at the second key: `shield_block` held the hips for 0.1 s, then dropped them 4 cm in one frame | Probe of the baked Hips track: 41.96 flat until 0.10 s, then 41.16 at 0.12 s | `_resolve` fills missing offsets with 0; `_sample` interpolates every field of both keys | `--qa` transitions (pop detector) |
| 2 | glitch | Transition pops: starting a move during a cross-fade dropped the blended pose (hero hips up to 0.17 m in a tick). The monster's idle↔walk switch snapped (feet up to 0.27 m) | `--qa-only=transitions` | `CharacterVisual` now blends from a snapshot of the pose on screen (after the tree, before the hit checks), so any interruption is smooth | autotest "monster idle -> walk blends"; `--qa` transitions |
| 3 | bug | The last 0.05 s of the roll could be hit while the hero still visibly rolled | `--qa-only=roll`, hit at the last DASH tick | The whole roll (recovery included) is invulnerable | autotest "a hit on the roll's last tick is evaded" |
| 4 | glitch | Attack start snapped the facing up to 180° in one tick (attacking behind you) | facing-snap detector, 89°+ in one tick | New swings turn at 2400°/s (180° in 0.075 s); turning rules after that are unchanged | autotest "a swing behind turns in 0.12 s without a snap" |
| 5 | glitch | Overhead chop (hit 3): during the wind-up the blade flipped through the hero's own body and head. Two keys asked for almost opposite blade directions | `moves`: blade 7 cm into head and body | Two new keys route the blade up the outside of the right arm; raised hand moved off the head. The baker now warns when the blade turns > 70° in one frame | `--qa-only=moves`: head +2 cm, body +13 cm clear |
| 6 | glitch | Sword cuts: the feet slid 0.35–0.49 m on the floor during the lunge | `moves` foot slide | Hand-made moves can have their own `feet=` step track (new in the baker). The front foot steps in while lifted and the rear foot stays planted, then follows | `--qa-only=moves`: 0.07–0.14 m |
| 7 | glitch | Running and chasing foot skating. The gait clips played at about half the rate their ground speed needs: hero planted foot moving 1.37 m/s at 3 m/s; monster 1.2 m/s at 2.1 m/s, its walk clip can't go that fast | `--qa-only=gaitprobe` | Reference speeds measured (`--qa-only=gaitcal`) and set in `assets.cfg`. The monster now blends walk → run by speed | autotest "hero jog / monster chase: planted foot moves …" (hero 0.34, monster < 0.2 m/s) |
| 8 | glitch | Chop follow-through: blade 3 cm into the hips | `moves` | End pose a little further forward | `--qa-only=moves` |
| 10 | bug | Punches could land while the fist was still pulling back, wind-up included, sometimes behind the hero's own body. Their measured hit windows took any fast fist motion, and a punch's pull-back is as fast as the blow (punch1 window 0.575–1.0 s, so the strike was only part of it) | `hits`: "damage without the fist touching the body", punch1 at 180° (behind) | `--measure-hits` gives punches only the outward part of the motion: punch1 0.70–0.80, punch2 0.433–0.542, punch3 1.042–1.25 s | `--qa-only=hits`; autotest punch hit / miss checks still pass |
| 11 | bug | The blade was hit-tested one tick behind where it is drawn: the sweep ran before the lunge step, so a cut tested 3–7 cm short or offset. Point-blank chops landed where the drawn blade never touched, and contact sparks sat a few cm off the blade | `hits`: "damage without the blade touching the body", sw_cut3 at 0.72 m | The hero's blade sweep now runs after the tick's movement | `--qa-only=hits`: 0 unexplained hits |
| 9 | glitch | Respawn: the monster appeared lying down and blended up to standing in 0.15 s (a visible pop, feet 0.06–0.24 m through the floor) | 5 min random-input soak: "foot sinks into the floor" | Respawn cancels the blend: it appears standing, inside the spawn puff | autotest "respawned monster stands at once" |

Hit windows were re-measured (`--measure-hits`) after the re-bake:
- sw_cut1: arc centre −31°;
- sw_cut2: −18°;
- sw_cut3: 27° arc centred −11°, so the hero still faces the target while chopping.

### Open: design recommendations (not changed, your call)

| # | Severity | Finding | Recommendation |
|---|---|---|---|
| D1 | design / glitch | The monster's 1.1 m attack lunge slides its planted feet about 1.2 m (the imported attack clip has no step) | A lunge / leap attack clip, or about 0.6 m of lunge with the reach made up by the swipe |
| D2 | design / glitch | Blocking while moving (35% speed) and the block pushback slide the feet (0.2–0.6 m): there is no shield-walk animation | **Done in revision 4:** blocking now means standing still, with no pushback. The remaining "slides in block" lines are the hero's knock-back from an *unblocked* hit while the shield is up, and the block's own crouch |
| D3 | glitch (minor) | The imported roll tumbles the shield arm and hand through the head and the blade 4–7 cm through the body, for 2–3 frames. Hard to see at speed (`roll_block` GIF) | A hand-made roll with the arms tucked |
| D4 | glitch | Unarmed punches slide the feet 0.3–0.9 m: big lunges (up to 0.85 m) on imported clips with no step | Shorter unarmed lunges, or hand-made punches with step tracks like the sword cuts |
| D5 | design | When the lunge is blocked by the monster's body (attacking point-blank), the step track still moves the feet, so the rear foot drags about 0.3 m | Scale the foot step by the distance actually travelled (runtime foot lock) |
| D6 | design | "Ghost passes": at 0.72 m the wind-up or follow-through visibly passes through the monster without damage. Cut 1: 3 of 36 cells; cut 2: 1; cut 3: 5; punches 5 / 5 / 1 (the punch wind-up now no longer hits, see #10). The hit window is strict on purpose | Fine for fairness. If it reads wrong, widen the windows by about 1 tick at each end |
| D7 | glitch (minor) | Jogging with the sword drawn, the blade sits 1–2 cm into the thigh | **Done in revision 4:** in the combat stance the upper body keeps the combat idle's guard while the legs jog, so the sword stays out in front |
| D9 | design | The roll turns the hero to its direction instantly (up to 180° in one tick) | The usual action-game choice. A 2–3 tick turn would read softer but delays the dodge |
| D10 | info | Starting an attack out of a roll (allowed late in the roll) blends from the tumble, so for about 0.05 s the feet are off the floor and the shield is near the head | Expected with a 0.08 s blend from a tumble |
| D11 | glitch (minor) | Jogging (between walk and run speed), the planted foot still slips 0.3–0.7 m/s, down from 1.37. Walk and run are mixed and their steps don't line up perfectly | A dedicated jog clip, or runtime foot locking |
| D12 | info | The monster's swipe has the same one-tick test lag as #11 (its hand is tested about 6 cm behind its lunge). Left as is: the floor warning and the measured swipe reach are tuned to it, and moving it pushed hits 6 cm past the warning | If changed, re-measure the swipe and the warning together |
| D13 | glitch (minor) | The monster slides with planted feet while knocked back, pushed by the hero, or standing in idle while its body still moves (up to a few metres over a long shove in the random-input run). Its entry into hurt can also jump a hand about 3 cm in one tick | A knock-back / stagger clip with steps; the hurt entry is within the blend |
| D8 | info | The block matrix finds 16 cells where the blocked/hit result depends on the tick order between the shield disc and the body (the hand touches both within 2 ticks) | Expected at the disc's rim |

### Harness false alarms (checked and closed, not game bugs)

- "Hit from outside the warning": the check ignored the wind-up turn, which turns the warning with the monster. Measured at the swing's start: 0.
- "Damage without the blade touching": the game sweeps the blade between ticks (it moves up to 0.4 m a tick); the check now does too.
- "Mash breaks the combo order", "dash acted on late", "combo counter not reset": a double count, a tick-boundary rounding, and a wait shorter than 1.6 s plus hit stop.
- Pops and slides at scripted teleports, restarts and respawns: the monitor now looks away for a few ticks.
- "Monster foot sinks into the floor" (58,000 ticks): after a restart the checker re-measured the feet's rest height while the monster was already walking. It now keeps the first measurement.
- "One monster swipe hit twice" during rolls: an evaded hit was counted as a hit.

## Soak

| Run | Length | Nodes | Orphans | Objects | Static memory | Notes |
|---|---|---|---|---|---|---|
| Autopilot (god mode) | 600 s | 347 → 347 | 0 | 2576 → 2578 | 74.1 → 74.1 MB | Monster killed and respawned throughout |
| Monkey (seed 1234, god mode off) | 300 s | 346 → 346 | 0 | 2577 → 2585 | 73.7 → 73.7 MB | 1 death and restart. Random moves, attacks, rolls, blocks and aim |

Samples were taken every 30 s (in `qa_last.txt`). No growth; the object count moves ±4 with live effects.

## Visuals

`docs/qa/<sequence>_before_after.gif`, before (`8af4a21`) left, after right, at the closest zoom:
- `combo`, `punches`, `roll_block`, `get_hit`, `kill_respawn`, `monster_walk` (walk → run, no skating), `chain_mix` (move → attack → roll cancel → attack → block).

## Re-verification

| Check | Result |
|---|---|
| `--qa` (all scenarios, 10 min soak, random-input run) | **0 bugs**, 54 lines in all. The remaining glitch and design lines are the open items above: roll clip, block / punch / lunge foot slide, ghost passes, roll facing snap |
| `--autotest` 1280x720 | 111 / 111 pass |
| `--autotest` 1600x900 | 111 / 111 pass |
| `--autotest` 1920x1080 | 110 / 111. "mouse aim at (−4, 0, −4)" fails, and fails the same on the untouched revision 3 build. The 1080p window doesn't fit this screen's usable area, so the warped mouse is clamped. Environment, not the game |
| Benchmark (fullscreen, 30 s each, VSync off) | Low 131 FPS avg / 45 1% low; Medium 80 / 26 |
| Same benchmark, revision 3 build, same session | Low 137 / 47; Medium 81 / 26 |

**About the benchmark:** this PC was slower today than when revision 3 was measured (225 / 97). The A/B on the same session shows the QA fixes cost about 4% at Low (within run-to-run noise at Medium). The pose-snapshot blend touches each bone only during a 0.1–0.2 s transition. The "1% low ≥ 60" target is not met on today's run by either build, so re-run `run_benchmark.bat` with the PC idle and on mains power.

### Autotest checks added in this pass
- a hit on the roll's last tick is evaded;
- a swing behind turns in 0.12 s without a snap;
- monster idle → walk blends (hand ≤ 0.05 m a tick);
- respawned monster stands at once;
- hero jog and monster chase: the planted foot doesn't skate (hero < 0.8 m/s, monster < 0.5 m/s; they were 1.37 and 1.2).

Two thresholds were set wider than planned:
- The new hero-jog check allows 0.8 m/s, not 0.6. The slip varies with real-time hit stops (0.32–0.71 over 9 runs), see D11.
- The existing check "misses a body past the reach" now allows 0.18 m (was 0.12). The new chop's tip moves about 0.23 m per tick at the edge of its reach, so between two samples it can pass a little beyond the farthest *sampled* tip. At +0.2 m it always misses.


## Revision 4: roll, block, dash and combat jog (your 6 points)

### 1. Roll through monsters (checked first, then fixed)
**Measured before the change** with `--qa --qa-only=rollthrough`: 12 rolls into a standing and a chasing monster, straight through, glancing (0.3 m) and edge (0.55 m), from 0.7 m and 1.5 m.

| | Before | After |
|---|---|---|
| Monster shoved by the roll (worst) | **1.52 m**: the whole roll length; it was bulldozed | **0.000 m** |
| Hero comes out on the far side | 6 of 12 | 12 of 12 |
| Hero's biggest step after the roll | 0.009 m | 0.021 m (the ease-out) |

**Cause:** the hero ignored the monster while rolling, but the monster still collided with the hero, so every tick its own physics pushed it out of the hero's way.

**Now:**
- While rolling, the hero and the monster ignore each other both ways.
- A roll that ends inside the monster leaves the hero a "ghost": it eases on through, in the roll's direction, at up to 2.5 m/s, until the bodies are clear (0.2–0.42 s). Only the hero moves.
- The roll stays invulnerable for its whole length.

### 2–6
- **Jog speed:** you can set it in game. `[` / `]` change the move speed by 0.1 m/s with an on-screen note, or use F1 → Movement → "Move speed"; F1 → Save keeps it.
- **Block = standing still:** no walking with the shield up (it turns only), and a blocked hit doesn't push the hero.
- **Punches:** **Q** switches sword / unarmed (or F1 → Combat → Attack set).
- **Combat jog:** in the combat stance the spine, arms and head come from the combat idle (sword held ready) while the legs walk / run.
  - Sword hand forward of the body: 0.15–0.22 m. The old jog swung it from 0.10 m behind to 0.19 m in front.
  - Blade tip 0.31–0.37 m out in front. It used to swing behind the hero.
- **The roll can't be interrupted:** an attack pressed during the roll waits in the input buffer and starts 1 tick after the roll ends, if it was pressed in the roll's last 0.25 s. Earlier presses are dropped. `dash_attack_cancel` is gone.

### New autotest checks (revision 4)
- a roll through a standing monster doesn't push it;
- a roll through a chasing monster doesn't shove it;
- a roll ending inside the monster eases out with no snap, and the monster isn't moved;
- attack pressed mid-roll: the roll finishes, then the swing;
- blocking, a move key doesn't move the hero; a blocked hit doesn't slide the hero;
- Q switches the set; `[` and `]` change the move speed;
- combat jog: the sword hand stays in front.

Films: `docs/qa/r4_<sequence>_before_after.gif` (`roll_through`, `roll_attack`, `block_still`, `combat_jog`).

### Re-verification (revision 4)

| Check | Result |
|---|---|
| `--qa` (all scenarios, 10 min soak, random input) | **0 bugs** (47 lines; the open design items above). Soak flat: 348 nodes, 0 orphans, 74.4 MB |
| `--autotest` 1280x720 / 1600x900 | 123 / 123 pass |
| `--autotest` 1920x1080 | 122 / 123: the same mouse-aim check as before (window larger than the screen), fails on the old build too |
| Benchmark, same session A/B | This build: Low 117 FPS avg / 39 1% low; Medium 72 / 22. Previous build: Low 118 / 42; Medium 71 / 22. No change; the PC is slower right now than this morning |

QA harness changes in this revision:
- the body-overlap check ignores the hero while it eases out after a roll (on purpose now);
- the roll input trials expect a press in the roll's last 0.25 s to start right after it, and an earlier press to be dropped;
- the `rollthrough` probe counts only the steps the monster didn't walk itself.
