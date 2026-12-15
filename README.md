# ChibiValley — combat-feel proof of concept

A 2.5D chibi action RPG prototype in **Godot 4.8** (Compatibility renderer).
Toon-shaded low-poly 3D characters with painted textures, one fixed orthographic camera,
one small arena. The only goal of this build is how **combat plays and feels**.

## How to run

| File | What it does |
|---|---|
| `run_game.bat` | Double-click to play: the combat arena, the full QA test room (every skill, all gear on the I screen, every monster type on T). The one launcher. |
| `run_editor.bat` | Opens the project in the Godot editor. |
| `run_benchmark.bat` | About 70 s, fullscreen: the hero plays itself (autopilot, god mode) for 30 s at Low and 30 s at Medium with VSync off, then prints average FPS, 1% low FPS and worst frame time (also saved to `benchmark_last.txt`). Don't touch mouse or keyboard while it runs. |

The BAT files have a **`GODOT_PATH`** line at the top with the full path to Godot 4.8:

```
C:\Users\lioro\OneDrive\Desktop\Godot_v4.8-stable\Godot_v4.8-stable_win64_console.exe
```

If that file is missing, the BAT falls back to `godot` on your PATH. If neither works, it prints what to fix and waits.
If the game exits with an error, the window stays open so you can read it.

Extra command-line options (after `--`), for example `run_game.bat -- --screenshot=C:/temp/shot.png`:

| Option | Effect |
|---|---|
| `--screenshot=<path>` | Saves a PNG after `--screenshot-delay` seconds (default 1.5), then quits. Add `--resolution 1920x1080` before `--` to choose the size. |
| `--autotest` | Runs 392 automatic checks (gear: fists, sword, pike, shield, the equipment screen, the arena skills (Crescent, Shield Counter and its window), movement, mouse aim, zoom, combo for both attack sets, sword timing, combat stance and sheathing, roll, block and its held pose, blocking and the guard meter, jog speed and leg animation, Movement Lab, the F3 stats panel, the T monster spawner, hitbox accuracy for every swing and the monster's swipe, monster death/respawn, chase / telegraph / real attack / blocking it) and quits with code 0 if all pass. |
| `--crossing` | Launches The Unwritten Crossing trial instead of the combat arena (Low quality, painted ferry court). It is set aside (no launcher of its own since the Dec 15 playtest) but kept and still tested. `--classic` is the default and is accepted for clarity. |
| `--probe-trial` | Headless check of the Crossing (21 checks: equipment and controls keys, F3 panel, no block without a shield, Q/E/Space, the red toll through a raised shield, idle fall, R restart). Implies `--crossing`; run it with `--headless --fixed-fps 60`. |
| `--crossing --autopilot --trial-check --album` | The autopilot plays the Crossing without god mode and fails unless it wins; `--album` saves normal-zoom screenshots to `build/`. |
| `--measure-hits` | Re-measures the attack clips (hit windows, reach, arc, the monster's hand path with its lunge) and writes them into `config/assets.cfg`. Run it after changing an attack clip, its `impact` time or the lunge. |
| `--measure-hits --measure-shots=<dir>` | Also saves F2-view frames through every swing (sword cuts with the sword in hand, punches, the monster swipe). |
| `--measure-hits --review-clips=a,b --review-dir=<dir>` | Prints where a clip's blade cuts (time, speed, reach, angle) and saves close-ups; for reviewing new clips. |
| `--measure-hits --block-shots=<dir>` | F2 frames of the monster's swipe at a blocking hero: facing it (stopped at the shield) and turned away (hits the body). |
| `--bake-moves` | Rebuilds the hand-made moves (`config/hero_moves.cfg` → `assets/characters/hero/moves.res`). `--verify` prints each key's wanted vs. solved hand, blade and shield. A move's optional `feet=` list is a step track timed to the game's lunge. The baker warns if the blade turns more than 70° in one frame. Run `--measure-hits` afterwards. |
| `--measure-hits --pose-shots=<dir>` | Close-ups of the calm pose (sword on the back), the combat stance and the held block (`--pose-block=<clip>` to compare another block, `--pose-weapon=prop_pike` to pose with the pike). |
| `--gait-check` | Prints how well walk and run stay in step when mixed into a jog (see Movement Lab). |
| `--qa` | QA harness (`scripts/core/qa_run.gd`, about 15 min): scripted sweeps of every move, transition, input timing, block angle, hit angle, the floor warning, the AI, death and frame rates, plus a soak and a random-input run. Every physics tick it checks invariants and animation (pops, self-clipping, foot sliding). Findings go to `qa_last.txt`; see `docs/QA_REPORT.md`. Options: `--qa-only=moves,telegraph,...`, `--qa-soak=S`, `--qa-monkey=S`, `--qa-shots=<dir>` |
| `--qa --qa-only=gaitcal` | Measures the ground speed each walk / run clip's feet match at 1x. Those are the `ref_speed` values in `assets.cfg`; re-run it after changing a gait clip. |
| `--qa --qa-only=film --qa-film=<dir>` | Films the visual-review sequences (combo, punches, roll + block, get hit, kill + respawn, monster chase, mixed chain) frame by frame at the closest zoom. |
| `--autopilot` | The hero fights on its own (god mode). Combine with `--screenshot` for captures. |
| `--benchmark` | What `run_benchmark.bat` runs. `--bench-seconds=N` changes the 30 s per quality; `--bench-medium-first` swaps the order. |
| `--debug` | Starts with the hitbox view on (same as F2). |
| `--lab` | Starts with the Movement Lab open (same as F1). |
| `--low` | Starts in Low quality (same as F4). |
| `--pike` | The arena starts with the pike in hand instead of the sword (the sword stays in the bag). |

## Arena classes (Astra briefs 04 and 06)

The arena starts in **class mode**, on fists. `1` / `2` / `3` switch Fists / Lancer / Swordsman (close the T spawner first). There is no I screen in class mode. The table under "Controls" describes the sword-and-buckler hero, which `run_game.bat -- --legacy` and the Crossing still use, with two changes: **E** is now Aegis Reversal instead of Shield Counter, and **Q** in the `--legacy` arena is Spin Sweep (the Crossing keeps Crescent).

| Class | Basic attack | Space | Skills |
|---|---|---|---|
| Fists | 3 punches | Roll, 1.5 m in 0.40 s, 4.5 s cooldown | No block, no guard meter |
| Lancer | 3 thrusts | Backstep, 1.5 s cooldown | **RMB** hold to guard (guard meter). **Q** Aegis Reversal within 1.8 s of a blocked hit (jump and slam the shield rim, golden shockwave, 5 s cooldown). **E** Rush with a shield hit (5 s) |
| Swordsman | 4 alternating cuts | Roll, two charges, one back every 2.25 s | **Q** Crosscut, **E** Rush (3 s), **R** dual-sword Spin Sweep (MP). No block or guard meter |

Rolls pass through enemies and stop at solid terrain; Rush stops at enemies and obstacles; area attacks respect solid cover. `tools/run_autotest.ps1` also runs the class checks (`--class-check`).

## Controls

Keys are bound by **physical position**, so they work the same on any keyboard layout (for example Hebrew).

| Key | Action |
|---|---|
| W A S D (or arrows) | Move, relative to the screen (W = up the screen) |
| Mouse | Aim |
| Left mouse | Attack: 3-hit sword combo (press again during a swing to chain; presses are buffered). The first attack draws the sword. With no sword equipped: 2 punches, right then left, then a short pause (`unarmed_combo_pause`, 0.3 s) before a new combo |
| Right mouse (hold) | Shield block (needs the shield equipped): the hero brings the buckler straight out in front of the chest, facing forward, and holds it there (slight crouch, small breathing sway). Blocking means **standing still**: the hero stops and only turns to face the aim. **Block covers a 120° arc in front** (60° each side): a blocked hit costs no HP, its damage comes off the **guard meter** (the thin bar under the HP bar, as big as max HP), the feet stay planted, and the shield recoils. The meter starts refilling 2 s after you lower the shield and is full 4 s later. Emptying it **breaks your guard**: a 0.5 s stagger, and no blocking until it is back to 30%. A hit from outside the arc is a full hit, even while blocking (from the side, from behind) |
| Mouse wheel, or `=` / `-` | Zoom in / out (12% a step, from the full-arena view down to about 2.3x closer). A game starts one step in from the widest view (the "Balanced" view, `camera_start_size` 8.272). Remembered between runs. The camera follows the hero further when zoomed in |
| Space | **Roll** (the dodge): a short forward roll, 1.5 m in 0.32 s in the move direction (or facing). You cannot be hit for the whole roll. It passes through the monster without pushing it; a roll that ends inside the monster eases the hero out (the monster stays put). Nothing cuts a roll short: an attack or block pressed during it starts as the roll ends (if pressed in its last 0.25 s). 0.45 s cooldown (the pip under the HP bar) |
| Q | **Crescent** (sword only): released 0.35 s after the press, a gold wave (one bright leading edge and a short fading trail) that travels up to 6 m at 11 m/s and hits the first enemy it meets for 2.2x hit 1's damage. Costs 9 MP (30 max, refills 2 a second), 3 s cooldown; a roll before it leaves cancels it for free |
| E | **Shield Counter** (shield only): within the **Counter window** after a blocked hit (`counter_window_time`, 1.8 s; F3 "Counter window" edits it live), a shield bash for 2x hit 1's damage that staggers 1.5 s: the hero catches behind the rim, braces, and bashes at 0.18 s (0.45 s in all). A gold pulse shows its real hit area (105 degrees, 1.85 m); hit-stop and shake come once per bash, even into a group, and not on a miss. 4 s cooldown |
| `[` / `]` | Move speed −/+ 0.1 m/s while playing (a note shows the value; F1 → Save keeps it) |
| Enter / F5 | Restart after the hero dies |
| Esc | Pause / resume (the game also pauses when the window loses focus) |
| F1 | **Movement Lab**: tune movement and combat live (see below) |
| F2 | Hitbox view: body capsules (white hero, violet monster; cyan = invulnerable), the live blade (yellow), the blade's swept path for the last swing (red), the monster's hand (pink), yellow crosses where hits landed; green arrow = facing, pink ring = aim point |
| F3 | Stats panel: live combat numbers and editable stats, with FPS, frame time, draw calls and triangles. In the combat arena and the Crossing trial (elsewhere: the performance lines only) |
| H | Controls panel: every key, grouped (movement, combat, game, stats / debug). Toggles on and off; it shows the keys of the mode you are in. The line at the bottom of the screen keeps only the basics |
| T | Monster spawner (combat arena only): 1-4 pick a type, `,` and `.` change the count (1-12), G spawns, X clears the spawned ones. **Mix**: a count of each of the four types, spawned together with B / "Spawn mix" ("One of each" spawns one of every type). The mouse works on the panel too. At most 12 enemies at once, the arena's own included (`docs/PERF_BUDGET.md`). Caster, Summoner and Boss are their own models on the cultist melee AI, with placeholder stats |
| F4 | Quality: Medium (outline, MSAA 2x) / Low (no outline, no MSAA, 0.75 render scale) |
| F6 | Reload `config/tuning.tres` without restarting |
| F7 | Monster passive on/off (never attacks) |
| F8 | God mode on/off (hero takes no damage) |
| F9 | Respawn the monster now |
| I | Equipment screen: the weapon and shield slots and what the hero owns. Click an owned item to equip it, a filled slot to take it off. Pauses the game; I or Esc closes it. **The only way to change gear**: take the sword off to fight with fists, or click Pike to swap the sword for the pike (the arena owns both) |
| F11 | Fullscreen on/off |
| F12 | Screenshot (saved to `%APPDATA%\Godot\app_userdata\ChibiValley\screenshots`) |

The move set: the **combo**, the **roll**, the **shield block**, **Crescent** (Q) and **Shield Counter** (E), in the arena and the Crossing alike.

**Gear.** The hero earns his weapons (D82, D91). The sword and the buckler are items in a **weapon slot** and a **shield slot** (`scripts/core/equipment.gd`), each shown and usable only while equipped. With the weapon slot empty he fights with fists and no sword is shown, not even on his back. With the shield slot empty there is no buckler and no shield Defense bonus; he cannot block (D103), and the guard meter bar is hidden. A new game has both slots empty. A story quest calls `Game.grant_item(id)` (`item_t1_weapon_sword`, later `item_t1_shield_buckler`), which equips the item the first time; `Game.story_gear.equip(id)` / `unequip(slot)` move it, `Game.reset_story_gear()` is the new-game state, and a change waits for a running swing to end. The combat arena (D81) has its own gear, both equipped, whatever the story has. The **I** screen above is the only way to change gear and the only inventory UI (F10's gear cycle and Q's sword / fists switch were removed after the Dec 15 playtest), and nothing is saved to disk. The sections below describe the fully armed hero.

**Sword and combat stance.** Out of combat the sword is sheathed on the back and the hero stands in the calm idle. Attacking (even at nothing), blocking, being hit or a monster starting its wind-up at you puts the hero in the **combat stance** for `combat_stance_time` (4 s): the sword is in the hand and standing still plays the combat idle (`combat_idle`, hand-made: sword held out to the right side, tip a little up, shield up). Moving in the stance, the legs walk / run while the upper body keeps the combat idle's guard (sword held out to the side). When nothing has happened for that long, the idle fades back to calm (0.25 s) and the sword goes back on the back halfway through the fade.

**Attack sets.** *Sword* (default) is a 3-hit combo of hand-made cuts built for the chibi body (big head, short arms), kept in front of the body and below the chin: a flat forehand cut right to left (143 degrees), a backhand return cut left to right (114 degrees), then a leaping cleave (70 degrees) with a step in. Hits 1 and 2 land 0.22 s after the click, chain from 0.33 s and take 0.495 s; the finisher lands at 0.28 s, is back in guard by 0.484 s and takes 0.66 s, so a queued combo runs 1.32 s (at `attack_speed_sword` 1.0; 10% slower than before Astra brief 02). *Fists* (the weapon slot empty on the I screen) is two punches, right then left, with fist hitboxes: a right straight (`punch1`, hand-made clip `right_straight`) that lands 0.25 s after the click, chained from 0.34 s into a left jab (`punch_left`, hand-made clip `left_jab`, which starts on the straight's chain pose) that lands 0.14 s later and snaps back to the fist guard, so the pair runs as one move; after the left, a new combo waits `unarmed_combo_pause` (0.3 s). `attack_speed_unarmed` scales both. *Pike* (the second weapon: click Pike on the I screen; the arena owns it from the start) moves like a lancer, modelled on the TERA Lancer:
- **The guard:** its combat idle is its own guard (`pike_guard`, tuning `hero_pike_idle_clip`), with the pike level at the right hip, tip forward, and the shield up in front.
- **The stabs:** each of its 3 hits runs on a rail. The pike keeps one direction and grip while the hand slides along it (draw back, stab, hold, slide back), so the tip travels in a straight line and the wrist never rolls.
- **Hit 1, the hip jab:** a short draw and a quick level jab from the hip, landing 0.17 s after the click. It chains at 0.42 s.
- **Hit 2, the high thrust:** the pike lifts to the shoulder, tip angled down about 11°, and drives down-forward at chest height with a longer step. It lands at 0.20 s and chains at 0.46 s.
- **Hit 3, the piercing stretch:** a crouch and draw, a 1.2 m lunge onto the left foot (the entry's own `lunge` / `lunge_time`), then three stabs at full stretch 0.10 s apart, the first at 0.24 s. Each stab is a hit of 13 (the clip entry's `hits` sub-windows and `hit_damage`), and only the third is the finisher that knocks back.
- **Pace and reach:** the whole combo takes 1.7 s, against the sword's 1.3 s. The 1.10 m pike reaches about 0.95 m from the body, against the sword's 0.78 m. Hits 1 and 2 do the sword's hit 1 and 2 damage.
- **The rest:** Q and E work as with the sword. Out of combat it is carried tip-up on the back over the right shoulder.

Tests and tools can still punch with the sword equipped (`attack_set = "unarmed"`); equipping the sword on the I screen sets the sword set again. Each swing turns the hero so the middle of its real cut crosses the aim point (many clips cut off to one side).

**The monster** (hooded cultist): idles until you come within 7 m, notices you (short pause), chases, then **winds up for 0.7 s** while a violet sector fills on the floor. It only starts when its swipe can really reach you, and it turns so the farthest point of its swipe lines up with you. The sector is the real danger zone: the measured hand path including the lunge, plus the hand's and your body's radius (about 1.3 m). Its left mitten hits whatever it actually touches. It then **recovers for 0.75 s** (your punish window). When it dies: slow motion, dissolve, and it respawns 3 s later away from you with 1 s of spawn immunity.

**HUD**: portrait, HP bar (top left) with the roll pip under it (empties when you roll, refills over the cooldown, flashes when ready), monster bar (top centre); both bars have a pale "ghost" bar that shows the damage just taken before draining. Combo counter on the right. When the hero dies: "Enter / F5 restart".

### What cancels what

| While doing | Can be cancelled by | When |
|---|---|---|
| Attack (combo hit) | Dash | Before or after the blade's hit window, not during it |
| Attack | Next combo hit | From the clip entry's `chain` time |
| Attack | Block | From the clip entry's `chain` time |
| Attack | Moving | From the clip entry's `move_cancel` time (default: its end) |
| Block | Dash, attack | Any time (releasing RMB goes back to moving) |
| Dash | Nothing | Never cut short. A buffered attack / held block starts right after it |
| Hurt | Dash | After 60% of the hurt time |
| Guard break | Nothing | The 0.5 s stagger runs its full length, even if you are hit during it |
| Moving / idle | Anything | Any time |

Priority when several are pressed in the same frame: **Dash > Block > Attack**. Inputs are buffered for `input_buffer_time` (0.25 s), so a press slightly early still counts. An attack press made early in a swing is kept until that swing's first chain tick (so a quick second tap on cut 1, cut 2 or the right straight, whose chain opens at 0.33 s, is never lost); it is still one press and starts one hit.

## Movement Lab (F1)

Press **F1** while playing. A panel opens on the right; the monster waits (passive). Clicks on the panel go to it; clicks elsewhere attack and block as usual, so you can try swings at nothing. WASD and Space still move and dash the hero.

**Movement tab**
- **Sliders** (all live): move speed, acceleration, deceleration, turn speed, **jog blend**, leg animation rate, dash distance, dash time, dash recovery, dash cooldown.
- **Pickers**: calm idle clip (`idle_calm` default, `idle_hip`, `idle_relaxed`, `idle_ready`, `idle_look`, `idle_free`, `idle_stance`, `idle_axe`, and the old crouched `idle_combat`), the run clip the jog mixes with (`run`, `run2`, `run3`), and the dash clip (`roll` default, or the straight dashes `dash_a`, `dash_b`).

**Combat tab**
- **Sliders**: sword attack speed, punch speed, combat stance time.
- **Sword hit 1 / 2 / 3**: any `sw_` entry: `sw_cut1`, `sw_cut2`, `sw_cut3` (the hand-made cuts, default), and the earlier Meshy ones `sw_tri1`, `sw_tri2`, `sw_tri3` (the three cuts of the triple combo), `sw_across`, `sw_backcut`, `sw_overhead` (custom cuts), `sw_chop`.
- **Combat idle**: the idle while the sword is drawn (`combat_idle` default; `idle_stance` is the old Meshy one).
- **Block clip**: `shield_block` (hand-made, default), `block5`, `block3`, `block_parry`, `block_guard` (the old one). Each has a hold frame in `block_clips` in `assets.cfg`.

- **Readout**: speed right now, the walk/run mix at top speed, and steps per second.
- **Save** writes the values into `config/tuning.tres` (the new defaults). **Copy values** puts a short text block on the clipboard: paste it to me and I'll set exactly that. **Reset** goes back to the values the game started with.

How the jog works: legs blend from idle to walk to run with speed. At top speed the blend sits at `jog_blend` between the walk clip (0) and the run clip (1); 1.0 = the run clip (0.6 = 40% walk + 60% run was the default until the Dec 15 playtest, when top speed dropped from 3.0 to 2.1 m/s: the feet stay matched to the ground, so legs step at 1.46 x the clips' pace instead of 2.62 x). Walk and run are stretched to one shared step cycle and offset so the same foot lands at the same moment (measured per clip, `loco_phase` in `assets.cfg`), so the mix is a clean jog, not shuffling feet. `--gait-check` measures this: a 50/50 mix keeps 96-112% of the average stride for all three run clips (deliberately out of step it drops to 22-53%). The legs' speed follows the ground speed (`loco_anim_rate` multiplies it).

## Arena stats panel (F3)

Combat arena and the Crossing trial. The left column is the hero, the right one the enemy (pick one, or "Apply edits to all"), with the performance lines above it. The game keeps running: clicks on a panel belong to it, clicks elsewhere attack and block.

- **Readouts:** HP, guard meter, state and clip, block, attack / Defense, and the last hit taken and dealt (raw, after Defense, what reached HP or the guard meter, crit, blocked).
- **Hero:** HP, max HP, attack scale, attack speed (a multiplier on swing and combo speed), Defense, shield Defense bonus, Crit Rate, Crit Damage, guard meter multiplier, block angle, move speed, **Counter window** (how long after a blocked hit E can counter; default 1.8 s).
- **Enemy:** HP, max HP, attack, Defense, Crit Rate, Crit Damage, move speed; respawn and passive buttons.
- **Session only:** nothing is written to `config/tuning.tres`. Edits survive a restart and F6, and are gone when the game closes. **Reset Defaults** goes back to the tuning values.
- While the Movement Lab (F1) is open, the enemy column is hidden so the two don't overlap.

## Hitboxes

What you see hit is what hits:

- **Bodies** are capsules from just below the Hips bone to the top of the head, following the animation every tick (hero radius 0.26 m, monster 0.34 m; `hurt_radius` in `assets.cfg`).
- **The sword** is a line from just above the hilt to the tip, taken from the real sword mesh (0.40 m), 0.05 m thick, following the hand. Each physics tick, the blade's move from last tick to this one is swept in 4 steps against every body capsule, plus the path of the tip between them, so a fast swing can't pass through a body between ticks.
- **Punches** (fists) use the punching hand's forearm-to-hand line, extended 0.08 m, 0.09 m thick: the right one (`hand_hitbox_bones`) or, for an entry with `"hand": "left"`, the left one (`hand_hitbox_bones_left`).
- **The monster's swipe** is its left forearm-to-mitten line (extended 0.12 m, 0.12 m thick), swept the same way against your body.
- **The shield** (while blocking) is a flat disc, 0.19 m radius, at the buckler's centre, facing out of its face (`shield_radius` in `assets.cfg`). The disc doesn't decide whether a hit is blocked (the frontal arc does, `block_arc_deg`); it only places the sparks on the shield's face. F2 draws the disc with its facing: cyan while blocking, faint grey otherwise, yellow at the spot where it just stopped a hit.
- **When** the blade can hit comes from the animation itself: `--measure-hits` steps each attack clip, follows the blade tip and writes `hit_start` / `hit_end` into `assets.cfg`. That span runs from the reviewed impact frame back to where the cut starts and forward through the follow-through, while the tip moves at least 40% / 25% of its speed at impact. It ends at most 0.3 s after impact. The tool also writes the swing's reach, arc and height, which shape the slash trail and the monster's floor warning.
- Animation runs on the physics tick (120 per second), so the pose the hit check reads is exactly the pose of that tick, at any frame rate.

Measured (blade tip from the hero's centre, before the lunge):

| Swing | Hit window (clip s) | Tip reach | Notes |
|---|---|---|---|
| sw_cut1 (sword hit 1) | 0.150-0.267 | 0.78 m | flat forehand cut, right to left (143 degrees), belly/chest height |
| sw_cut2 (sword hit 2) | 0.167-0.283 | 0.79 m | backhand return cut, left to right (114 degrees), a little lower |
| sw_cut3 (finisher) | 0.217-0.333 | 0.79 m | leaping cleave (70 degrees) in front, with a step in |
| sw_tri1-3 / sw_overhead / sw_across / sw_backcut / sw_chop | see `assets.cfg` | 0.54-0.80 m | earlier Meshy cuts, still in the Lab |
| pk_thrust1 (pike) | 0.100-0.183 | 0.96 m | level jab from the hip (the pike turns under 1 degree while it can hit) |
| pk_thrust2 (pike) | 0.133-0.217 | 0.93 m | high thrust angled down, from the shoulder |
| pk_thrust3 (pike finisher) | 0.19-0.26, 0.29-0.36, 0.39-0.46 | 0.98 m | piercing stretch: 1.2 m lunge, three stabs, one hit each (2.17 m from the start in game) |
| punch1 / punch_left | 0.175-0.267 / 0.042-0.133 | 0.45 / 0.45 m | right straight / left jab (hand-made), the fists' two punches |
| punch2 / punch3 | 0.433-0.542 / 1.042-1.250 | 0.47 m | the model's own punches, no longer in the combo |
| monster swipe | 0.225-0.408 | 0.47 m (0.92 m with the lunge) | left mitten sweeps from its left to its right |

The autotest proves it in the running game, for the three sword cuts and the two punches. For each swing it first swings with nothing in range and records where the blade really went. Then it checks four placements:
- a body 0.12 m inside that reach **is** hit;
- 0.12 m past it is **not**;
- a body behind the hero is not;
- a body on the side the swing never covers is not, even at a distance that would be hit in front.

For the monster: an idle hero 0.12 m inside the hand's reach is hit, one 0.3 m past it is not, and a rolling hero is not. Against a blocking hero the same swipe is blocked when the hero faces it or is turned 45° either way, but hits when the hero is turned 100° or has its back to it. Hits placed 1° inside and outside the arc's edges check the angle itself.

## Tuning

- **`config/tuning.tres`**: every feel value (camera, movement, combat, monster AI, feel, quality). Edit it in the Godot Inspector or a text editor, then press **F6** in game to apply it live. Times are in seconds, distances in metres.
- **`config/assets.cfg`**: model, prop and texture paths, prop offsets, facing offsets, hurtbox sizes, the monster's hand hitbox, the shield disc, gait phases and the clip map. `extra_anims` under `[hero]` adds the hand-made moves (`moves.res`) to the model's clips. Attack entries (`sw_*`, `punch*`) have `start`, `impact`, `chain`, `move_cancel` and `end` times in clip seconds, reviewed by eye. The clip plays at its set's speed times the entry's `speed`, and the attack's timing follows from those times: impact at (impact - start) / speed after the click, and so on. `attack_sets` lists the unarmed combo; `block_clips` gives each block clip's `start` and `hold` frame (the hand-made `shield_block` also has `sway`, the breathing range after `hold`, and `recoil`, the part played once when the shield stops a hit). The sword's back position is `sheath_*` under `[prop_sword]`. The measured `hit_start`, `hit_end`, `reach`, `arc_deg` and so on are written by `--measure-hits`. An empty or missing path uses a built-in placeholder and logs a warning.
- **`config/hero_moves.cfg`**: the hand-made moves as key poses (see below). Edit, then run `--bake-moves` and `--measure-hits`.
- **`assets/sfx/*.wav`**: placeholder sounds, generated by `tools/gen_sfx.gd`. Replace any file with a real sound of the same name; the code only knows event names. A missing file is silent (one warning).
- The lighting is "painted": characters use `shaders/toon.gdshader`, lit by the global `sun_direction`, `sun_color` and `shade_color` (Project Settings > Shader Globals). The `SunLight` node's `light_from` sets the direction.

Current movement and camera values:

| Value | Default | Effect |
|---|---|---|
| `camera_ortho_size` | 9.4 | View height in metres at the widest zoom (smaller = closer). The hero is about 10.9% of the screen height there (measured at 1080p). |
| `camera_start_size` | 8.272 | View height a game starts at: "Balanced" from Astra's camera study (brief 02), Lior's pick, one wheel step in from 9.4 (was 9.4). A saved zoom is used only if it was saved against this same start size. |
| `camera_follow_max_offset` | 1.1 | How far the camera drifts from the arena centre at the widest zoom (the whole floor stays visible). Zoomed in, it grows up to `arena_half_extent`. |
| `camera_zoom_min_size` / `camera_zoom_step` | 4.0 / 0.12 | Closest zoom (view height in m) and how much one wheel step zooms. |
| `combat_stance_time` | 4.0 | Seconds of combat stance after the last attack, block or hit. |
| `hero_combat_idle_clip` / `hero_unarmed_idle_clip` | combat_idle / fist_guard | The idle while in the combat stance, with the sword / unarmed. |
| `move_speed` | 2.1 | Top speed (m/s): a jog (3.0 before the Dec 15 playtest). |
| `jog_blend` | 1.0 | Legs at top speed: 0 = walk clip, 1 = run clip, between = a jog. |
| `loco_anim_rate` | 1.0 | Leg speed multiplier (1 = feet matched to the ground speed). |
| `hero_idle_clip` / `hero_run_clip` / `hero_dash_clip` | idle_calm / run / roll | Which clips are used (the Lab's pickers). |
| `acceleration` / `deceleration` | 32 / 45 | How snappy starting and stopping feel. |
| `turn_speed_deg` | 720 | Turning speed toward the move direction. |
| `vertical_speed_scale` | 1.0 | Raise it (for example 1.15) if moving up and down the screen feels slower than sideways. |
| `arena_half_extent` | 4.5 | Half the floor side (4.5 = 9x9 m). |

Combat values (arrays are per combo hit 1, 2, 3; `sword_*` for the sword set, `combo_*` for punches):

| Value | Default | Effect |
|---|---|---|
| `attack_set` | sword | sword or unarmed. In play the gear decides (no sword equipped = punches); tests and tools set unarmed to punch with the sword on. |
| `sword_combo` | sw_cut1, sw_cut2, sw_cut3 | The three sword hits (entries in `assets.cfg`). |
| `attack_speed_sword` / `attack_speed_unarmed` | 1.0 / 1.0 | Clip playback speed per set (higher = faster swings). |
| `unarmed_combo_pause` | 0.3 | After the fists' second punch, a new combo starts only this long after it ends (s). |
| `counter_window_time` | 1.8 | After a blocked hit, E can trigger Shield Counter for this long (s). It was 1.5; F3 "Counter window" edits it live. |
| `sword_damage` / `combo_damage` | 14, 16, 30 / 10, 12, 24 | Damage per hit. |
| `sword_knockback` / `combo_knockback` | 2.5, 3, 7.5 / 2.5, 3, 7.5 | Push on the target (m/s). |
| `sword_stagger` / `combo_stagger` | 0.32, 0.34, 0.7 / 0.28, 0.28, 0.6 | How long the target staggers. |
| `sword_hitstop` / `combo_hitstop` | 0.05, 0.06, 0.09 / 0.05, 0.06, 0.09 | Freeze frame on hit (s). |
| `sword_shake` / `combo_shake` | 0.25, 0.3, 0.6 / 0.22, 0.26, 0.55 | Camera shake per hit (0-1), times `shake_scale`. |
| `sword_lunge_distance` / `combo_lunge_distance` | 0.25, 0.3, 0.85 / 0.45, 0.5, 0.85 | Forward step per hit (m); it arrives together with the blow. |
| `input_buffer_time` | 0.25 | How long a press is remembered. An attack press inside a swing that can still chain is held until that swing's chain tick. |
| `blade_trail` | on | The short ribbon that follows the sword's outer blade during a cut's hit window (about 65 ms of path); off leaves the crescent arc only. |
| `aim_assist_deg` | 25 | Attack snaps up to this far toward an enemy in front. |
| `block_arc_deg` | 120 | The frontal arc a block covers (half on each side of the facing). |
| `guard_meter_mult` | 1.0 | Guard meter size as a multiple of max HP. |
| `guard_refill_delay` / `guard_refill_time` | 2.0 s / 4.0 s | Wait after lowering the shield; time from empty to full. |
| `guard_break_stagger` / `guard_reblock_frac` | 0.5 s / 0.3 | Stagger when the meter empties; how full it must be to block again. |
| `block_move_speed_mult` / `block_knockback` | 0.0 / 0.0 | Walk speed while blocking (0 = standing still); push-back on a blocked hit (0 = feet planted). |
| `dash_distance` / `dash_duration` | 1.5 m / 0.32 s | Roll length and time (invulnerable for all of it). |
| `dash_recovery` / `dash_cooldown` | 0.08 s / 0.45 s | Short slow-down after it; wait before the next dash. |
| `hero_hurt_iframes` | 0.8 | Invulnerable after being hit (no stun-lock). |
| `monster_stagger_immunity` | 0.6 | Monster cannot be re-staggered this soon (finishers still stagger). |
| `crit_chance` / `crit_multiplier` | 0.03 / 1.25 | The hero's Crit Rate and Crit Damage. Crits show as bigger gold numbers with "!". |
| `monster_crit_chance` / `monster_crit_multiplier` | 0.03 / 1.25 | The same for monsters; their crits on the hero show in amber. |
| `hero_base_defense` / `monster_base_defense` | 1 / 1 | Physical Defense, taken off every hit after the crit (a hit deals at least 1). |
| `hero_shield_defense_bonus` | 4 | Added while the shield is equipped (the sword set), raised or not. |
| `shake_scale` / `flash_scale` | 1.0 / 1.0 | Global multipliers for shake and white flash. |
| `shake_max_offset` / `shake_decay` | 0.32 / 2.6 | Strongest shake (m) and how fast it settles. |

Monster AI:

| Value | Default | Effect |
|---|---|---|
| `monster_max_hp` | 160 | About 12 combo hits. |
| `monster_notice_range` / `_notice_time` | 7 m / 0.45 s | When it reacts, and the pause before it moves. |
| `monster_move_speed` / `_turn_speed_deg` | 2.1 m/s / 320 | Chase speed and turning. |
| `monster_attack_range` | 1.5 m | Distance at which it starts winding up, capped at the swipe's real reach (1.2 m now), so it never swings short. |
| `monster_windup` / `_windup_turn_deg` | 0.7 s / 80 | Telegraph time, and how fast it can still turn to track you while winding up. |
| `monster_attack_active_start` | 0.08 s | When the swipe's impact frame lands after the wind-up; the mitten can hit through the measured window around it. |
| `monster_lunge_distance` / `_lunge_time` | 1.1 m / 0.14 s | The lunge; after changing it, run `--measure-hits` so the floor warning and attack range follow. |
| `monster_damage` / `_knockback` | 14 / 5 | Damage and push on the hero. |
| `monster_recovery` / `_attack_cooldown` | 0.75 s / 0.5 s | Punish window after a swipe; extra wait before the next wind-up. |
| `monster_respawn_delay` / `_spawn_immunity` | 3 s / 1 s | After death. |

Quality: `low_render_scale` (0.75) and `max_render_height` (1080: the 3D image never renders taller than this, so 1440p or 4K screens keep the cost of 1080p; the HUD stays sharp).

## Performance

Measured with `--benchmark` on this PC (Intel UHD Graphics, integrated), 15 s of autopilot combat per quality, VSync off (revision 1 build: animation tree, 120 Hz physics):

| Quality | Window | Avg FPS | 1% low FPS | Worst frame | Peak draw calls | Peak triangles |
|---|---|---|---|---|---|---|
| Low (no outline, no MSAA, 0.75 scale) | 1920x1080 | 202 | 122 | 11.5 ms | 48 | 24k |
| Medium (outline, MSAA 2x, full scale) | 1920x1080 | 118 | 40 | 31.0 ms | 54 | 46k |
| Low, fullscreen (3D capped to 1080p) | 2560x1440 | 111-134 | 55-65 | 22 ms | 50 | 26k |

Revision 3 build (hand-made moves, shield disc, roll), 20 s per quality at 1920x1080: Low avg 225 FPS, 1% low 97, worst frame 13.5 ms; Medium avg 116, 1% low 43. Draw calls 45 / 50, triangles 24k / 46k.

Revision 2 build (sheath, idle blend, sword clips), 20 s per quality at 1920x1080: Low avg 217 FPS, 1% low 99, worst frame 14 ms; Medium avg 111, 1% low 53. A run started right after other Godot instances finished gave Low avg 174 / 1% low 70, still above 60. Draw calls (44 / 48) and triangles (24k / 46k) did not change.

- **Low holds well above 60 FPS at 1080p on integrated graphics**, including its 1% lows, which is the Low target.
- Fullscreen at 2560x1440 the Low average stays above 110, but the 1% low swings between 55 and 65 from run to run (4 runs). Two runs at 60 Hz physics gave 55 and 59, so it is this GPU at that window size, not the 120 Hz tick or the animation tree.
- Medium averages 111 FPS on this integrated GPU, but its 1% low is about 40 FPS. It stays the same when Medium runs first, so it is the cost of native-resolution MSAA plus outlines, not heat. Medium is meant for an entry-level dedicated GPU; on integrated graphics, use Low (F4).
- Budgets: under 150 draw calls and 150k triangles; actual peaks are about half or less. Particles: at most 6 bursts of 24.
- Everything is created at load and reused (effect pools, arc meshes, sounds, telegraph shader), so nothing is allocated per frame and the first hit does not stutter.

## Characters and animations

Made with Meshy from the concept images (full log with task ids and prompts in `assets/SOURCES.md`, 301 credits in total), cleaned up in Blender (one GLB per character with all clips, origin at the feet, 1024 textures), toon-shaded in Godot.

| Model | Triangles | Clips |
|---|---|---|
| Hero (silver hair, red scarf) | ~12k | idles: idle_calm (default), idle_hip, idle_relaxed, idle_ready, idle_look, idle_free, idle_combat (the old crouched one), idle_stance (the old combat idle, custom), idle_axe; walk, run, run2, run3; sword: sw_triple, sw_attack, sw_double, sw_judgment, sw_thrust, sw_upward, sw_combo, sw_combo1, sw_combo2, cut_across, cut_back, cut_overhead (the last three custom); punch1, punch2, punch3 (the old slashes); blocks: block5, block2-block10, block_parry, block_brace (custom), block_guard (the old one); dash_a, dash_b, roll (default dash); hurt, death. Hand-made (`moves.res`, baked from key poses): combat_idle, fist_guard, sword_cut1, sword_cut2, sword_cut3, shield_block, counter, crescent (all defaults) |
| Hooded cultist monster | ~8k | idle, walk, run, attack (hand swipe), hurt, death |
| Sword (right hand) | ~2k | - |
| Buckler (left hand, made from a text prompt: dark metal, red ring) | ~2k | - |

**Hand-made moves.** The Meshy sword and block clips were made for normal proportions; on the chibi body they twisted, crouched and swung the arms past the big head. So the sword cuts, the shield block, Counter, Crescent and the fists (guard, right straight, left jab; Astra brief 02) are built here from key poses. `config/hero_moves.cfg` lists, per move, keys with a time and an ease, and for each key the right-hand position and blade direction, the shield's centre and facing, and the body (hips drop, step, spine twist, lean, head turn), all in the hero's own space in metres. `tools/pose_baker.gd` (`--bake-moves`) solves each key on the real skeleton: two-bone IK for each arm with an elbow hint, the hand turned so the real blade (the same line the hitbox uses) points along the key's blade direction and the real buckler faces where asked, the forearm sharing the wrist's twist, the legs kept on the combat stance's feet. Every move starts and ends on the combat stance pose. It samples at 60 fps and writes an AnimationLibrary that the game merges into the model's clips. `--verify` showed every key solved exactly (blade 0° off, shield within 2 cm).

Nothing from the planned clip list is missing. All clips play in place: root motion is removed at load and the code moves the characters, so distances always match the tuning values. The roll plays its tumble (0.25-1.6 s of the clip) stretched to the roll time plus recovery, the hurt clip to the hurt time, and attack clips play at their set's speed (timing from the clip entries in `assets.cfg`).

## The Unwritten Crossing (`--crossing`)

A standalone, non-canon combat trial that sits beside the classic arena: `run_game.bat -- --crossing`. It is set aside since the Dec 15 playtest (its launcher `run_crossing.bat` was removed, so the arena is the one launcher); its files stay and `--probe-trial` still checks it. The combat arena stays the default and is what `--autotest` and the QA run use. Nothing in the Crossing carries over to the campaign; its painted court, synthesized score and Haru's trial lines are placeholder material (`assets/SOURCES.md`) and not canon (D1 to D103 are). The ending line follows D98 and keeps D17's reveal for Chapter 1.

- **What it is:** one painted dusk ferry court (`assets/environment/crossing.png` with `shaders/crossing.gdshader`) seen by a fixed -25° / 8.2 m orthographic camera, three masked-cultist rounds (255 / 310 / 360 HP), red unblockable toll circles to roll out of, and three gold seals to walk onto (the nameboard goes `- - - -` to `H A R U`, D99). It is a camera-baked 2D plate, so it works only for this fixed camera and cannot be reused for scrolling areas.
- **Moves that exist only here:** hold LMB chains the sword combo; **Q Crescent** is a ranged wave with an 11-key wind-up (roll before it is released to cancel at no cost); **E Shield Counter** is available 1.5 s after a block (4 s cooldown): a 0.35 m clamped step, 1.85 m / 105° reach, 1.5 s stun, and it can be cancelled into a roll (0.28 s), an attack or block (0.34 s) or a move (0.38 s). Crescent and Counter roll the hero's crit and count toward the combo. Rounds 2 and 3 use a `committed_swipe` wind-up that ordinary combo hits can't interrupt. A small trial-only MP reserve (30, +2/s, +1 per melee hit) pays for Crescent.
- **Blocking needs the shield (D103):** with the shield off on the I screen the Crossing hides its guard hints and E does nothing.
- **Readability:** a 4x4 Bayer screen-door fade fades an enemy out when it stands between the camera and the hero, so the hero stays readable; "Blocked" no longer overlaps the enemy HP bar.
- **Performance (1080p Low, VSync off, 30 s, i3-1115G4 / Intel UHD):** about 140 to 151 FPS average, 85 to 98 FPS 1% low, 47 draw calls at its peak (the arena has 46; the budget is 150). The trial's HUD (`scripts/crossing/ledger.gd`) is one batched mesh plus cached text, its telegraph, seal and arc shaders are prewarmed behind the opening curtain, and Low renders 3D at 0.75 as in the arena.
- **Keys:** the Crossing blocks the arena's debug keys (F1, F6 to F9, `[`, `]`); F3 is the stats panel, which edits the hero live (attack speed too). `I` gear, `M` mute, `R` retry, `F4` quality, `H` all keys.

## Project layout

```
config/       tuning.tres, assets.cfg, hero_moves.cfg
assets/       characters (hero.glb, monster.glb), props (sword.glb, buckler.glb), sfx/*.wav,
              SOURCES.md (every Meshy task id, prompt and credit), */source/ approved raw downloads
references/   concept images (hero, monster, sword, arena framing)
scenes/       main.tscn and actor/FX scenes
scripts/      core/ (game, time manager, camera, fx, sfx, benchmark, autotest, measure_hits),
              actors/ (hero, monster, character visual, hitbox, hitbox debug view), ui/ (hud, movement lab, controls panel, monster spawner),
              crossing/ (the Unwritten Crossing trial and its HUD)
shaders/      floor grid, background gradient, toon, outline, slash arc, ring, telegraph, blob shadow,
              crossing (painted court), seal
tools/        gen_sfx.gd (regenerates the placeholder sounds), foot_phase.gd (gait phase of each clip),
              pose_baker.gd (bakes the hand-made moves from config/hero_moves.cfg),
              ferry_audio.gd (synthesizes the Crossing's placeholder score), crossing_checks.gd (the --probe-trial checks)
```

## Build log

1. Scaffold: project, BAT files, floor and background, camera.
2. Movement: stand-in chibi hero, screen-relative WASD, mouse aim, smooth turning, follow camera, toon and outline shaders, blob shadow, debug and performance overlays, pause, live tuning reload.
3. Hero, monster, sword and buckler models generated and approved.
4. Combat core on the stand-ins: 3-hit combo with input buffer, lunges, aim assist and cancel windows; block, perfect block with slow motion, counter; dodge roll with i-frames and cooldown; red crescent slash trails, hit stop, camera shake, white flash, knockback; passive monster target with stagger immunity, dissolve death and respawn away from the hero; F7/F8/F9.
5. Rigged models and clips in the game: props on the hand bones, root motion stripped, clip speeds timed to impact, outline width in world units.
6. Monster AI: notice, chase, telegraphed wind-up (floor sector), lunge swipe, recovery, stun after a perfect block, death slow motion, dissolve, respawn.
7. Feel layer: pooled slash arcs, rings, sparks (max 24 per burst), damage numbers (crits bigger and gold), zoom punch on finishers, counters and crits; generated sounds on an SFX bus with pitch variation.
8. Skills Q/E/R with mana, cooldowns and no-mana feedback; HUD with ghost bars, radial cooldowns, combo counter, death prompt.
9. Polish: everything pre-built at load (effects, arc meshes, telegraph shader), no per-frame allocations, render-scale cap, autopilot, `--benchmark` and `run_benchmark.bat`, camera recalibrated to the 10-11% hero height.
10. Revision 1:
    - **Animation:** upright idle (new Meshy clips; the crouched one kept as an option); move speed 3.0 m/s with a real walk/run jog blend (AnimationTree, gait-synced); F1 Movement Lab.
    - **Move set:** only the 3-hit combo, the dash (replaces the roll) and a plain shield block. Skills, mana, perfect block, counter and the stunned state are gone.
    - **Hitboxes:** sword and mitten swept against animated body capsules, with hit windows measured from the clips (`--measure-hits`). The buckler blocks what touches it. The monster aims its swipe's sweet spot and only swings when it can connect; its floor warning is the real danger zone. Animation runs on a 120 Hz physics tick.
    - **Tools:** F2 hitbox view, and autotest hitbox-accuracy checks.
11. Revision 2:
    - **Sword:** sheathed on the back when calm; drawn by attacking, blocking, being hit or a monster's wind-up; combat idle while drawn; put away after `combat_stance_time`.
    - **Attacks:** a weighted sword combo from new clips (25 new clips: Meshy library sword attacks, blocks and stances, plus 6 custom text-to-motion clips), timed by each clip's own frames. The old fast clips became the unarmed punch set with fist hitboxes. Swings aim the middle of their real cut at the target.
    - **Block:** a real shield raise that holds its pose and recoils when hit.
    - **Camera:** zoom with the wheel or `=` / `-`.
    - **Lab:** Combat tab.
12. Revision 3:
    - **Hand-made moves:** sword cuts and shield block built from key poses for the chibi body (`config/hero_moves.cfg`, `tools/pose_baker.gd`, `--bake-moves`) instead of retargeted Meshy clips; reviewed in close-ups from front, side, behind and the game camera.
    - **Faster attacks:** blows land 0.20 / 0.20 / 0.28 s after the click (were 0.32-0.50 s).
    - **Shield:** held straight out in front of the chest; hits from the front 120° are blocked (F2 draws the shield disc, where the sparks land).
    - **Roll:** the dodge is a short 1.5 m roll in 0.32 s, untouchable throughout.

## Acceptance checklist

Checked automatically (`--autotest`, 330 checks, all passing) or by the benchmark:

- [x] WASD moves relative to the screen; the hero turns toward movement; mouse aim lands within 0.15 m of the cursor point
- [x] 3-hit combo with buffered presses, lunges, damage, hit stop that always restores time scale, for both the sword and unarmed sets
- [x] Sword blows land 0.15-0.3 s after the click; punches land 0.23 to 0.39 s after the click
- [x] Combat stance: an attack at nothing draws the sword and switches to the combat idle; it runs out back to calm with the sword on the back; a monster's wind-up draws it; unarmed never takes the sword out
- [x] Block raises the shield and holds that pose (within its breathing sway)
- [x] The game starts at the Balanced view (8.272) with the whole floor on screen and exact mouse aim; zoom stops at both limits; mouse aim stays exact zoomed in; the hero near the arena corner stays on screen zoomed in
- [x] Roll ~1.5 m with i-frames and cooldown; passes through the monster without pushing it; never cut short; cancels an attack's recovery
- [x] Plain block: a hit from the front is blocked (it comes off the guard meter, not HP) with no slow motion; a hit from outside the arc still hurts; holding block stops the monster's real swipe
- [x] Arc blocking with the real swipe: facing it or turned 45° = blocked; turned 100° = hit; back to it = hit
- [x] The arena is the full QA room (Dec 15 playtest): Crescent on Q and Shield Counter on E work there as in the Crossing, with MP; gear changes only on the I screen; no stunned state
- [x] Top speed 2.1 m/s, the walk/run blend animates the legs, the chosen idle is used; Movement Lab opens, pauses the monster, copies values
- [x] Hitboxes: every sword cut and punch hits a body just inside the blade's real reach and misses one just past it, behind, or on the side it never covers; the monster's swipe hits just inside its reach, misses 0.3 m past it, misses a rolling hero; its floor warning matches the real reach
- [x] Hurt i-frames prevent stun-lock
- [x] Monster chases, shows the telegraph during the wind-up, and its real attack hits an idle hero
- [x] Monster death, no hits while dead, respawn with full HP away from the hero, spawn immunity
- [x] Draw calls and triangles far under budget (about 55 draw calls and 50k triangles at most)
- [x] Low quality holds 60+ FPS at 1080p on Intel UHD integrated graphics (see Performance)

Check by hand (needs a person playing):

- [ ] 5-minute session with no crash or stuck state (play, die, restart with Enter, pause with Esc, alt-tab)
- [ ] Hits feel heavy: hit stop, shake, flash, sparks, numbers, sounds; the finisher feels stronger
- [ ] The jog and idle look right (F1 to adjust, then Copy values or Save)
- [ ] The hand-made cuts, the shield block and the roll look right in play; the sword combo feels good at the new speed; the combat stance and sheathing look right (F1 Combat tab to swap clips and speeds)
- [ ] The wind-up telegraph is readable and the punish window after the swipe feels fair
- [ ] Mouse aim feels right at 1600x900, 1920x1080 and fullscreen (F2 shows the aim point)
- [ ] F4 Low/Medium, F6 live tuning reload, F7/F8/F9, F11, F12 all work
- [ ] The camera framing matches `references/arena_poc.jpeg` closely enough
