# ChibiValley — combat-feel proof of concept

A 2.5D chibi action RPG prototype in **Godot 4.8** (Compatibility renderer).
Toon-shaded low-poly 3D characters with painted textures, an isometric or over-the-shoulder camera (`V`),
one small arena. The only goal of this build is how **combat plays and feels**.

## How to run

| File | What it does |
|---|---|
| `run_game.bat` | Double-click to play: the combat arena, the full QA test room (every skill, every monster type on T). The one launcher. |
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
| `--measure-hits` | Re-measures the attack clips (hit windows, reach, arc, the monster's hand path with its lunge) and writes them into `config/assets.cfg`. Run it after changing an attack clip, its `impact` time or the lunge. |
| `--measure-hits --measure-shots=<dir>` | Also saves F2-view frames through every swing (sword cuts with the sword in hand, punches, the monster swipe). |
| `--measure-hits --review-clips=a,b --review-dir=<dir>` | Prints where a clip's blade cuts (time, speed, reach, angle) and saves close-ups; for reviewing new clips. |
| `--measure-hits --block-shots=<dir>` | F2 frames of the monster's swipe at a blocking hero: facing it (stopped at the shield) and turned away (hits the body). |
| `--bake-moves` | Rebuilds the hand-made moves (`config/hero_moves/*.cfg` → `assets/characters/hero/moves.res`). `--verify` prints each key's wanted vs. solved hand, blade and shield. A move's optional `feet=` list is a step track timed to the game's lunge. The baker warns if the blade turns more than 70° in one frame. Run `--measure-hits` afterwards. |
| `--measure-hits --pose-shots=<dir>` | Close-ups of the calm pose (sword on the back), the combat stance and the held block (`--pose-block=<clip>` to compare another block, `--pose-weapon=prop_pike` to pose with the Guardian's Pike). |
| `--bake-clips` | Rebuilds the actor clips (`config/clip_bakes/*.cfg` → each model's `moves.res`): retargeted legs, planted feet, key poses on top. Prints each gait's ground speed, which is its `ref_speed` in `assets.cfg`. `--check-only` writes nothing and exits 1 if a library is stale (part of `run_autotest.ps1`). |
| `--visual-film=<take,take>` | Plays set scenes and measures how the actors move: foot slide, pops, lowest toe, time standing dead still (`tools/visual_film.gd` lists the takes). `--film-dir=<dir>` saves the frames, `--film-cam=iso,tera,close` picks cameras, `--film-metrics-only` skips the pictures. `--clip-sheet=<model>:<clip>` saves 16 moments of a clip as one picture. |
| `--hud-film` | Saves a still of the HUD in each of its states (`tools/hud_film.gd` lists them). `--film-dir=<dir>`, `--film-size=1280x720,3840x2160`, `--film-cam=iso,tera`, `--film-shot=boss,crowd`. |
| `--shiori-check` | Headless check of Shiori, Guardian's Roar and the Tide Cave tuning (`tools/shiori_check.gd`, part of `run_autotest.ps1`). |
| `--gait-check` | Prints how well walk and run stay in step when mixed into a jog (see Movement Lab). |
| `--measure-hits --gait-cal` | Measures the ground speed each walk / run clip's feet match at 1x. Those are the `ref_speed` values in `assets.cfg`; run it after changing a gait clip. |
| `--autopilot` | The hero fights on its own (god mode). Combine with `--screenshot` for captures. |
| `--benchmark` | What `run_benchmark.bat` runs. `--bench-seconds=N` changes the 30 s per quality; `--bench-medium-first` swaps the order. |
| `--debug` | Starts with the hitbox view on (same as F2). |
| `--lab` | Starts with the Movement Lab open (same as F1). |
| `--low` | Starts in Low quality (same as F4). |
| `--pike` | The class arena starts on the Guardian (Guardian's Pike and Kite Shield) instead of the Wanderer. |

## Arena classes (Astra briefs 04 and 06)

The arena starts on the Wanderer (fists). `1` / `2` / `3` switch Wanderer / Guardian / Duelist (close the T spawner first).

| Class | Basic attack | Evade | Skills |
|---|---|---|---|
| Wanderer | Fist Combo: 3 punches | **Right mouse:** Roll, 1.5 m in 0.40 s, 4.5 s cooldown | No block, no guard meter |
| Guardian (Guardian's Pike, Kite Shield) | Thrust: 3 pike thrusts *(combo resumes for `0.8 s` after a swing, D113)* | **Wheel click:** Step Back, **`5 s`** cooldown (`1.7 m` in `0.68 s`, D173; cancels any skill) | **RMB** Guard (hold): planted, the shield follows the mouse (guard meter; stops every boss attack including the red Bell Slam, D113). **Q** Shieldquake (jump and slam the shield rim, golden shockwave, no block needed, 5 s cooldown; `0.7×` speed on its own, `1.0×` and fast `F5` entry **only** within **`0.8 s`** after Thrust 3, **C** or Shield Bash's pike — not after a block alone, D109/D113/D140/D141). **C** Breakthrough (D207): charge 3.6 m, then 3 thrusts on the enemy it stops at; with none, at the end point or wall on whatever is in front (5 s). **R** Guardian's Roar (`6 m` plain taunt + AoE, **`8 s` CD / `4 s`** within `0.8 s` after C, Thrust 3 or Shield Bash's pike, `1.18 s` cast with the shout at `0.59 s`, turns enemies to the hero, except one already winding up or attacking; D112/D113/D114/D120/D140). **X** Shield Bash: a shield hit (`12`, stuns), then a pike hit (`20`), only as the first attack within **`3 s`** of a block, `6 s` cooldown (D136/D140). Thrusts, C and R play at `0.85×`, Shield Bash at `0.6×` (D140). A hit staggers him `0.6×` as long as the others (D173) |
| Duelist (Twin Blades; five looks, D182) | Blade Combo: 3 cuts, right, left, then both blades *(D135; combo resumes for `0.8 s` after a swing, D113)* | **Right mouse:** Dash, `1.9 m` in `0.60 s` (D173), two charges, one back every **`4.5 s`** (D113/D140; cancels any skill) | **Q** **Crystal Flurry** (`twin_cross`: 10 rapid cuts of `4` (D173) + a crystal fan of `17` that winds up longer and always crits, 8 s cooldown, D140; fast (`F5` entry, `1.0×` speed) **only** within **`0.8 s`** after Hit 3 or **C**, otherwise slow (`0.6×`, D135); Hit 3 halves cooldown, D109/D113), **C** Passing Cut (3 s; two strikes `10 + 14` dmg on frames `5` and `13` after the stop, push & stagger on the 2nd hit, fast Q armed after it, D114), **R** Blade Spiral (`1.86 m` radius, **two turns**, hits **four** times (`1.1×` each, D140), **`8 s` CD / `4 s`** within `0.8 s` after C or Hit 3, D113; the push comes with the last hit). **Wheel click** Leaping Slash: a jump on the spot, a slash all round in the air (`12`), a hit on landing (`18`), untouchable for the whole jump and until `0.85 s`, 10 s cooldown (D136/D140). No block or guard meter |

The Guardian fights with a **pike** (1.1 m, `assets.cfg` `[prop_pike]`, model `assets/props/pike/`), the Duelist with swords. The Guardian's moves (`knight_*` in `config/hero_moves/guardian.cfg`) are baked with the pike in the hand (`weapon="prop_pike"`), so the pike points where the sword used to; out of combat it rides on the back. `--measure-hits` prints how far the pike reaches in each Guardian thrust.

Basic attacks hit every enemy in their arc. Rolls, dashes and the Step Back are invincible to their end, pass through enemies and stop at solid terrain; Breakthrough and Passing Cut stop at enemies and obstacles; area attacks respect solid cover. `tools/run_autotest.ps1` also runs the class checks (`--class-check`).

The display names (Wanderer, Guardian, Duelist and their skills) differ from the ids in code and config, which keep the older words (`FISTS`, `LANCER`, `SWORDSMAN`, `knight_*`, `twin_*`, `--pike`).

## Skill bar and the combo hint

Every class has a **skill bar** at the bottom of the screen (D144, D153): each skill's icon with its key, and a grey icon under a sweep with the seconds while it cools down. A tile that can't be used says why (*Block*, *Broken*); the combo's next skill has a gold edge. A locked skill has a padlock and the level that opens it (D172; the arena locks nothing unless **F3 → "Skill locks: By level"** is on). While Quickening runs its tile has a blue edge and a bar with what is left; a pill under the hero's panel counts the seconds.

**The combo hint** (D171, D208) is on the skill's own tile and nowhere else: when a combo opens, its next skill flashes, stands on gold and has a bar over it with the time left. **Space casts it**, just as the skill's own key does. Guardian: a blocked hit → Shield Bash; the last combo hit, `C` or Shield Bash → fast Shieldquake. Duelist: the last combo hit or `C` → Blade Spiral at half its cooldown. While the skill cools down the tile stays grey and the bar is pale. **F3 → "Combo hint"** turns it on or off; the choice is remembered.

## Controls

The keys are the same for both classes (Guardian and Duelist) and the unclassed bare-fisted start (*Wanderer*, D115); what each does with them is under "Arena classes" above.

Keys are bound by **physical position**, so they work the same on any keyboard layout (for example Hebrew).

| Key | Action |
|---|---|
| W A S D (or arrows) | Move, relative to the screen (W = up the screen) |
| WASD | The hero faces the way you move; basic attacks go that way. In a fight he faces the mouse pointer as he walks, and attacks go there (D227; switch on the settings page) |
| Mouse cursor | Skills turn the hero to the cursor as they are cast and go that way. The Guardian's guard follows it. It aims nothing else |
| F10 | Cycles the aim: hybrid (default), WASD only, full mouse aim (`--mouse-aim` starts there) |
| F3, "Voices" box | Hero and monster cries (hurt, death, wind-up growl). On at every start (D139) |
| F3, "Gear" button | Arena / Tier 0 / 1 / 2 / 3: the armor plan's proposed stats for your class (D170, `data/gear_presets.json`) |
| F3, "Combo hint" button | On the skill bar / off (D208) |
| F3, "Skill locks" button | Off / By level: the arena opens skills by its own level, as the story does (D172) |
| Shift | Quickening (Guardian, Duelist; D155): attacks and skills 30% faster for 30 s, 60 s cooldown. Evades, Leaping Slash and blocks keep their timing (D173) |
| Left mouse | Basic attack of the class (press again during a swing to chain; presses are buffered). Armed classes draw their weapon with the first one |
| Right mouse | **Wanderer:** the Roll (one charge, 4.5 s CD). **Duelist:** the Dash (two charges, 4.5 s CD). **Guardian (hold):** raise the Kite Shield. Guarding means **standing still**; the shield follows the mouse. **It covers a 120° arc in front** (60° each side) and stops **every** boss attack including the red Bell Slam (D113): a blocked hit costs no HP, its damage comes off the **guard meter** (the grey bar under HP, as big as max HP). The meter starts refilling 2 s after you lower the shield and is full 4 s later. Emptying it **breaks your guard**: a 0.5 s stagger, and no blocking until it is back to 30%. A hit from outside the arc is a full hit, even while blocking |
| V | Camera: isometric (default) / over the shoulder, TERA-style (`--tera-cam` starts there; the last one used is remembered). Over the shoulder the mouse turns the view, WASD is relative to it, attacks, guard and skills go to the crosshair, and the wheel changes the distance. Running, the hero faces the run; standing, acting or in a fight, the crosshair. A fight also moves the camera back (switch on the settings page) |
| Alt (hold) | Look around: the mouse turns the camera round the hero, in both views. Walking and aim keep their way, and the view swings back when you let go (D227). The cursor comes free with Esc, or in a window (K, I, J, M, F1, F3, T) |
| Z (hold), or the mouse's side button | Over the shoulder with F1, F3 or T open: turn the view |
| Mouse wheel, or `=` / `-` | Zoom in / out (12% a step, from the full-arena view down to about 4.7x closer, D227). A game starts one step in from the widest view (the "Balanced" view, `camera_start_size` 8.272). Remembered between runs. The camera follows the hero further when zoomed in |
| Mouse wheel click | **Guardian:** Step Back (5 s CD). **Duelist:** Leaping Slash (10 s CD) |
| Space | **Combo button:** casts the skill lit up on the skill bar (D171, D208) |
| X | **Guardian:** Shield Bash, after a block |
| The evade (right mouse / wheel click) | **It cancels any skill in progress** (`Q`, `C`, `R`, Roar, D113). Nothing cuts it short: an attack or block pressed during it starts as it ends (if pressed in its last 0.25 s) |
| 1 / 2 / 3 | Switch to Wanderer / Guardian / Duelist |
| Q | Guardian: Shieldquake. Duelist: **Crystal Flurry** (D109) |
| C | Guardian: Breakthrough. Duelist: Passing Cut (2 hits `10 + 14`, D114; marks an enemy, D228). On `E` until D207; `E` is empty, kept for a skill to come |
| R | Guardian: Guardian's Roar (`6 m` plain taunt, no damage, D228, `8 s / 4 s` CD, D112/D113). Duelist: Blade Spiral (`1.86 m`, 2 turns, `8 s / 4 s` CD, D113) |
| N | Toggle Shiori, the untouchable AI healer follower (combat arena; also `--shiori`; works with `B` / `--boss`, D112) |
| `[` / `]` | Move speed −/+ 0.1 m/s while playing (a note shows the value; F1 → Save keeps it) |
| Enter / F5 | Restart after the hero dies |
| Esc | Pause / resume (the game also pauses when the window loses focus). **Save & Quit** and **Settings** are on the pause card. **Settings, Controls** gives any action another key: click it, then press the key (D227) |
| F1 | **Movement Lab**: tune movement and combat live (see below) |
| F2 | Hitbox view: body capsules (white hero, violet monster; cyan = invulnerable), the live blade (yellow), the blade's swept path for the last swing (red), the monster's hand (pink), yellow crosses where hits landed; green arrow = facing, pink ring = aim point |
| F3 | Stats panel: live combat numbers and editable stats, with FPS, frame time, draw calls and triangles. In the combat arena (elsewhere: the performance lines only) |
| K | Skill window: every skill of your class, its key and what unlocks it |
| H | Controls panel: every key, grouped (movement, combat, game, stats / debug). Toggles on and off; it shows the keys of the mode you are in. The keycaps in the bottom corners keep only the basics |
| T | Monster spawner (combat arena only): 1-4 pick a type, `,` and `.` change the count (1-12), G spawns, X clears the spawned ones. **Mix**: a count of each of the four types, spawned together with B / "Spawn mix" ("One of each" spawns one of every type). The mouse works on the panel too. At most 12 enemies at once, the arena's own included (`docs/PERF_BUDGET.md`). Caster, Summoner and Boss are their own models on the cultist melee AI, with placeholder stats |
| F4 | Quality: Medium (outline, MSAA 2x) / Low (no outline, no MSAA, 0.75 render scale) |
| F6 | Reload `config/tuning.tres` without restarting |
| F7 | Monster passive on/off (never attacks) |
| F8 | God mode on/off (hero takes no damage) |
| F9 | Respawn the monster now |
| F11 | Fullscreen on/off |
| F12 | Screenshot (saved to `%APPDATA%\Godot\app_userdata\ChibiValley\screenshots`) |

**Weapons and combat stance.** Each class brings its own gear (`scripts/core/equipment.gd`); there is no equipment screen for now, and the story's own gear (D82, D91) has no screen until it gets one. Out of combat the weapon is stowed and the hero stands in the calm idle. Attacking (even at nothing), blocking, Step Back, Quickening or being hit puts the hero in the **combat stance**; a monster coming close or winding up doesn't (D185). It lasts for `combat_stance_time` (5 s after the last attack or hit taken). `attack_speed_sword` scales the Guardian's and Duelist's swings and `attack_speed_unarmed` the Wanderer's.

**The monster** (hooded cultist): idles until you come within 7 m, notices you (short pause), chases (monsters push apart and ring the hero, D113), then **winds up for 0.8 s** (D113; was 0.7 s) while a violet sector fills on the floor: he crouches and raises his left fist, and a violet light grows in it (D138). It only starts when its swipe can really reach you, and it turns so the farthest point of its swipe lines up with you. The sector is the real danger zone: the measured hand path including the lunge, plus the hand's and your body's radius (about 1.3 m). Its left mitten hits whatever it actually touches. It then **recovers for 0.75 s** (your punish window), bent over from the swing. In a fight he stands in a low, swaying stance; before one, a standing monster looks left and right about every 7 s, and breathes and sways a little in between. When it dies (with no pause or slow motion): dissolve, and it respawns 3 s later away from you with 1 s of spawn immunity.

**HUD** (Astra pack 38, D153; `scripts/ui/hud.gd`, drawn with `hud_kit.gd`): top left the hero's panel with portrait, class, HP and, with a shield, the guard bar; under it Shiori's strap and the burn tag. A boss gets the panel at the top centre; every other enemy has its name and bar over its head. HP bars keep what was just lost in amber for a moment before it drains. The combo counter is on the left, the skill bar at the bottom, key hints in the bottom corners. When the hero dies: "You fell", `Enter` to rise again. `--hud-film` (below) takes stills of every state.

**Level, EXP and coins** (D169; `scripts/core/player_progress.gd`, `scripts/ui/exp_belt.gd`): the level is a tag under the portrait, the EXP bar runs under the skill bar and the coins sit beside it. A cultist pays 2 EXP and, 60% of the time, 2 coins; the Bell Warden 120 coins every time and 975 EXP the first. EXP is less from 3 levels above a monster. Dying costs 5% of the level's bar. The arena has a level and coins of its own, which change no stats and never reach the story. Every number is in `data/*.json` (`scripts/core/data_db.gd` reads them).

**Saving** (D169; `scripts/core/save_manager.gd`): one slot, `%APPDATA%\Godot\app_userdata\ChibiValley\save_slot_1.json`, written at level-ups, boss clears, quests, deaths and on closing the game. It is written to `.tmp` first and the last good save stays as `.bak`; a damaged slot is kept as `.broken` and the backup loads. Automated runs never touch it. To start over, delete the `save_slot_1.json*` files.

**Skill window** (`K`, D154; `scripts/ui/skill_window.gd`): every skill of the current class with its key, cooldown and a sentence; locked ones are grey under a padlock with what unlocks them. `Esc` or `K` closes it; the game doesn't pause. Skills, their text and their unlock rules are one table, `scripts/core/skill_catalog.gd`. The arena has everything unlocked; **F3 → Skill locks: By level** makes it follow the arena's own level instead (D172).

### What cancels what

| While doing | Can be cancelled by | When |
|---|---|---|
| Attack (combo hit) | Dash | Before or after the blade's hit window, not during it |
| Skill (Q, C, R, Roar) | Roll, Dash or Step Back | Any time, if a charge is ready (D113). A cooldown already started stays spent |
| Attack | Next combo hit | From the clip entry's `chain` time *(and Guardian/Duelist combos resume for `0.8 s` after a swing ends, D113)* |
| Attack | Block | From the clip entry's `chain` time |
| Attack | Moving | From the clip entry's `move_cancel` time (default: its end) |
| Block | Dash, skills, attack | Any time (releasing RMB goes back to moving) |
| Dash | Nothing | Never cut short. A buffered attack / held block starts right after it |
| Hurt | Dash | After 60% of the hurt time |
| Guard break | Nothing | The 0.5 s stagger runs its full length, even if you are hit during it |
| Moving / idle | Anything | Any time |

Priority when several are pressed in the same frame: **Dash > Block > Attack**. Inputs are buffered for `input_buffer_time` (0.25 s), so a press slightly early still counts. An attack press made early in a swing is kept until that swing's first chain tick (so a quick second tap on cut 1, cut 2 or the right straight, whose chain opens at 0.33 s, is never lost); it is still one press and starts one hit.

## Movement Lab (F1)

Press **F1** while playing. A panel opens on the right; the monster waits (passive). Clicks on the panel go to it; clicks elsewhere attack and block as usual, so you can try swings at nothing. WASD and the evade still work.

**Movement tab**
- **Sliders** (all live): move speed, acceleration, deceleration, turn speed, **jog blend**, leg animation rate, dash distance, dash time, dash recovery.
- **Picker**: the Wanderer's and Duelist's dodge clip (`roll` default, or the straight dashes `dash_a`, `dash_b`).

**Combat tab**
- **Sliders**: sword attack speed, punch speed, combat stance time.

- **Readout**: speed right now, the walk/run mix at top speed, and steps per second.
- **Save** writes the values into `config/tuning.tres` (the new defaults). **Copy values** puts a short text block on the clipboard: paste it to me and I'll set exactly that. **Reset** goes back to the values the game started with.

How the jog works: legs blend from idle to walk to run with speed. At top speed the blend sits at `jog_blend` between the walk clip (0) and the run clip (1); 1.0 = the run clip (0.6 = 40% walk + 60% run was the default until the Dec 15 playtest, when top speed dropped from 3.0 to 2.1 m/s: the feet stay matched to the ground, so legs step at 1.46 x the clips' pace instead of 2.62 x). Walk and run are stretched to one shared step cycle and offset so the same foot lands at the same moment (measured per clip, `loco_phase` in `assets.cfg`), so the mix is a clean jog, not shuffling feet. `--gait-check` measures this: a 50/50 mix keeps 96-112% of the average stride for all three run clips (deliberately out of step it drops to 22-53%). The legs' speed follows the ground speed (`loco_anim_rate` multiplies it).

## Arena stats panel (F3)

Combat arena only. The left column is the hero, the right one the enemy (pick one, or "Apply edits to all"), with the performance lines above it. The game keeps running: clicks on a panel belong to it, clicks elsewhere attack and block.

- **Readouts:** HP, guard meter, state and clip, block, attack / Defense, and the last hit taken and dealt (raw, after Defense, what reached HP or the guard meter, crit, blocked).
- **Hero:** HP, max HP, attack scale, attack speed (a multiplier on swing and combo speed), Defense, shield Defense bonus, Crit Rate, Crit Damage, guard meter multiplier, block angle, move speed, and the arena level (setting it moves the EXP to that level's start; it is saved).
- **Enemy:** HP, max HP, attack, Defense, Crit Rate, Crit Damage, move speed; respawn and passive buttons.
- **Session only:** nothing is written to `config/tuning.tres`. Edits survive a restart and F6, and are gone when the game closes. **Reset Defaults** goes back to the tuning values.
- While the Movement Lab (F1) is open, the enemy column is hidden so the two don't overlap.

## Hitboxes

What you see hit is what hits:

- **Bodies** are capsules from just below the Hips bone to the top of the head, following the animation every tick (hero radius 0.26 m, monster 0.34 m; `hurt_radius` in `assets.cfg`).
- **The hero's basic attacks** are area attacks: every enemy inside the class's arc and the swing's reach is hit once, during the clip's hit window. Solid cover blocks them.
- **The monster's swipe** is its left forearm-to-mitten line (extended 0.12 m, 0.12 m thick), swept the same way against your body.
- **The shield** (while the Guardian blocks) is a flat disc, 0.19 m radius, at the Kite Shield's centre (still key `[prop_buckler]` in `assets.cfg`, whose round model is what blocks are measured on; what shows is the worn kite of pack 39, D182), facing out of its face (`shield_radius` in `assets.cfg`). The disc doesn't decide whether a hit is blocked (the frontal arc does, `block_arc_deg`); it only places the sparks on the shield's face. F2 draws the disc with its facing: cyan while blocking, faint grey otherwise, yellow at the spot where it just stopped a hit.
- **When** the blade can hit comes from the animation itself: `--measure-hits` steps each attack clip, follows the blade tip and writes `hit_start` / `hit_end` into `assets.cfg`. That span runs from the reviewed impact frame back to where the cut starts and forward through the follow-through, while the tip moves at least 40% / 25% of its speed at impact. It ends at most 0.3 s after impact. The tool also writes the swing's reach, arc and height, which shape the slash trail and the monster's floor warning.
- Animation runs on the physics tick (120 per second), so the pose the hit check reads is exactly the pose of that tick, at any frame rate.

`--measure-hits` prints each swing's hit window, reach and arc, and how far the pike reaches in the Guardian's thrusts.

For the monster's swipe, `tools/run_autotest.ps1` checks the hit and the block in the running game.

## Tuning

- **`config/tuning.tres`**: every feel value (camera, movement, combat, monster AI, feel, quality). Edit it in the Godot Inspector or a text editor, then press **F6** in game to apply it live. Times are in seconds, distances in metres.
- **`config/assets.cfg`**: model, prop and texture paths, prop offsets, facing offsets, hurtbox sizes, the monster's hand hitbox, the shield disc, gait phases and the clip map. `extra_anims` under `[hero]` adds the hand-made moves (`moves.res`) to the model's clips. Attack entries (`sw_*`, `punch*`) have `start`, `impact`, `chain`, `move_cancel` and `end` times in clip seconds, reviewed by eye. The clip plays at its set's speed times the entry's `speed`, and the attack's timing follows from those times: impact at (impact - start) / speed after the click, and so on. `attack_sets` lists the unarmed combo; `block_clips` gives each block clip's `start` and `hold` frame (the hand-made `shield_block` also has `sway`, the breathing range after `hold`, and `recoil`, the part played once when the shield stops a hit). The sword's back position is `sheath_*` under `[prop_sword]`. The measured `hit_start`, `hit_end`, `reach`, `arc_deg` and so on are written by `--measure-hits`. An empty or missing path uses a built-in placeholder and logs a warning.
- **`config/hero_moves/*.cfg`**: the hand-made moves as key poses (see below). Edit, then run `--bake-moves` and `--measure-hits`.
- **`assets/sfx/*.wav`**: the sound effects, one file per event or numbered takes (`hit_01..03`) picked at random; per-event trims are in `scripts/core/sfx.gd`. Replace any file with a sound of the same name; the code only knows event names. A missing event is silent (one warning). `Deliverables/audio/01-sound-pass/` has the script that synthesizes them.
- The lighting is "painted": characters use `shaders/toon.gdshader`, lit by the global `sun_direction`, `sun_color` and `shade_color` (Project Settings > Shader Globals). The `SunLight` node's `light_from` sets the direction.

Current movement and camera values:

| Value | Default | Effect |
|---|---|---|
| `camera_ortho_size` | 9.4 | View height in metres at the widest zoom (smaller = closer). The hero is about 10.9% of the screen height there (measured at 1080p). |
| `camera_start_size` | 8.272 | View height a game starts at: "Balanced" from Astra's camera study (brief 02), Lior's pick, one wheel step in from 9.4 (was 9.4). A saved zoom is used only if it was saved against this same start size. |
| `camera_follow_max_offset` | 1.1 | How far the camera drifts from the arena centre at the widest zoom (the whole floor stays visible). Zoomed in, it grows up to `arena_half_extent`. |
| `camera_zoom_min_size` / `camera_zoom_step` | 2.0 / 0.12 | Closest zoom (view height in m) and how much one wheel step zooms. |
| `combat_stance_time` | 5.0 | Seconds of combat stance after the last attack, block or hit. |
| `hero_unarmed_idle_clip` | fist_guard | The Wanderer's idle while in the combat stance. |
| `move_speed` | 2.1 | Top speed (m/s): a jog (3.0 before the Dec 15 playtest). |
| `jog_blend` | 1.0 | Legs at top speed: 0 = walk clip, 1 = run clip, between = a jog. |
| `loco_anim_rate` | 1.0 | Leg speed multiplier (1 = feet matched to the ground speed). |
| `hero_dash_clip` | roll | The dodge clip (the Lab's picker). |
| `acceleration` / `deceleration` | 32 / 45 | How snappy starting and stopping feel. |
| `turn_speed_deg` | 720 | Turning speed toward the move direction. |
| `vertical_speed_scale` | 1.0 | Raise it (for example 1.15) if moving up and down the screen feels slower than sideways. |
| `arena_half_extent` | 4.5 | Half the floor side (4.5 = 9x9 m). |

Combat values (arrays are per combo hit 1, 2, 3; `sword_*` for the Guardian, `combo_*` for the Wanderer; the Duelist's are in `hero.gd`):

| Value | Default | Effect |
|---|---|---|
| `attack_speed_sword` / `attack_speed_unarmed` | 1.0 / 1.0 | Clip playback speed per set (higher = faster swings). |
| `unarmed_combo_pause` | 0.3 | No longer read: the pause after the fists' third punch is F3 "Fist end pause" (0.25 s). |
| `sword_damage` / `combo_damage` | 14, 16, 30 / 10, 12, 24 | Damage per hit. |
| `sword_knockback` / `combo_knockback` | 2.5, 3, 7.5 / 2.5, 3, 7.5 | Push on the target (m/s). |
| `sword_stagger` / `combo_stagger` | 0.32, 0.34, 0.7 / 0.28, 0.28, 0.6 | How long the target staggers. |
| `sword_hitstop` / `combo_hitstop` | 0.05, 0.06, 0.075 / 0.05, 0.06, 0.075 | Freeze frame on hit (s). The skills' freezes, and how far each hit pushes the camera, are in `scripts/actors/impact.gd`. |
| `sword_lunge_distance` / `combo_lunge_distance` | 0.25, 0.3, 0.85 / 0.45, 0.5, 0.85 | Forward step per hit (m); it arrives together with the blow. |
| `input_buffer_time` | 0.25 | How long a press is remembered. An attack press inside a swing that can still chain is held until that swing's chain tick. |
| `blade_trail` | on | The short ribbon that follows the sword's outer blade during a cut's hit window (about 65 ms of path); off leaves the crescent arc only. |
| `aim_assist_deg` | 25 | Attack snaps up to this far toward an enemy in front. |
| `block_arc_deg` | 120 | The frontal arc a block covers (half on each side of the facing). |
| `guard_meter_mult` | 1.0 | Guard meter size as a multiple of max HP. |
| `guard_refill_delay` / `guard_refill_time` | 2.0 s / 4.0 s | Wait after lowering the shield; time from empty to full. |
| `guard_break_stagger` / `guard_reblock_frac` | 0.5 s / 0.3 | Stagger when the meter empties; how full it must be to block again. |
| `block_knockback` | 0.0 | Push-back on a blocked hit (0 = feet planted). |
| `dash_distance` / `dash_duration` | 1.5 m / 0.32 s | Roll length and time (invulnerable for all of it). The Duelist's own are on F3 (D173). |
| `dash_recovery` | 0.08 s | Short slow-down after the dodge. Cooldowns per class are on F3. |
| `hero_hurt_iframes` | 0.8 | Invulnerable after being hit (no stun-lock). |
| `monster_stagger_immunity` | 0.6 | Monster cannot be re-staggered this soon (finishers still stagger). |
| `crit_chance` / `crit_multiplier` | 0.03 / 1.25 | The hero's Crit Rate and Crit Damage. Crits show as bigger gold numbers with "!". |
| `monster_crit_chance` / `monster_crit_multiplier` | 0.03 / 1.25 | The same for monsters; their crits on the hero show in amber. |
| `hero_base_defense` / `monster_base_defense` | 1 / 1 | Physical Defense, taken off every hit after the crit (a hit deals at least 1). |
| `hero_shield_defense_bonus` | 4 | Added while the shield is equipped (the Guardian), raised or not. |
| `shake_scale` / `flash_scale` | 1.0 / 1.0 | Global multipliers for shake and the edge a hit lights. |
| `shake_max_px` / `shake_decay` | 42 / 2.6 | Strongest shake (pixels of a 1080-line screen, the same in both cameras) and how fast it settles. |
| `flash_duration` | 0.05 | How long a hit lights the edge of whoever it struck (real seconds). |

Monster AI:

| Value | Default | Effect |
|---|---|---|
| `monster_max_hp` | 160 | About 12 combo hits. |
| `monster_notice_range` / `_notice_time` | 7 m / 0.45 s | When it reacts, and the pause before it moves. |
| `monster_move_speed` / `_turn_speed_deg` | 2.1 m/s / 320 | Chase speed and turning. |
| `monster_attack_range` | 1.5 m | Distance at which it starts winding up, capped at the swipe's real reach (1.2 m now), so it never swings short. |
| `monster_windup` / `_windup_turn_deg` | 0.8 s / 80 | Telegraph time (D113; was 0.7 s), and how fast it can still turn to track you while winding up. |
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
| Twin Blades (right & left hands): the measured sword, and five looks from pack 39 (D182) | ~2k / 0.3–1.0k | - |
| Kite Shield (left hand): three looks from pack 39 (D182); the round buckler stays as the measured shape | 0.6–0.9k / ~2k | - |

**Hand-made moves.** The Meshy sword and block clips were made for normal proportions; on the chibi body they twisted, crouched and swung the arms past the big head. So the sword cuts, the shield block, Counter, Crescent and the fists (guard, right straight, left jab; Astra brief 02) are built here from key poses. `config/hero_moves/*.cfg` lists, per move, keys with a time and an ease, and for each key the right-hand position and blade direction, the shield's centre and facing, and the body (hips drop, step, spine twist, lean, head turn), all in the hero's own space in metres. `tools/pose_baker.gd` (`--bake-moves`) solves each key on the real skeleton: two-bone IK for each arm with an elbow hint, the hand turned so the real blade (the same line the hitbox uses) points along the key's blade direction and the real buckler faces where asked, the forearm sharing the wrist's twist, the legs kept on the combat stance's feet. Every move starts and ends on the combat stance pose. It samples at 60 fps and writes an AnimationLibrary that the game merges into the model's clips. `--verify` showed every key solved exactly (blade 0° off, shield within 2 cm).

Nothing from the planned clip list is missing. All clips play in place: root motion is removed at load and the code moves the characters, so distances always match the tuning values. The roll plays its tumble (0.25-1.6 s of the clip) stretched to the roll time plus recovery, the hurt clip to the hurt time, and attack clips play at their set's speed (timing from the clip entries in `assets.cfg`).

## Project layout

```
config/       tuning.tres, assets.cfg, config/hero_moves/*.cfg
assets/       characters (hero.glb, monster.glb), props (sword.glb, buckler.glb), sfx/*.wav,
              SOURCES.md (every Meshy task id, prompt and credit), */source/ approved raw downloads
references/   concept images (hero, monster, sword, arena framing)
scenes/       main.tscn and actor/FX scenes
scripts/      core/ (game, time manager, camera, fx, sfx, benchmark, measure_hits),
              actors/ (hero, monster, character visual, hitbox, hitbox debug view), ui/ (hud, movement lab, controls panel, monster spawner)
shaders/      floor grid, background gradient, toon, outline, slash arc, ring, telegraph, blob shadow
tools/        foot_phase.gd (gait phase of each clip),
              pose_baker.gd (bakes the hand-made moves from config/hero_moves/*.cfg)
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
    - **Sword:** sheathed on the back when calm; drawn by attacking, blocking or being hit; combat idle while drawn; put away after `combat_stance_time`.
    - **Attacks:** a weighted sword combo from new clips (25 new clips: Meshy library sword attacks, blocks and stances, plus 6 custom text-to-motion clips), timed by each clip's own frames. The old fast clips became the unarmed punch set with fist hitboxes. Swings aim the middle of their real cut at the target.
    - **Block:** a real shield raise that holds its pose and recoils when hit.
    - **Camera:** zoom with the wheel or `=` / `-`.
    - **Lab:** Combat tab.
12. Revision 3:
    - **Hand-made moves:** sword cuts and shield block built from key poses for the chibi body (`config/hero_moves/*.cfg`, `tools/pose_baker.gd`, `--bake-moves`) instead of retargeted Meshy clips; reviewed in close-ups from front, side, behind and the game camera.
    - **Faster attacks:** blows land 0.20 / 0.20 / 0.28 s after the click (were 0.32-0.50 s).
    - **Shield:** held straight out in front of the chest; hits from the front 120° are blocked (F2 draws the shield disc, where the sparks land).
    - **Roll:** the dodge is a short 1.5 m roll in 0.32 s, untouchable throughout.

## Acceptance checklist

The proof-of-concept checklist. It was checked by the old `--autotest` suite (removed with the sword-and-buckler controls, see D108) or by the benchmark; `tools/run_autotest.ps1` checks the classes, core rules, Boss 1 (`--boss-check`) and Shiori (`--shiori-check`) now.

- [x] WASD moves relative to the screen; the hero turns toward movement; mouse aim lands within 0.15 m of the cursor point
- [x] 3-hit combo with buffered presses, lunges, damage, hit stop that always restores time scale, for both the sword and unarmed sets
- [x] Sword blows land 0.15-0.3 s after the click; punches land 0.23 to 0.39 s after the click
- [x] Combat stance: an attack at nothing draws the sword and switches to the combat idle; it runs out back to calm with the sword on the back; being hit draws it, a monster's wind-up doesn't (D185); unarmed never takes the sword out
- [x] Block raises the shield and holds that pose (within its breathing sway)
- [x] The game starts at the Balanced view (8.272) with the whole floor on screen and exact mouse aim; zoom stops at both limits; mouse aim stays exact zoomed in; the hero near the arena corner stays on screen zoomed in
- [x] Roll ~1.5 m with i-frames and cooldown; passes through the monster without pushing it; never cut short; cancels an attack's recovery
- [x] Plain block: a hit from the front is blocked (it comes off the guard meter, not HP) with no slow motion; a hit from outside the arc still hurts; holding block stops the monster's real swipe
- [x] Arc blocking with the real swipe: facing it or turned 45° = blocked; turned 100° = hit; back to it = hit
- [x] The arena is the full QA room (Dec 15 playtest): every class and skill is there, with MP, and `T` spawns every monster type; no stunned state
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
